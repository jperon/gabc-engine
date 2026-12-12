# Coupures de ligne

Deux découpeurs coexistent :

- **glouton** (`ctxt.lineBreaking = "greedy"`, défaut) : `ChantLine` pose les
  notations de gauche à droite et coupe quand la suivante ne tient plus
  (`exsurge/chantline.moon`, boucle de `layoutChantLines`). Une barre de
  division ne commence jamais un système : si elle ne tient pas, elle déborde
  sur la ligne courante plutôt que d'ouvrir une portée vide (commentaire vers
  les lignes 715-726).
- **optimal** (`ctxt.lineBreaking = "optimal"`) : `exsurge/linebreaking.moon`
  choisit les coupures de tout le score par démérrites, comme TeX.

## Préférence de coupure aux barres

`ctxt.barBreakPreference` (option de rendu `barBreakPreference`, défaut `1`)
grade la pénalité `afterBar` du découpeur optimal selon l'importance de la
barre. `0` rétablit la pénalité fixe `-200` d'exsurge amont ; `1` multiplie
cette pénalité par le poids de la barre ; les valeurs supérieures renforcent
encore la préférence. Une valeur négative est traitée comme `0`.

Pénalité : `-200 × (1 + préférence × (poids − 1))`.

| Barre | `spaceName` | Poids |
| --- | --- | --- |
| virgula `` ` `` | `bar@virgula` | 1 |
| divisio minimis `^` | `bar@minimis` | 1 |
| divisio minima `,` | `bar@minima` | 1.5 |
| divisio minor `;` | `bar@minor` | 2 |
| barre dominicaine | `bar@dominican` | 2 |
| divisio maior `:` | `bar@maior` | 3 |
| finalis / double `::` | `bar@finalis` | 4 |

À `1`, une virgula garde `-200`, une minor vaut `-400`, une maior `-600` et
une finalis `-800` : les grandes barres attirent la coupure, les petites la
laissent au mot suivant. Le découpeur glouton ne lit pas ces pénalités : il
n'est pas affecté par l'option (il ne coupe déjà jamais avant une barre).
