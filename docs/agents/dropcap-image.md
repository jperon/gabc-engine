# Lettrine image, décalages et annotation

`DropCapImage` (exsurge/drawing.moon) dessine une image à la place de la
lettrine texte. La boîte de mise en page (`bounds`, `origin`) reste celle que
le moteur ajuste aux lignes qu'elle couvre : la hauteur en lignes, la coupure
des systèmes et le placement ne bougent pas. Seuls l'image dessinée et les
retraits des lignes suivent la géométrie dessinée.

## Options

Transmises par `gabc_engine.moon` (render_options) à `exsurge/init.moon`, puis
au contexte (`ChantContext`) :

| option | défaut | sens |
| --- | --- | --- |
| `dropCapImage` | nil | image décodée par l'hôte `{ width, height, rows, href }` |
| `dropCapImageHeight` | `dropCapLines` | hauteur explicite, en lignes de chant |
| `dropCapMargin` | rembourrage de la lettrine | écart après l'encre, en interlignes de portée |
| `dropCapImageScale` | 1 | échelle du dessin, indépendante de la hauteur en lignes |
| `dropCapImageX` | 0 | décalage horizontal `{ value, unit }` |
| `dropCapImageY` | 0 | décalage vertical `{ value, unit }` (positif = vers le bas) |

Unité d'un décalage : `staff` (interlignes de portée, défaut), `svg` (unités
SVG, 1/96 in) ou `fraction` (fraction de la largeur dessinée pour x, de la
hauteur dessinée pour y). Le paquet sile-gabc les résout depuis `initialscale`,
`initialxoffset` et `initialyoffset` avec les mêmes unités.

## Géométrie dessinée

`DropCapImage\drawnGeometry` multiplie `bounds.width`, `bounds.height` et
`origin.y` par l'échelle, puis calcule :

- `left = rembourrage + x` : abscisse du bord gauche de l'image ;
- `yoffset = y` : descente de l'image.

Le retrait de chaque ligne est le bord droit de l'encre de sa bande, mis à
l'échelle, plus la marge, ajouté à `left` et borné à 0 (le texte ne commence
jamais à gauche du cadre). Les bandes se recouvrent de 10 % de leur hauteur de
part et d'autre, et le décalage y les décale : les systèmes ne sont pas
forcément répartis régulièrement dans l'image, une ligne dont l'étendue
franchit une frontière doit encore dégager l'encre de la bande voisine. La
dernière bande va jusqu'au bas de l'image.

## Annotation

Une annotation seule est placée par `ChantLine`. Un groupe d'annotations
(`Annotations`, deux lignes d'en-tête) calcule son décalage dans
`recalculateMetrics` / `updateBounds`, mais la première ligne dessine chaque
annotation séparément : `Annotation\createSvgFragment` applique donc ce
décalage au dessin, puis rend les bounds. Avec une lettrine image, chaque ligne
est centrée sur l'image dessinée (`dropcapCenter`) au lieu de la boîte de mise
en page.

## Résultat du rendu

Comme `gabc_engine.lyric_width_scale`, le moteur expose la dernière mise en
page : `gabc_engine.dropcap_geometry` (`{x, y, width, height}` en unités SVG,
nil sans image dessinée) et `gabc_engine.left_overflow` (>= 0, débordement à
gauche de l'image et de l'annotation). Avec `targetlines` ou une sonde
(`line_counts`), plusieurs mises en page ont lieu : c'est la dernière qui est
rapportée. L'ancien habillage du paquet cumulait le débordement maximal sur
toutes les mises en page ; la géométrie dessinée, elle, était déjà celle de la
dernière.

## Décodage par l'hôte

Le moteur reste pur : `gabc_env.load_image` fournit l'image décodée (voir
README.md, « Drop caps »). Sans décodeur ou en cas d'échec, la lettrine texte
est conservée avec un avertissement.
