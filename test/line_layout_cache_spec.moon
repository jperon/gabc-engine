-- Le cache de disposition des lignes (lineLayoutInputs) ne sert qu'à
-- réutiliser des lignes À L'INTÉRIEUR d'un même rendu : il ne doit pas
-- survivre au rendu. Témoin faible des ChantLine créées pendant quelques
-- rendus publics : après une collecte pleine, aucune ne doit rester retenue.
-- Avant correctif, le cache module-level les gardait toutes avec leur graphe
-- complet (notations comprises), d'où la croissance du tas sur un office.
--
-- Une table faible ne suffit pas pour le cache lui-même : ses valeurs
-- contiennent les notations, et une notation référence sa ligne
-- (chantline.moon, `notation.line = self`), donc valeur -> clé garderait
-- l'entrée. La portée par score est la correction retenue.

Exsurge = require "exsurge"
CL = require "exsurge.chantline"

witness = setmetatable {}, __mode: "k"
original_new = CL.ChantLine.new
CL.ChantLine.new = (...) ->
  line = original_new ...
  witness[line] = true
  line

sources = {
  "(c4) a(g) b(f) (::)"
  "(c4) Al(gh)le(g)lu(f)ia.(g) (::)"
  "(c3) Ky(g)ri(h)e(j) e(j)le(j)i(j)son.(k) (::)"
  "(c4) Do(g)mi(h)nus(j) vo(h)biscum.(g) (::)"
}
for source in *sources
  assert Exsurge.render_svg source, 120
CL.ChantLine.new = original_new

collectgarbage "collect"
collectgarbage "collect"
left = 0
left += 1 for _ in pairs witness
assert left == 0, "#{left} ChantLine encore retenues après le rendu"
print "line_layout_cache_spec: OK"
