-- Plafond d'étirement en glouton (greedyStretchLimit) : voir
-- docs/agents/linebreaking.md. Une coupure qui laisse extraSpace / points
-- au-delà de staffInterval × maxextraspace n'est pas étirée : la ligne reste
-- moins remplie (écarts naturels, blanc au bord droit). Les candidats
-- interdits près du bord (unisson) font retenir la coupure antérieure, sans
-- changer le nombre de systèmes des cas ordinaires.

E = require "exsurge.init"
D = require "exsurge.drawing"

SOURCE = "name: T;\n%%\n(c4) a(f) b(g) c(h) d(i) (:) e(j) f(k) g(l) h(m) (::)\n"
-- Unisson b(g) c(g) : saut interdit près du bord, la coupure remonte avant b.
UNISON = "name: U;\n%%\n(c4) a(f) b(g) c(g) d(a) e(b) (::)\n"

layout = (source, width, opts = {}) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", 16, {}, { Regular: E.fakeFont }
  ctxt\setGlyphScaling 12 / ctxt.glyphPunctumWidth
  for key, value in pairs opts
    ctxt[key] = value
  score = E.ChantScore.new ctxt, E.createMappingsFromSource(ctxt, source), false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  ctxt, score

lyrics = (score, line) ->
  out = {}
  for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
    notation = score.notations[i + 1]
    continue unless notation and notation.lyrics and notation.lyrics[1] and notation.lyrics[1].originalText
    out[#out + 1] = notation.lyrics[1]
  out

gaps = (score, line) ->
  ls = lyrics score, line
  out = {}
  for i = 2, #ls
    out[#out + 1] = ls[i]\getLeft! - ls[i - 1]\getRight!
  out

breaks = (score) ->
  out = {}
  for line in *score.lines
    index = line.notationsStartIndex + line.numNotationsOnLine
    notation = score.notations[index]
    out[#out + 1] = (notation and notation.className or "-") .. "@" .. index
  table.concat out, ","

maxGap = (score, line) ->
  best = 0
  for gap in *gaps score, line
    best = math.max best, gap
  best

-- Écart naturel entre deux paroles consécutives d'une seule ligne non
-- justifiée (largeur très grande).
naturalGap = (source, a, b) ->
  _, score = layout source, 5000
  line = score.lines[1]
  ls = lyrics score, line
  for i = 2, #ls
    if ls[i - 1].originalText == a and ls[i].originalText == b
      return ls[i]\getLeft! - ls[i - 1]\getRight!
  error "paroles #{a}/#{b} introuvables"

-- 1. Candidat proche du bord trop étiré, repli sur une coupure antérieure :
-- l'option activée laisse la ligne moins remplie (non justifiée) au lieu de
-- l'étirer ; l'option désactivée garde la justification historique.
ctxt, off = layout SOURCE, 280, { greedyStretchLimit: false }
_, on = layout SOURCE, 280, { greedyStretchLimit: true }
assert breaks(on) == breaks(off), "coupures changées : #{breaks on} != #{breaks off}"
assert #on.lines == #off.lines
lineOff, lineOn = off.lines[1], on.lines[1]
assert lineOff.justify == true, "option off : ligne 1 doit rester justifiée"
assert lineOn.justify == false, "option on : ligne trop étirée doit rester non justifiée"
assert maxGap(on, lineOn) < maxGap(off, lineOff),
  "option on : écart maximal non réduit (#{maxGap on, lineOn} >= #{maxGap off, lineOff})"
nat = naturalGap SOURCE, "a", "b"
-- L'écart naturel n'est pas élargi par la justification désactivée.
assert math.abs((gaps(on, lineOn)[1]) - nat) < 1e-6,
  "écart naturel modifié : #{gaps(on, lineOn)[1]} au lieu de #{nat}"
cap = ctxt.staffInterval * ctxt.maxExtraSpaceInStaffIntervals
-- En option off, la répartition uniforme dépasse le plafond (sinon le cas ne
-- testerait rien) : écart supplémentaire par point > cap.
assert maxGap(off, lineOff) - nat > cap + 1e-9,
  "cas de référence sous le plafond"

-- 2. Candidat interdit près du bord (unisson) : la coupure antérieure est
-- retenue, et la ligne concernée n'est pas étirée au-delà du plafond.
ctxt2, offU = layout UNISON, 130, { greedyStretchLimit: false }
_, onU = layout UNISON, 130, { greedyStretchLimit: true }
assert breaks(onU) == breaks(offU), "unisson : coupures changées #{breaks onU} != #{breaks offU}"
assert #onU.lines == #offU.lines
assert (breaks(onU)\match "^Punctum@2"), "unisson : coupure avant b attendue, #{breaks onU}"
for index, line in ipairs onU.lines
  if line.justify
    p = #(line.toJustify or {})
    if p > 0
      extra = line\getWhitespaceOnRight ctxt2
      if extra > 0
        assert extra / p <= ctxt2.staffInterval * ctxt2.maxExtraSpaceInStaffIntervals + 1e-9,
          "ligne #{index} étirée au-delà du plafond : #{extra / p}"

-- 3. Cas ordinaire : aucune coupure ni système déplacé.
ctxt3, offN = layout SOURCE, 160, { greedyStretchLimit: false }
_, onN = layout SOURCE, 160, { greedyStretchLimit: true }
assert #onN.lines == #offN.lines, "systèmes : #{#onN.lines} != #{#offN.lines}"
assert breaks(onN) == breaks(offN), "coupures ordinaires modifiées : #{breaks onN} != #{breaks offN}"

print "greedy_stretch_spec : OK"
