-- annotation_color ne colore que l'annotation du mode au-dessus de la
-- lettrine : les lignes de portée gardent leur couleur, et staff_line_color
-- seul garde son comportement (lignes et accents compris).
package.path = "./?.lua;./?/init.lua;" .. package.path

Engine = require "gabc_engine"
require("gabc_env").set require "gabc_pure"

source = table.concat {
  "name: AnnotColor;"
  "mode: 8;"
  "%%"
  "(c4) Al(f)le(g)lu(h)ia(i) (::)"
}, "\n"
source ..= "\n"

render = (opts) ->
  svg, err = Engine.render source, 400, opts
  assert svg, "rendu impossible: #{err}"
  svg

-- Couleur de chaque ligne de portée (attribut stroke de class="staffLine").
staff_strokes = (svg) ->
  out = {}
  for stroke in svg\gmatch 'stroke="([^"]*)"[^>]-class="staffLine"'
    out[#out + 1] = stroke
  out

-- Style du tspan de l'annotation.
annotation_style = (svg) ->
  element = svg\match 'class="annotation".-</text>'
  assert element, "annotation absente du SVG"
  style = element\match '<tspan[^>]-style="([^"]*)"'
  assert style, "tspan de l'annotation absent"
  style

default = render {}
assert #staff_strokes(default) > 0, "aucune ligne de portée"
for stroke in *staff_strokes(default)
  assert stroke == "#000", "défaut : ligne de portée à #{stroke}"
assert not (annotation_style(default)\match "fill"), "défaut : annotation colorée"

annotated = render { annotation_color: "#c00000" }
for stroke in *staff_strokes annotated
  assert stroke == "#000", "annotation_color : ligne de portée à #{stroke}"
assert (annotation_style(annotated)\match "fill: #c00000"), "annotation_color : annotation non colorée"

-- staff_line_color seul : comportement inchangé, lignes et annotation rouges.
staffed = render { staff_line_color: "#c00000" }
for stroke in *staff_strokes staffed
  assert stroke == "#c00000", "staff_line_color : ligne à #{stroke}"
assert (annotation_style(staffed)\match "fill: #c00000"), "staff_line_color : annotation non colorée"

print "annotation_color_spec: ok"
