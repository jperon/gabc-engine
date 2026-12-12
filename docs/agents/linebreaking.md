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
