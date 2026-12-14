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
