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
laissent au mot suivant. Exception : quand la notation qui suit la barre
commence par un signe de verset (℣./℟., `hasVerseSign`), la pénalité retombe
au prix ordinaire d'une fin d'élément (`endOfElement`) : le signe se colle à
la barre (GR 1961, Alleluia : le verset suit la double barre du jubilus sur le
même système).

### Découpeur glouton

Quand une barre d'au moins une minor (poids ≥ 2) vient d'être posée et qu'il
reste de la place, la ligne se termine après la barre si la place restante est
inférieure à `barBreakPreference × 0.1 × (poids − 1)` fois la largeur de
portée. À `1` : minor 10 %, maior 20 %, finalis 30 % ; virgula, minimis et
minima ne coupent jamais (poids < 2). À `0`, le seuil est nul : comportement
historique exact. La coupure n'a pas lieu après la toute dernière notation,
ni avant un custos, un saut de ligne ou une autre barre, ni si la ligne
suivante serait vide, ni quand la notation qui suit la barre commence par un
signe de verset (℣./℟., `hasVerseSign`) : le signe reste sur le même système
que la barre (GR 1961). `self.justify` garde la règle d'une coupure ordinaire
(la ligne n'est pas la dernière) : rien n'est étiré au-delà.

## Justification entre syllabes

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
- **tout** l'espace disponible est réparti (`distributeJustifySpace`) sur les
  points utilisables (syllabes intra-mot et inter-mots, espaces autour des
  barres) : pas de plafond total qui laisserait un reliquat au bord droit — une
  ligne pleine est préférée à une ligne trouée ;
- chaque point intra-mot reçoit au moins son minimum (`justifyMinimum` : de
  quoi loger le tiret, `hyphenThreshold × hyphenWidth` moins l'écart courant),
  sinon `adjustConnectors` reprendrait l'espace. Si le total ne couvre pas
  tous les minima, les plus élevés sont écartés (et un minimum supérieur à la
  moitié du total quand d'autres points existent), puis la part restante est
  égalisée entre les points actifs ;
- un même écart physique n'est compté qu'une fois et la sentinelle nulle de
  custos (`false` dans `toJustify`) est ignorée. Les incréments sont appliqués
  par `applyCappedJustifySpace` (`justifyAddAt`), une seule fois par écart
  ouvrant, barre et astérisque compris : l'espace avant et après une barre
  participe chacun de la part commune.

L'option ne déplace **aucune coupure** en glouton : les décisions qui
dépendent du nombre de points (`maxNumNotationsOnLine` et justification de la
dernière ligne) comptent les seuls points inter-mots (`countInterWordPoints`).
`test/justify_between_syllables_spec` et `test/justify_distribution_spec`
vérifient que le nombre de systèmes, les fins de système et la largeur des
neumes sont inchangés, que le rendu sans option est identique à celui d'avant
l'option, que l'excédent est égalisé sur plusieurs points (barres comprises),
que la ligne est remplie, et que `greedyStretchLimit` reste maître du refus
d'étirement quand il est actif.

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

## Coupures neumatiques sous compression

Largeurs nominales (exsurge, `neumeSpaceMultipliers` dans
`exsurge/drawing.moon`) : « / » vaut `intraNeumeSpacing` (demi-interligne à
`interglyphspace` 0,5), « // » le double, « /0 » la moitié, « /[n] » n fois
« / ». Le blanc de mélisme vaut une note entière, la largeur d'un punctum
(`NeumeSpace` dans `exsurge/gabc.moon`), soit deux « / » par défaut : il ne
suit pas `interglyphspace`. « ! » ne change pas la largeur, il rend l'espace
insécable. Une frontière de neumes sans séparateur écrit vaut « / » : c'est
l'espace interneumatique ordinaire.

`exsurge/gabc.moon` étiquette chaque espace neumatique (`NeumeSpace`) et
`exsurge/chantline.moon` (`minimumSpaceBetween`) le protège de la compression :
l'écart d'une coupure ne descend jamais sous l'espace interneumatique
ordinaire (`intraNeumeSpacing`), ni sous la réserve d'unisson d'une frontière
implicite entre deux notes de même hauteur. « /0 », plus étroit, n'est pas
élargi. Le blanc, qui vaut une note, garde la moitié de son excédent sur « / » :
il se resserre comme les autres espaces mais ne devient jamais un « / ». Le
minimum s'applique aux trois chemins qui peuvent resserrer une coupure :

- la condensation des paroles (`positionNotationElement`) : le budget
  compressible d'un espace neumatique est plafonné à sa largeur moins le
  minimum, et le rapprochement des paroles ne consomme que ce budget ;
- `keepWithinStaffRight` : le rabattement du bord droit ne retire jamais un
  espace neumatique sous son minimum ;
- `centerDividers` : même limite quand une barre est centrée.

Conséquence assumée : quand une ligne ne tient plus qu'en écrasant ses
coupures, le moteur coupe une notation plus tôt plutôt que de les souder (les
références `svg_spec` concernées changent de système, pas d'espacement
ordinaire). `test/neume_cut_spacing_spec` vérifie les largeurs nominales, le
plancher à 200 et 220 unités de large (2,08 et 3,75 avant correctif), le cas
« // » et le passage du livre « lo » de « a sǽculo » (670-56).

### Point de mora à une coupure

Le point de mora fait partie de l'encre de la notation : à une coupure
étiquetée, l'espace se mesure après le point et garde sa largeur nominale.
`exsurge/markings.moon` (`Mora`) ne kerna donc l'origine du point que dans un
espace de queue ordinaire, jamais dans un `NeumeSpace`. La règle ne dépend ni
de la forme de la note pointée (punctum ou inclinatum) ni de la position
explicite du point : « . », « .0 » (dessous) et « .1 » (dessus) ne changent que
le décalage vertical.

`test/mora_cut_spacing_spec` fixe les deux motifs du défaut, Béniamin
`(f.0hvGF'g)` et « Qui regis » `(hF.hvF'Ef)`, plus « . » et « .1 » : l'écart
point→virga doit valoir `intraNeumeSpacing` à ±0,5 pt. Avant correctif, le
punctum pointé laissait 3,12 pt quand l'inclinatum gardait 6 (intra = 6).
Deux références `svg_spec` changent
(`christus-factus-est-optimal`, `fixture-dextera-domini-verse-1`) : même
motif, la position du point n'écrase plus l'espace de coupure.

Référence GR 1961 (`graduale1961.pdf`, page 78 du PDF, 300 dpi) : interligne
≈ 32,7 px, écart ordinaire entre neumes ≈ 7 px (0,22 interligne), « // »
≈ 12 px (0,37). Le moteur est donc déjà plus large nominalement (/ = 0,5
interligne) : le défaut signalé venait de la compression, pas d'une largeur
fixe trop faible, et il n'y a pas lieu d'élargir les largeurs d'exsurge.

## Écarts minimaux après compression

`minLyricWordSpacing` (une espace de mots) et `minimumDividerSpace`
(l'espace `bar@...` d'une barre) sont des planchers de la mise en page
finale, pas seulement de la condensation :

- `centerDividers` ne reprend jamais l'espace minimal d'une barre ni
  l'espace minimal entre deux mots, y compris dans la cascade qui dégage la
  place de l'astérisque de chœur : la première parole du bloc déplacé est
  protégée même quand une barre ou un custos la sépare de la précédente ;
- `keepWithinStaffRight` plafonne la reprise d'une barre à son espace
  minimal et reporte le trop-plein sur les autres écarts : la répartition
  ordinaire ne change que si une barre aurait franchi son minimum.

Si la place manque, l'astérisque se décale dans la portée ; si le
recouvrement demeure, le mot précédent, depuis son début, ouvre le système
suivant : la ligne se coupe plus tôt et le compte de systèmes peut changer.

`test/compression_minimums_spec` vérifie les deux planchers sur chaque
système des pièces 115 (« Loquebar ») et 476 (« Pro omnibus ») gravées à
échelle réduite.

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
même si des syllabes sans notes y côtoient des notes. Un custos explicite
compte comme une note pour ce classement (`hasNote` dans
`exsurge/chantline.moon`) : son glyphe est posé à une position de portée et
sa parole est gravée dans le même fragment, donc une ligne de custos seuls
(`a(k+) … e(a+)`) garde portée, clé, glyphes et paroles au lieu de tomber
dans le chemin texte seul. Le custos automatique de fin de système ne vit
pas dans les notations du score et reste supprimé sur une ligne sans notes.
Le calcul est fait par `hasNote`/`rangeHasNotes` dans
`exsurge/chantline.moon` (`performLayout`, `createInnerSvgFragment`,
`buildFromChantNotationIndex`) ; `test/rubrique_spec` couvre la rubrique
seule, sa hauteur, le cas témoin et la ligne de custos explicites.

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
d'exsurge au-delà du plafond ; avec `justifyBetweenSyllables`, la répartition
sur tous les points n'a plus de plafond total, mais la décision de coupe
refuse toujours une ligne dont l'étirement moyen dépasse `maxextraspace`.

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

## Insécabilité des syllabes mélismatiques

`unbreakableSyllableNotes`, `unbreakableInitialNotes` et `unbreakableFinalNotes`
(`exsurge/drawing.moon`, défauts 6, 4 et 4) appliquent
`\gresetunbreakablesyllablenotes` dans `isUnbreakableBefore`
(`exsurge/chantline.moon`) : une syllabe de moins de 6 notes reste entière, et
au-delà, ses 4 premières et 4 dernières notes ne se coupent pas du reste ; les
exclusions (clé suivante, barre précédente, début d'une syllabe suivante)
restent celles du port. Le seuil mélismatique était à 10 dans le port initial ;
abaissé à 6, il permet de couper dans un long mélisme (par exemple
`exspéctant`) en gardant le mot entier, conformément au GR 1961 et au LU,
sans changer les seuils de bord. Les options de rendu
`unbreakableSyllableNotes`, `unbreakableInitialNotes` et
`unbreakableFinalNotes` de `gabc_engine` les surchargent si besoin.

## Signes de répétition

« ij. », « iij. » (« ii. », « iii. » dans l'orthographe de 1962) signifient
« bis », « ter » à propos de ce qui précède : `startsWithRepeatSign`
(`exsurge/chantline.moon`) interdit la coupure devant eux dans
`isUnbreakableBefore`, donc dans les deux découpeurs, et `copyBeginningLyrics`
ne les recopie pas sous la clé du système suivant.

Sous la barre finale d'une ligne pleine, `clearRepeatSign` garde une espace de
mots entre le signe et le chant qui le précède. `levelGapsBefore` la reprend par
petites prises à l'écart le plus large, donc surtout autour des barres, dont
l'espace ne descend pas sous `tightBarShare` ; s'il en manque plus de la moitié, renvoi du mot entier et de son signe au
système suivant (`reflowBefore`, comme pour l'astérisque de chœur). Vérifié par
`test/repeat_sign_spec`.
