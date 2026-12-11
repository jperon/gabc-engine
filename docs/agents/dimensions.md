# Dimensions de mise en page

Les dimensions du rendu sont nommées et configurables via
`opts.dimensions` (voir `exsurge/dimensions.moon`). Les noms sont ceux de
GregorioTeX quand une correspondance existe ; les valeurs par défaut
reproduisent exactement le rendu historique (SVG identique à options vides).

Références : `GregorioRef` et `Command_Index_User.tex` (section « Fine Tuning
Dimensions »), valeurs de `gregoriotex-gsp-default.tex`.

## Unités

Unité canonique des longueurs : **l'interligne de portée** (distance entre deux
lignes de la portée), comme les dimensions « scalable » de Gregorio.

- `staff`, `si`, `em` : un interligne de portée. `em` est ici relatif à la
  portée, pas la taille de police TeX.
- `pt`, `bp`, `pc`, `in`, `cm`, `mm`, `dd`, `cc`, `ex`, `sp` : converties avec
  la référence de `exsurge/texlengths.moon` (un interligne = 267750 sp), soit
  1 pt ≈ 0,244766 interligne, 1 mm ≈ 0,696425 interligne, 1 cm ≈ 6,96425
  interlignes.
- Nombre nu : dans l'unité canonique de la dimension (interligne pour une
  longueur, multiplicateur pour un ratio).
- `%` : pourcentage. Pour une longueur, pourcentage de la valeur par défaut ;
  pour un ratio, pourcentage du multiplicateur (200 % = 2).

## Dimensions exposées

| Nom GregorioTeX | Option (`opts.dimensions`) | Champ du moteur | Défaut | Unité |
| --- | --- | --- | --- | --- |
| `\grechangestaffsize` | `staffsize` | `staffInterval` | 1 | × |
| `\grechangestafflinethickness` | `stafflinethickness` | `staffLineWeight` | 1 | × |
| `interglyphspace` | `interglyphspace` | `intraNeumeSpacing` | 0.5 | interligne |
| `intersyllablespacenotes` | `intersyllablespacenotes` | `DefaultTrailingSpace` | 1.25 | interligne |
| `interwordspacenotes` | `interwordspacenotes` | espace inter-verbal (`ChantLine.positionNotationElement`) | 0.5 | interligne |
| `alterationspace` | `alterationspace` | `TrailingSpaceForAccidental` | 1 | interligne |
| `spaceabovelines` | `spaceabovelines` | `minSpaceAboveStaff` | 2 | interligne |
| `spacelinestext` | `spacelinestext` | `minSpaceBelowStaff` | 1 | interligne |
| `afterinitialshift` | `afterinitialshift` | `textStyles.dropCap.padding` | 1 | interligne |
| `annotationseparation` | `annotationseparation` | `textStyles.annotation.separation` | 0.25 | interligne |
| — | `spacebetweensystems` | `spaceBetweenSystems` | 1.5 | interligne |
| — | `maxextraspace` | `maxExtraSpaceInStaffIntervals` | 0.5 | interligne |
| — | `annotationpadding` | `textStyles.annotation.padding` | 1 | interligne |
| — | `ledgerlineoverhang` | débord des lignes supplémentaires | 1.0157 | interligne |
| — | `custosledgerlineoverhang` | débord des lignes supplémentaires du custos | 0.6347 | interligne |
| — | `condensingtolerance` | `condensingTolerance` | 0.3 | × |

Les défauts du moteur ne sont pas toujours ceux de `gsp-default.tex` (par
exemple `spaceabovelines` vaut ici 2 interlignes, contre 0 cm chez Gregorio) :
ce tableau documente le rendu actuel du moteur, pas le rendu Gregorio.

## Constantes relevées, non exposées

Ces valeurs restent codées en dur ; elles sont soit géométriques (liées au
dessin d'un glyphe), soit déjà réglées par une autre option.

| Constante | Emplacement | Correspondance GregorioTeX | Pourquoi |
| --- | --- | --- | --- |
| `staffLineCount = 4` | `exsurge/drawing.moon`, `exsurge/chant.moon` | en-tête GABC `staff-lines` | nombre de lignes, pas une dimension |
| `neumeSpaceMultipliers = { "/0": 0.5, "/!": 1, "/": 1, "//": 2, " ": 2 }` | `exsurge/drawing.moon` | `bar@virgula`, `bar@minor`, `bar@maior`, `bar@rubber`… | espaces de barres, dépendants du type de barre |
| tailles de texte (lyric 0,9 ; translation 0,75 ; annotation 2/3 ; dropCap 4 ; title 3/2) | `textTypeDefinitions`, `exsurge/drawing.moon` | tailles de police Gregorio | réglées par `text_scale` / la police |
| `lineHeight` des paroles (× 1,1) | `exsurge/chantline.moon` | `spacelinestext`/`baselineskip` | interligne du texte, lié à la police |
| `NabcDimensions` (`interElementSpace` 0,06927 cm, `largerSpace` 0,10938 cm, `aboveLinesRaise` 0,17351 cm, `aboveLinesHeight` 0,3 cm, `belowLinesHeight` 0,6 cm) | `exsurge/drawing.moon` | `nabcinterelementspace`, `nabclargerspace`, `abovelinesnabcraise`, `abovelinesnabcheight`, `belowlinesnabcheight` | dimensions propres au NABC, à exposer séparément |
| marges et décalages des signes (`minDistanceAway` 0,25 ; 0,2/0,75/1,75…) | `exsurge/markings.moon`, `exsurge/signs.moon` | `choralsigndownshift`, `choralsignupshift`, `spacebeforesigns`… | géométrie des glyphes |
| `FINAL_BAR_SPACE_FACTOR = 2.0314` | `exsurge/chantline.moon` | `bar@finalfinalis` | seulement avec `minimumDividerSpace` |
| `threshold = 128` | `gabc_dropcap.moon` | — | seuil de masque, pas une dimension |

`gabc_engine.moon` a déjà ses propres réglages pour les échelles et la
lettrine : `set_sizes` (`note_scale`, `text_scale`, `nabc_scale`),
`set_base_sizes` (`base_staff`, `base_text`) et les options `dropCapLines`,
`dropCapImageHeight`, `dropCapMargin`. Seules restent en dur la largeur de
secours de `parse_size` (400) et les capacités de pagination, qui ne sont pas
des dimensions de gravure.

## API

```lua
local svg = require("gabc_engine").render(source, width, {
  dimensions = {
    staffsize = 2,                     -- portée deux fois plus grande
    interwordspacenotes = "0.29cm",     -- unité TeX acceptée
    interglyphspace = "120%",           -- 120 % du défaut
  },
})
```

Les noms et unités inconnus lèvent une erreur lisible :
`gabc: dimension inconnue « foo »` ou
`gabc: unité inconnue « zz » pour la dimension interglyphspace`.
