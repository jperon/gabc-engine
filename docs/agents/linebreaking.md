# Coupures de ligne

Deux découpeurs coexistent :

- **glouton** (`ctxt.lineBreaking = "greedy"`, défaut) : `ChantLine` pose les
  notations de gauche à droite et coupe quand la suivante ne tient plus
  (`exsurge/chantline.moon`, boucle de `layoutChantLines`). Une barre de
  division ne commence jamais un système : si elle ne tient pas, elle déborde
  sur la ligne courante plutôt que d'ouvrir une portée vide (commentaire vers
  les lignes 715-726) ; il peut aussi terminer la ligne après une barre
  importante quand la place restante est faible (voir plus bas).
- **optimal** (`ctxt.lineBreaking = "optimal"`) : `exsurge/linebreaking.moon`
  choisit les coupures de tout le score par démérrites, comme TeX.

## Préférence de coupure aux barres

`ctxt.barBreakPreference` (option de rendu `barBreakPreference`, défaut `1`)
grade la préférence de coupure selon l'importance de la barre. `0` rétablit
exactement le comportement historique ; `1` applique le barème ci-dessous ;
les valeurs supérieures renforcent encore la préférence. Une valeur négative
est traitée comme `0`. Les poids sont définis une seule fois dans
`exsurge/barbreak.moon`, partagés par les deux découpeurs.

| Barre | `spaceName` | Poids |
| --- | --- | --- |
| virgula `` ` `` | `bar@virgula` | 1 |
| divisio minimis `^` | `bar@minimis` | 1 |
| divisio minima `,` | `bar@minima` | 1.5 |
| divisio minor `;` | `bar@minor` | 2 |
| barre dominicaine | `bar@dominican` | 2 |
| divisio maior `:` | `bar@maior` | 3 |
| finalis / double `::` | `bar@finalis` | 4 |

### Découpeur optimal

La pénalité `afterBar` vaut `-200 × (1 + préférence × (poids − 1))`. À `1`,
une virgula garde `-200`, une minor vaut `-400`, une maior `-600` et une
finalis `-800` : les grandes barres attirent la coupure, les petites la
laissent au mot suivant.

### Découpeur glouton

Quand une barre d'au moins une minor (poids ≥ 2) vient d'être posée et qu'il
reste de la place, la ligne se termine après la barre si la place restante est
inférieure à `barBreakPreference × 0.1 × (poids − 1)` fois la largeur de
portée. À `1` : minor 10 %, maior 20 %, finalis 30 % ; virgula, minimis et
minima ne coupent jamais (poids < 2). À `0`, le seuil est nul : comportement
historique exact. La coupure n'a pas lieu après la toute dernière notation,
ni avant un custos, un saut de ligne ou une autre barre, ni si la ligne
suivante serait vide. `self.justify` garde la règle d'une coupure ordinaire
(la ligne n'est pas la dernière) : rien n'est étiré au-delà.

## Justification entre syllabes bornée

`findNeumesToJustify` exclut par défaut les écarts intra-mot : dès que la
syllabe précédente peut porter un tiret (`allowsConnector`), l'écart ne peut pas
être étiré, si bien qu'une ligne coupée sur une barre reporte tout son blanc
sur ses seuls points inter-mots. Avec un seul point, la répartition uniforme
d'exsurge (`justifyElements`, `increment = extraSpace / #toJustify`) n'a aucun
plafond : mesuré sur *In medio* (pièce 233, lutrin), 175,2 → 312,7 pt, soit
+137,6 pt pour un `maxextraspace` de 12,3 pt.

L'option `justifyBetweenSyllables` (contexte, défaut `false`, rendu amont à
l'identique) rend élastique **tout écart entre deux syllabes de mot**
(`isSyllableGap`) :

- à l'intérieur d'un mot, que la césure porte un tiret ou non : c'est
  `adjustConnectors` qui décide ensuite, une fois l'espace réparti, s'il y a la
  place pour le tiret ; les directives, astérisques et rubriques ne sont pas
  des syllabes et gardent l'espacement historique ;
- chaque écart reçoit au plus `staffInterval × maxextraspace`, **inter-mots
  compris** : le plafond ne visait d'abord que les écarts intra-mot, si bien
  qu'un écart inter-mots continuait d'absorber tout le résidu (mesuré en
  lutrin : 116,7 pt pour un plafond de 12,3 pt). Le reliquat reste au bord
  droit plutôt que de percer la ligne d'un blanc géant : la ligne est moins
  remplie, jamais trouée. La répartition est un remplissage par paliers
  (`distributeJustifySpace`) sur le plus grand nombre de points utilisables ;
- l'application des incréments est refaite par `applyCappedJustifySpace`
  (`justifyAddAt`) : chaque incrément est porté par l'écart qui l'ouvre, une
  seule fois, et un écart qui couvre plusieurs notations (barre, astérisque,
  texte seul) ne reçoit jamais plus du plafond. L'ancien report
  (`incrementOffsetAtNextChance`) pouvait poser deux incréments dans le même
  écart, et un décalage d'indice dans `increments` restituait, pour le dernier
  point, la part uniforme non plafonnée (`extraSpace / #toJustify`) ;
- un point intra-mot dont le minimum (`justifyMinimum` : de quoi loger le
  tiret, c'est-à-dire `hyphenThreshold × hyphenWidth` moins l'écart courant) ne
  tient pas dans le plafond, ou dépasse la part équitable, est écarté : sa part
  va aux autres. Sans cela, l'espace donnée à un écart trop étroit serait
  reprise par `adjustConnectors` et le blanc resterait au bord droit.

L'option ne déplace **aucune coupure** en glouton : les décisions qui
dépendent du nombre de points (`maxNumNotationsOnLine` et justification de la
dernière ligne) comptent les seuls points inter-mots (`countInterWordPoints`).
`test/justify_between_syllables_spec` vérifie que le nombre de systèmes, les
fins de système et la largeur des neumes sont inchangés, que le rendu sans
option est identique à celui d'avant l'option, et que sur une ligne courte
aucun écart ne dépasse le plafond, le reliquat restant au bord droit.

À éviter en mode « optimal » : les points intra-mots entreraient dans les
démérrites (`linebreaking.moon`, `getStretch`), donc dans le choix des
coupures — c'est précisément ce que l'option ne doit pas faire pendant la
découpe. En l'état, les lignes d'essai du découpeur optimal n'ont pas de
`ctxt` (`line.ctxt` n'est fixé que par `buildFromChantNotationIndex`), donc
l'option n'y ouvre pas de point : le comportement est sûr, mais il dépend de ce
détail d'implémentation.

Côté façade (`gabc_engine.moon`), l'option se règle par
`render_opts.justify_between_syllables` ; l'ancien nom
`render_opts.justify_within_words` reste accepté et a le même effet.

## Veuve finale

Quand le dernier système d'une pièce ne porte qu'un reliquat avant la barre
finale (une note, un mot bref), il est inesthétique de le laisser seul.
`avoidFinalWidow` (option de contexte, défaut `true`) corrige la découpe après
coup, pour les deux découpeurs :

- **Compression** : le système précédent est reconstruit avec une
  `condensingtolerance` portée à `widowMaxCompression` (défaut `0.5`, soit au
  plus 50 % de chaque espace ; jamais moins que la tolérance ordinaire) pour
  absorber le reliquat. Si tout tient, les deux systèmes n'en font plus qu'un.
- **Rééquilibrage** : si la compression ne suffit pas, la fin du système
  précédent est reportée sur le dernier (au plus 4 notations), pour qu'il ne
  soit plus un reliquat. Une barre n'ouvre jamais un système : ces points de
  coupure sont écartés.

Un reliquat est reconnu quand le dernier système a au plus `widowNeumes`
neumes (défaut `1`) **ou** une largeur de contenu au plus `widowWidth` fois la
largeur de portée (défaut `0.15`). `avoidFinalWidow = false` rétablit la
découpe historique ; `test/svg_spec` la fixe ainsi pour rester fidèle à
l'oracle amont.

La compression reste bornée par espace (jamais plus que la fraction admise de
l'écart) et `keepWithinStaffRight` reprend l'excédent : aucune note ne déborde
du système ni n'en chevauche une autre. Une fin qui traverse un objet ouvert
(barre de respiration, coulé, ligne supplémentaire) n'est pas refaite. Les
réglages sont lus par `exsurge/init.moon` (`avoidFinalWidow`, `widowNeumes`,
`widowWidth`, `widowMaxCompression`).

## Rubrique sans notes

Une suite de syllabes sans notes (rubrique `<i>…</i>()`, éventuellement suivie
de barres ou ponctuations sans note) peut former à elle seule un système. Un
`ChantLine` dont aucune notation ne porte de note est alors gravé en texte
seul : ni lignes de portée, ni clé, ni custos (ni dans le système, ni à la fin
du système précédent), et sa hauteur réservée est celle du texte, sans espace
de portée au-dessus. Une ligne qui contient au moins une note garde sa portée,
même si des syllabes sans notes y côtoient des notes. Le calcul est fait par
`hasNote`/`rangeHasNotes` dans `exsurge/chantline.moon` (`performLayout`,
`createInnerSvgFragment`, `buildFromChantNotationIndex`) ; `test/rubrique_spec`
couvre la rubrique seule, sa hauteur et le cas témoin.

## Plafond d'étirement en glouton

`greedyStretchLimit` (option de contexte, défaut `true`) applique en mode
glouton le plafond déjà respecté par la justification (`staffInterval ×
maxextraspace`) au **choix de la coupure** : une coupure qui laisse
`extraSpace / nombre de points` au-dessus du plafond est refusée et le repli
remonte à une coupure antérieure (y compris avant une chaîne insécable) qui
reste sous le plafond ; s'il n'en existe aucune, la coupure historique est
gardée. Comme le rapport `extraSpace / points` ne fait qu'augmenter quand on
remonte dans la ligne, ce repli ne trouve en pratique aucun candidat sous le
plafond : la coupure historique est conservée, mais la ligne n'est pas
étirée au-delà du plafond. Concrètement, en mode glouton, une ligne non
dernière dont `extraSpace / points` dépasse le plafond reste non justifiée
(écarts naturels, blanc au bord droit) : ligne un peu moins remplie plutôt
qu'étirée. Sans `justifyBetweenSyllables`, cela remplace l'étirement uniforme
d'exsurge au-delà du plafond ; avec `justifyBetweenSyllables`, chaque écart
était déjà plafonné mais la ligne était encore étirée jusqu'au plafond, elle
reste désormais à ses écarts naturels.

Le plafond et le repli sont calculés par `ChantLine.stretchExceedsLimit`
(`exsurge/chantline.moon`) ; l'état du repli (`maxNumNotationsOnLine`,
`breakInArea`, traduction) est restauré si la coupure historique est retenue.
Les coupures et le nombre de systèmes ne changent pas ; seul l'espacement
horizontal des lignes au-delà du plafond devient naturel. L'option est lue
par `exsurge/init.moon` (`greedyStretchLimit`) et `gabc_engine.moon`
(`greedy_stretch_limit`), et exposée par le paquet SILE
(`gabc.greedystretchlimit`, défaut `true`, clé sha1 du cache). L'oracle
`test/svg_spec` la désactive pour rester fidèle à exsurge amont ;
`test/greedy_stretch_spec` couvre le repli devant un candidat interdit
(unisson), le cas non justifié et l'invariance des systèmes ordinaires.
