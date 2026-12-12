-- Préférence de coupure aux barres (barBreakPreference) : 0 garde la
-- pénalité fixe d'exsurge amont, 1 (défaut) la grade par importance de barre,
-- au-delà elle se renforce. Voir docs/agents/linebreaking.md.

init = require "exsurge.init"
D = require "exsurge.drawing"
LB = require "exsurge.linebreaking"

divider = (name) -> { spaceName: name }
penalty = (preference, name) ->
  LB.barBreakPenalty { barBreakPreference: preference }, divider name

-- Défaut du contexte : préférence graduée.
assert D.ChantContext.new!.barBreakPreference == 1

-- 0 : exactement le comportement d'exsurge amont, quel que soit le type.
for name in pairs LB.barBreakWeights
  assert penalty(0, name) == LB.penalties.afterBar, name

-- 1 : les grandes barres attirent davantage la coupure.
assert penalty(1, "bar@virgula") == LB.penalties.afterBar
assert penalty(1, "bar@minimis") == penalty(1, "bar@virgula")
assert penalty(1, "bar@minima") < penalty(1, "bar@minimis")
assert penalty(1, "bar@minor") < penalty(1, "bar@minima")
assert penalty(1, "bar@maior") < penalty(1, "bar@minor")
assert penalty(1, "bar@finalis") < penalty(1, "bar@maior")

-- Valeurs plus grandes : préférence plus forte ; une barre inconnue a le
-- poids minimal ; une préférence négative est traitée comme 0.
assert penalty(2, "bar@finalis") < penalty(1, "bar@finalis")
assert penalty(1, nil) == LB.penalties.afterBar
assert penalty(-3, "bar@finalis") == LB.penalties.afterBar

-- L'option passe par les options de rendu : à 0, le découpage optimal
-- redevient celui d'avant sur un corpus où la préférence change les lignes.
read = (path) ->
  f = assert io.open path, "rb"
  data = f\read "*a"
  f\close!
  data
source = read "test/corpus/dividers.gabc"
render = (opts) -> select 1, init.render_svg source, 400, opts
assert render({ lineBreaking: "optimal" }) !=
  render({ lineBreaking: "optimal", barBreakPreference: 0 })

-- Découpeur glouton (le défaut) : à 0, rien ne change ; à 1, la ligne coupe
-- après une maior au lieu d'entamer le mot suivant.
greedySource = [[name: T;
%%
(c4) a(f) b(g) c(h) d(i) (:) e(j) f(k) g(l) (;) h(m) i(n) (::)
]]
greedy = (preference) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", 16, {}, { Regular: init.fakeFont }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  ctxt.barBreakPreference = preference
  mappings = init.createMappingsFromSource ctxt, greedySource
  score = init.Chant.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, 210
  score
endings = (score) ->
  out = {}
  for line in *score.lines
    index = line.notationsStartIndex + line.numNotationsOnLine
    notation = score.notations[index]
    out[#out + 1] = (notation and notation.className or "-") .. "@" .. index
  table.concat out, ","
assert endings(greedy 0) == "Punctum@6,DoubleBar@12"
assert endings(greedy 1) == "FullBar@5,DoubleBar@12"

print "bar_break_spec : OK"
