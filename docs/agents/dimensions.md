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
| `intersyllablespacenotes` | `intersyllablespacenotes` | `DefaultTrailingSpace` | 2 (1 interligne) | staffInterval |
| `spaceafterlineclef` | `spaceafterlineclef` | espace clé de ligne→1re note (`ChantLine`) | 1.6018 | interligne |
| `interwordspacenotes` | `interwordspacenotes` | espace inter-verbal (`ChantLine.positionNotationElement`) | 0.5 | interligne |
| `alterationspace` | `alterationspace` | `TrailingSpaceForAccidental` | 1 | interligne |
| `spaceabovelines` | `spaceabovelines` | `minSpaceAboveStaff` | 2 | interligne |
| `spacelinestext` | `spacelinestext` | `minSpaceBelowStaff` | 1 | interligne |
| `afterinitialshift` | `afterinitialshift` | `textStyles.dropCap.padding` | 1 | interligne |
| — | `dropcapscale` | `textStyles.dropCap.size` | 4 | × |
| `annotationseparation` | `annotationseparation` | `textStyles.annotation.separation` | 0.25 | interligne |
| `bar@virgula` | `bar@virgula` | espace autour de `` ` `` | 1.2696 | interligne |
| `bar@virgula@short` | `bar@virgula@short` | idem, notes graves | 0.9054 | interligne |
| `bar@virgulaparen` | `bar@virgulaparen` | idem, entre parenthèses | 1.2696 | interligne |
| `bar@virgulaparen@short` | `bar@virgulaparen@short` | idem, notes graves | 0.9054 | interligne |
| `bar@minimis` | `bar@minimis` | espace autour de `^` | 1.2696 | interligne |
| `bar@minimis@short` | `bar@minimis@short` | idem, notes graves | 0.8357 | interligne |
| `bar@minima` | `bar@minima` | espace autour de `,` | 1.2696 | interligne |
| `bar@minima@short` | `bar@minima@short` | idem, notes graves | 0.8357 | interligne |
| `bar@minimaparen` | `bar@minimaparen` | idem, entre parenthèses | 1.2696 | interligne |
| `bar@minimaparen@short` | `bar@minimaparen@short` | idem, notes graves | 0.8357 | interligne |
| `bar@minor` | `bar@minor` | espace autour de `;` | 1.2696 | interligne |
| `bar@dominican` | `bar@dominican` | espace autour d'une barre dominicaine | 1.2696 | interligne |
| `bar@maior` | `bar@maior` | espace autour de `:` | 1.2696 | interligne |
| `bar@finalis` | `bar@finalis` | espace autour de `::` au milieu du chant | 1.2696 | interligne |
| `bar@finalfinalis` | `bar@finalfinalis` | espace autour de `::` final | 2.0314 | interligne |
| — | `spacebetweensystems` | `spaceBetweenSystems` | 1.5 | interligne |
| — | `maxextraspace` | `maxExtraSpaceInStaffIntervals` | 0.5 | interligne |
| — | `annotationpadding` | `textStyles.annotation.padding` | 1 | interligne |
| — | `ledgerlineoverhang` | débord des lignes supplémentaires | 1.0157 | interligne |
| — | `custosledgerlineoverhang` | débord des lignes supplémentaires du custos | 0.6347 | interligne |
| — | `condensingtolerance` | `condensingTolerance` | 0.3 | × |
| — | `versesignretreat` | recul du signe de verset (fraction de sa largeur) | 0.75 | × |

Les défauts du moteur ne sont pas toujours ceux de `gsp-default.tex` (par
exemple `spaceabovelines` vaut ici 2 interlignes, contre 0 cm chez Gregorio) :
ce tableau documente le rendu actuel du moteur, pas le rendu Gregorio.

## Espace inter-syllabique

`intersyllablespacenotes` est l'espace minimal entre deux notations de
syllabes différentes (paroles d'un même mot) : `DefaultTrailingSpace` le
multiplie par `staffInterval`. Comme les lignes de la portée sont espacées de
`2 * staffInterval` (`chantline.moon`), un `staffInterval` est un
demi-interligne : le défaut `2` vaut exactement un interligne de portée.

Cette valeur est calibrée sur le Graduale Romanum de 1961 (Introït Gaudete,
3e dimanche de l'Avent, GR p. 6) : le blanc minimal entre deux neumes de
syllabes différentes y mesure environ 0,85 interligne (médiane ≈ 1,07). L'ancien
défaut `1.25` ne donnait que 0,625 interligne, d'où des notes trop serrées.

## Tirets de syllabe

Un tiret n'est dessiné entre deux syllabes d'un même mot que s'il a la place
de tenir. `hyphenThreshold` (option de contexte, défaut `1`) est un multiple
de la largeur naturelle du tiret : en dessous, le tiret est supprimé et la
parole suivante est rapprochée jusqu'à toucher la précédente (le mot se lit
d'un bloc), sans déplacer les notes. La règle suit le Graduale Romanum de
1961 : les syllabes collées n'ont pas de tiret, le tiret apparaît dès que la
place existe. `alwaysDrawConnector` force le tiret (comportement historique),
et un tiret explicite écrit dans le GABC reste toujours tracé.

Entre deux mots, le tiret est retiré mais l'espace de mot demeure : au
moins la largeur d'une espace de la police des paroles, jamais de chevauchement.
Un groupe de notes sans parole (second néume d'une syllabe, barre collée)
marque en effet la syllabe précédente comme « milieu de mot » alors qu'elle
termine le mot ; sans cette garde, le rapprochement soudait deux mots
(« dico » et « gau- » dans l'Introït Gaudete). La garde vaut aussi après une
syllabe finale (ponctuation comprise), même séparée du mot suivant par une
barre sans parole : « co, » et « gau » dans le même Introït. La reprise de
place en fin de système (`keepWithinStaffRight`) respecte cet écart : les
prises d'espace dans les notations sans parole (barre, texte) qui séparent les
deux mots décalent la parole suivante et ne peuvent plus l'annuler.

## Espace après la clé

`spaceafterlineclef` sépare la clé qui ouvre chaque ligne (avec son éventuelle
armure) de la première note. Sa valeur par défaut est celle de
`gregoriotex-gsp-default.tex` (0,23 cm, soit 1,6018 interligne) : auparavant le
moteur réutilisait l'espace inter-syllabique ordinaire (1,25 interligne), plus
serré que Gregorio. Le texte de la première syllabe garde en outre au moins un
demi-espace interglyphe après le bord droit de la clé, même quand la
justification condense la ligne.

## Espaces autour des barres

Chaque barre reçoit l'espace `bar@...` de son type **des deux côtés**, comme
`\gre@writebar` qui place le même skip avant et après le glyphe
(`gregoriotex-signs.tex`) : il s'ajoute à l'espace neumatique ou inter-syllabe
ordinaire. Les valeurs par défaut sont les bases de skip de
`gregoriotex-gsp-default.tex` (0,1823 cm pour toutes les barres, 0,29169 cm
pour la finale finale, 0,13/0,12 cm pour les variantes `@short`), converties
dans l'unité du moteur.

La variante `@short` est choisie quand les notes qui entourent la barre sont
strictement plus basses que `g` (sol), pour les barres qui en ont une. Les
variantes `@standalone@text`/`@notext` de Gregorio ne sont pas exposées : le
moteur ne distingue pas une syllabe de barre isolée. `bar@finalfinalis`
s'applique à la double barre qui n'a plus de note après elle, `bar@finalis`
aux autres.

La partie élastique n'est pas dans la dimension : la justification utilise
déjà l'étirement de barre de Gregorio (`barStretch` = 0,22787 cm dans
`exsurge/linebreaking.moon`) et la compression passe par
`condensingtolerance` ; sous `minimumDividerSpace` (activé par
`gabc_engine`), l'espace de barre n'est pas compressible en dessous de sa
valeur, sauf en dernier recours pour garder la barre dans le système.

Quand un défaut change exprès et que l'oracle JS ne peut pas exprimer le
nouveau réglage (dimensions propres au port), les références de `svg_spec` se
régénèrent avec `GABC_BLESS_REFERENCE=1 sh test/run.sh svg_spec.lua`, puis se
vérifient en relançant `svg_spec` sans la variable ; le message de commit doit
justifier l'écart à l'oracle.

## Lettrine

`dropcapscale` donne la taille de la lettrine texte en multiple de la taille
du texte (défaut 4, rendu historique). Quand la lettrine s'étend sur
plusieurs lignes, elle est ensuite ajustée à la hauteur des lignes
(`fitDropCap`) : le facteur joue surtout sur une lettrine d'une ligne, et sur
la position de l'annotation au-dessus d'elle, qui se place d'après le haut de
la lettrine.

## Constantes relevées, non exposées

Ces valeurs restent codées en dur ; elles sont soit géométriques (liées au
dessin d'un glyphe), soit déjà réglées par une autre option.

| Constante | Emplacement | Correspondance GregorioTeX | Pourquoi |
| --- | --- | --- | --- |
| `staffLineCount = 4` | `exsurge/drawing.moon`, `exsurge/chant.moon` | en-tête GABC `staff-lines` | nombre de lignes, pas une dimension |
| `neumeSpaceMultipliers = { "/0": 0.5, "/!": 1, "/": 1, "//": 2 }` | `exsurge/drawing.moon` | espaces neumatiques explicites du GABC | pas des barres : les barres ont leurs `bar@...` ci-dessus ; `!` ne change que l'insécabilité. Le blanc n'y est pas : il vaut une note entière, la largeur d'un punctum (`NeumeSpace`, `exsurge/gabc.moon`), soit deux « / » à `interglyphspace` 0,5 |
| tailles de texte (lyric 0,9 ; translation 0,75 ; title 3/2 ; annotation 2,93 × staffInterval, proportionnelle à la portée) | `textTypeDefinitions`, `exsurge/drawing.moon` | tailles de police Gregorio | réglées par `text_scale` / la police ; annotation mesurée sur les livres, voir annotation.md |
| `lineHeight` des paroles (× 1,1) | `exsurge/chantline.moon` | `spacelinestext`/`baselineskip` | interligne du texte, lié à la police |
| `NabcDimensions` (`interElementSpace` 0,06927 cm, `largerSpace` 0,10938 cm, `aboveLinesRaise` 0,17351 cm, `aboveLinesHeight` 0,3 cm, `belowLinesHeight` 0,6 cm) | `exsurge/drawing.moon` | `nabcinterelementspace`, `nabclargerspace`, `abovelinesnabcraise`, `abovelinesnabcheight`, `belowlinesnabcheight` | dimensions propres au NABC, à exposer séparément |
| marges et décalages des signes (`minDistanceAway` 0,25 ; 0,2/0,75/1,75…) | `exsurge/markings.moon`, `exsurge/signs.moon` | `choralsigndownshift`, `choralsignupshift`, `spacebeforesigns`… | géométrie des glyphes |
| `threshold = 128` | `gabc_dropcap.moon` | — | seuil de masque, pas une dimension |

`gabc_engine.moon` a déjà ses propres réglages pour les échelles et la
lettrine : `set_sizes` (`note_scale`, `text_scale`, `nabc_scale`),
`set_base_sizes` (`base_staff`, `base_text`), les options `dropCapLines`,
`dropCapImageHeight`, `dropCapMargin`, et l'échelle/les décalages du dessin de
la lettrine image (`dropCapImageScale`, `dropCapImageX`, `dropCapImageY`, voir
dropcap-image.md). Seules restent en dur la largeur de secours de `parse_size`
(400) et les capacités de pagination, qui ne sont pas des dimensions de
gravure.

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
