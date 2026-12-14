-- rubric_italics traverse la façade gabc_engine : render_opts.rubric_italics
-- doit atteindre exsurge (opts.rubric_italics). Sans ce mapping, le défaut du
-- moteur (true) l'emportait et l'option du paquet SILE restait sans effet.
package.path = "./?.lua;./?/init.lua;" .. package.path

Engine = require "gabc_engine"
require("gabc_env").set require "gabc_pure"

source = table.concat {
  "name: RubricEngine;"
  "%%"
  "(c4) <i>Ps.</i> Con(g)fi(hj)te(h) (::)"
}, "\n"
source ..= "\n"

render = (opts) ->
  svg, err = Engine.render source, 400, opts
  assert svg, "rendu impossible: #{err}"
  svg

-- Style du tspan qui porte la fin de l'abréviation « Ps. » (le texte peut
-- être découpé en « P » + « s. » selon la césure des spans).
ps_style = (svg) ->
  for attrs, text in svg\gmatch '<tspan([^>]*)>([^<]*)</tspan>'
    if text == "s."
      style = attrs\match 'style="([^"]*)"'
      assert style, "style absent du tspan « s. »"
      return style
  error "Ps. absent du SVG"

rubricColor = "#d00"

default = render {}
assert (ps_style(default)\match "fill:%s*" .. rubricColor), "défaut : Ps. doit être rouge"

plain = render { rubric_italics: false }
assert not (ps_style(plain)\match "fill"), "rubric_italics: false doit laisser Ps. noir"

coloured = render { rubric_italics: true }
assert (ps_style(coloured)\match "fill:%s*" .. rubricColor), "rubric_italics: true doit colorer Ps."

print "rubric_italics_engine_spec: ok"
