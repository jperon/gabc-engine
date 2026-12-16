-- Annotation plus large que la lettrine : la marge gauche de la portée doit
-- réserver sa place. Le moteur centre l'annotation sur staffLeft / 2
-- (chantline.moon) ; un rendu qui honore text-anchor la centre, un rendu qui
-- l'ignore la dessine à partir de cette abscisse. Pour qu'elle ne franchisse
-- jamais le bord gauche prévu dans les deux cas, il faut staffLeft >= 2 x
-- largeur d'annotation.
package.path = "./?.lua;./?/init.lua;" .. package.path

Engine = require "gabc_engine"
require("gabc_env").set require "gabc_pure"

source = table.concat {
  "name: Probe;"
  "annotation: Comm.;"
  "%%"
  "(c4) Al(f)le(g)lu(h)ia(i) (::)"
}, "\n"
source ..= "\n"

render = (opts) ->
  svg, err = Engine.render source, 400, opts
  assert svg, "rendu impossible: #{err}"
  svg

-- Abscisse du texte d'annotation (ancre du milieu) et bord gauche de la
-- portée (x1 de la première ligne de portée).
annotation_x = (svg) ->
  x = svg\match '<text x="([%d%.%-]+)"[^>]-class="annotation"'
  assert x, "annotation absente du SVG"
  tonumber x

staff_left = (svg) ->
  x = svg\match 'x1="([%d%.%-]+)"[^>]-class="staffLine"'
  assert x, "ligne de portée absente du SVG"
  tonumber x

-- Largeur du texte avec la police factice du harnais (gabc_fake) : avance
-- 500 unités pour 1000 em par unité UTF-16. L'annotation est ASCII, donc la
-- longueur UTF-16 est la longueur de la chaîne.
annotation_width = (svg) ->
  size = tonumber svg\match '<text[^>]-class="annotation"[^>]-font%-size="([%d%.]+)"'
  text = svg\match '<text[^>]-class="annotation"[^>]*>(.-)</text>'
  assert size and text, "annotation absente du SVG"
  text = text\gsub "<[^>]->", ""
  assert (text\match "^[%z\1-\127]*$"), "texte non ASCII : largeur UTF-16 à ajuster"
  0.5 * size * #text

-- Lettrine de deux lignes (largeur 16) : l'annotation « Comm. » (largeur 30)
-- est plus large qu'elle.
svg = render { dimensions: { dropcapscale: 2 } }
x = annotation_x svg
width = annotation_width svg
left = staff_left svg
assert width > 0, "annotation vide"
-- Ancrage honoré : le bord gauche de l'annotation reste sur la page.
assert x - width / 2 >= -0.01,
  "annotation hors page à gauche : x=#{x}, largeur=#{width}"
-- Ancrage ignoré : le bord droit de l'annotation ne doit pas atteindre la
-- portée.
assert x + width <= left + 0.01,
  "annotation sur la portée : x=#{x}, largeur=#{width}, portée=#{left}"

print "annotation_margin_spec: ok"
