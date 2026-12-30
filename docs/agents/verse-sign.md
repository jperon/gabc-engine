# Signes de verset (℣., ℟.)

Le signe est produit par `generateSpansFromText` (`exsurge/drawing.moon`) :
`<sp>V/</sp>.` ou `V/.` devient un span `℣.` (ou `V.` selon le parseur) avec
la police `Exsurge Characters`, couleur de rubrique. C'est le premier span de
la parole de la première syllabe du verset ; le centrage de la parole sur la
voyelle de la syllabe le rejette à gauche de la note, et après une barre ou
une clé suivie d'un note espacée par la justification il laisse un blanc
important entre la barre et le signe.

## Jamais de coupure de ligne entre la barre et le signe

`hasVerseSign` (`exsurge/chantline.moon`) reconnaît le signe en tête de la
première parole d'une notation. Les deux découpeurs l'utilisent pour ne pas
préférer une coupure après la barre qui le précède : en glouton, la préférence
de barre (`barBreakPreference`, seuil proportionnel au poids) est ignorée ; en
optimal, la pénalité de barre retombe au prix ordinaire d'une fin d'élément.
Le signe peut donc suivre la barre sur le même système (GR 1961 : le ℣ de
l'Alleluia suit la double barre du jubilus), et la coupure suivante tombe à la
barre pleine d'après. Sans cela, une double barre en fin de système captait
toute la préférence et le verset ouvrait le système suivant.

## Recul

`ChantLine.retreatVerseSigns` (`exsurge/chantline.moon`, appelée après
`keepWithinStaffRight`) applique au premier span un décalage négatif
(`xOffset`, rendu par l'attribut `x` du `tspan`) : le signe seul recule vers
la barre ou la clé précédente, le reste de la parole et les notes ne bougent
pas. Conditions :

- le premier span est un signe de verset (`verseSignSpan`) ;
- une parole précédente existe sur la même rangée de paroles (pas de recul en
  début de ligne) ;
- une barre ou une clé précède le signe, sans parole entre elle et lui ;
- le recul est borné par `versesignretreat × largeur du signe` et par l'écart
  disponible avec la parole précédente (`lyricWordGap`), jamais avant
  `staffLeft`.

Le signe étant dans la ligne des paroles, sous la portée, il peut passer sous
la barre ou la clé sans les masquer. La justification n'est pas modifiée : le
blanc entre la parole précédente et le signe diminue, l'écart signe→mot
augmente d'autant (les notes restent en place).

Le recul est recalculé depuis zéro à chaque passe (une ligne peut être
remise en page plusieurs fois) : il ne se cumule jamais. Un signe replié sur
une nouvelle ligne de texte garde le décalage de son alignement et ne recule
pas.

## Dimension

`versesignretreat` (`exsurge/dimensions.moon`) : ratio, défaut `0.75`
(fraction de la largeur du signe ; `0` désactive le recul). Réglable par
profil (`gabc.versesignretreat` ou option `\gabcfile`), et présent dans
`dimensions_key` quand il est surchargé.
