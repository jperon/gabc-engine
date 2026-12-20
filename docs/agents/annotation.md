# Annotation au-dessus de la lettrine

L'annotation (`annotation:` en GABC, « Intr. / 2 », « Comm. / 7 ») est le
petit texte à deux lignes placé au-dessus de la lettrine. Sa taille est
`textStyles.annotation.size` ; `annotationScale` (défaut 1) la multiplie.
`annotationseparation` et `annotationpadding` sont des dimensions
(voir dimensions.md).

## Taille par défaut : proportionnelle à la portée

Décision de décembre 2026 : le corps de l'annotation se rapporte à la
**portée** (taille de note, `staffsize`), pas au corps des paroles. Le
`textscale` du profil (paroles volontairement grandes au lutrin) ne
l'agrandit donc plus. Dans le Graduale Romanum 1961, l'annotation tient dans
l'espace au-dessus de la lettrine, à l'échelle de la portée.

`annotationStaffRatio = 2,93` (exsurge/drawing.moon) :

```
taille de l'annotation = staffInterval × 2,93 × annotationScale
```

`staffInterval` est le demi-espacement entre deux lignes de portée ; 2,93
vaut `0,69 × 2 / 0,47`, où 0,69 est le rapport mesuré ci-dessous et 0,47 la
hauteur de x (en em) de la police de texte par défaut.

### Protocole

Pages rendues à 150 dpi (`pdftoppm -r 150 -gray`) puis mesurées en pixels
sur l'image binaire (seuil 150) :

- espacement des lignes de portée : médiane des écarts entre lignes
  consécutives (143 écarts sur les six pages : 16,0 px, de 15,5 à 17,5) ;
- hauteur d'encre des lettres de l'annotation (profil de lignes) : hauteur
  de x d'une minuscule sans ascendante ni descendante, hauteur de capitale
  de « I » / « C » / du chiffre de mode. Ces hauteurs sont celles du tableau
  déjà mesuré (vérifié sur la page 27 : « Introitus. 8. », x = 10, cap. = 15).

Graduale Romanum 1961 : `/home/jacques/Musique/Gregorien/graduale1961.pdf`.

### Mesures

| page | annotation | x ann. | cap. ann. | x / portée | cap. / portée |
| --- | --- | --- | --- | --- | --- |
| 27 | `Introitus.` + `8.` | 10 | 15 | 0,63 | 0,94 |
| 30 | `Intr.` + mode | 11 | 16 | 0,69 | 1,00 |
| 32 | `Comm.` | 11 | — | 0,69 | — |
| 39 | `Intr.` + mode | 12 | 13 | 0,75 | 0,81 |
| 50 | `Intr.` + `6` | 11 | 16 | 0,69 | 1,00 |
| 56 | `Comm.` + `6.` | 11 | 16 | 0,69 | 1,00 |

Moyenne : hauteur de x / espacement de portée = **0,69** ; capitale / portée
= 0,95. C'est la hauteur de x qui est retenue, la plus comparable entre
l'italique de l'annotation et le romain des paroles (le rapport capitale / x
diffère d'une fonte à l'autre).

### Comparaison au moteur

Espacement de portée de 12 px (demi-intervalle 6) et police de texte à
14,4 px (taille de base 16 × 0,9 pour les paroles) :

| réglage | corps de l'annotation | x / portée |
| --- | --- | --- |
| moteur, `2/3` (intégration) | 10,67 | 0,40 |
| moteur, `0,9` (essai rejeté, = paroles) | 14,4 | 0,54 |
| Graduale 1961 | — | 0,69 |
| nouveau défaut | 17,58 | 0,69 |

Au lutrin (notescale 2,052, textscale 3,186 ; base de l'adaptateur pur :
portée 12 px, texte 18 px), soit un demi-intervalle de 12,312 px et un
espacement de 24,624 px :

| réglage | corps | / paroles | x / portée |
| --- | --- | --- | --- |
| moteur, `2/3` (intégration) | 38,23 px | 0,667 | 0,73 |
| moteur, `0,9` (essai rejeté) | 51,61 px | 0,900 | 0,99 |
| nouveau défaut | 36,07 px | 0,629 | 0,69 |

Les paroles du lutrin font 57,35 px (hauteur de x 26,95 px à 0,47 em) : le
corps de l'annotation ne les suit plus, seule la portée le règle. Au
contraire, l'essai `0,9` valait 0,99 de l'espacement de portée, d'où l'aspect
trop gros au-dessus de la lettrine.

## Effet sur la mise en page

La marge gauche de la portée réserve la largeur de l'annotation quand elle
dépasse l'indentation de la lettrine (chant.moon, `lineExtent`, facteur 1,1) :
une annotation plus large peut décaler le premier système vers la droite.
C'est une position induite, pas un déplacement des notes dans la ligne (voir
annotation_margin_spec et annotation_scale_spec).

## Références SVG

Les références du corpus (`test/reference`) ont été régénérées depuis le port
avec `GABC_BLESS_REFERENCE=1` (voir `docs/agents/references.md`) : la règle
CSS `.annotation` y porte la taille du défaut proportionnel. Sur les 117
fichiers touchés, seule cette règle change (`font-size` 10,67 → 18,31 px) ;
le corpus n'a pas d'annotation gravée, aucun élément du dessin ne bouge.
