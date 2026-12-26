-- Annotation sans lettrine : fusionnée au texte de gauche, elle doit être
-- dessinée quel que soit l'interpréteur Lua, même quand titre et sous-titre
-- manquent (liste d'éléments sans trou).
package.path = "./?.lua;./?/init.lua;" .. package.path

harnais = require "harnais"
Engine = harnais.engine!

render = (header, opts = {}) ->
  svg, err = Engine.render "name: P;\n#{header}%%\n(f3) De(h)us(h) (::)\n", 400, opts
  assert svg, "rendu impossible: #{err}"
  svg

svg = render "annotation: Ps.;\n"
_, n = svg\gsub ">Ps%.<", ""
assert n == 1, "annotation sans lettrine dessinée #{n} fois au lieu d'une"
assert not render("")\find('class="Titles"><text', 1, true), "titre dessiné sans annotation"

print "titles_elements_spec: ok"
