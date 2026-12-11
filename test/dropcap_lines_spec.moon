-- Lettrine de N lignes : initial-style accepte N quelconque (extension au-delà
-- des 0/1/2 de Gregorio) et dropCapLines peut le fixer au rendu. Les N
-- premières lignes sont en retrait de la largeur de la lettrine, la suivante
-- reprend la pleine largeur.
package.path = "./?.lua;./?/init.lua;" .. package.path

Engine = require "gabc_engine"
require("gabc_env").set require "gabc_pure"

body = table.concat ["Al(f)le(g)lu(h)ia(i) " for _ = 1, 20]
source = (header) -> "name: Probe;\n" .. header .. "%%\n(c4) " .. body .. " (::)"

-- x1 de la première ligne de portée de chaque système (attribut x1 avant
-- class="staffLine" dans le SVG d'exsurge).
staff_lefts = (svg) ->
  starts = [i for i in svg\gmatch '()<g class="chantLine"']
  out = {}
  for k = 1, #starts
    chunk = svg\sub starts[k], (starts[k + 1] or #svg + 1) - 1
    out[#out + 1] = tonumber chunk\match 'x1="([%d%.%-]+)"[^>]-class="staffLine"'
  out

drop_caps = (svg) -> select 2, svg\gsub 'class="dropCap"', ""

check = (label, header, opts, linesBeside, expectDropCap = true) ->
  svg, err = Engine.render source(header), 400, opts
  assert svg, "#{label}: rendu impossible: #{err}"
  xs = staff_lefts svg
  assert #xs >= linesBeside + 1, "#{label}: #{#xs} systèmes, il en faut #{linesBeside + 1}"
  if expectDropCap
    assert drop_caps(svg) == 1, "#{label}: lettrine absente"
    assert xs[1] > 0, "#{label}: première ligne non en retrait"
    for i = 2, linesBeside
      assert math.abs(xs[i] - xs[1]) < 0.01,
        "#{label}: ligne #{i} à #{xs[i]} au lieu de #{xs[1]} (retrait)"
    assert xs[linesBeside + 1] == 0,
      "#{label}: ligne #{linesBeside + 1} encore en retrait (#{xs[linesBeside + 1]})"
  else
    assert drop_caps(svg) == 0, "#{label}: lettrine inattendue"

-- Défaut historique : une ligne.
check "défaut", "", {}, 1
-- 0 : pas de lettrine.
check "initial-style 0", "initial-style: 0;\n", {}, 0, false
-- 1 et 2 : comportement existant.
check "initial-style 1", "initial-style: 1;\n", {}, 1
check "initial-style 2", "initial-style: 2;\n", {}, 2
-- Extension : N lignes quelconque.
check "initial-style 3", "initial-style: 3;\n", {}, 3
check "initial-style 4", "initial-style: 4;\n", {}, 4
-- L'option de rendu prime sur l'en-tête, dans les deux sens.
check "option 2 sur en-tête 1", "initial-style: 1;\n", { dropCapLines: 2 }, 2
check "option 1 sur en-tête 3", "initial-style: 3;\n", { dropCapLines: 1 }, 1
check "option 0 sur en-tête 2", "initial-style: 2;\n", { dropCapLines: 0 }, 0, false

print "dropcap_lines_spec: ok"
