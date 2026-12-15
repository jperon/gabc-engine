local E = require("exsurge.init")
local D = require("exsurge.drawing")
local SOURCE = "name: T;\n%%\n(c4) Ky(f)ri(g)e(h) (:) le(j)i(j)son(k) (:) Chri(l)ste(m) (:) e(n)le(o)i(p)son.(q) (::)\n"
local WORDS = "name: T;\n%%\n(c4) a(f) b(g) c(h) d(i) (:) e(j) f(k) g(l) h(m) (::)\n"
local layout
layout = function(source, width, opts)
  if opts == nil then
    opts = { }
  end
  local ctxt = D.ChantContext.new()
  ctxt:setFont("Fake", 16, { }, {
    Regular = E.fakeFont
  })
  ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
  for key, value in pairs(opts) do
    ctxt[key] = value
  end
  local score = E.ChantScore.new(ctxt, E.createMappingsFromSource(ctxt, source), false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return ctxt, score
end
local breaks
breaks = function(score)
  local out = { }
  local _list_0 = score.lines
  for _index_0 = 1, #_list_0 do
    local line = _list_0[_index_0]
    local index = line.notationsStartIndex + line.numNotationsOnLine
    local notation = score.notations[index]
    out[#out + 1] = (notation and notation.className or "-") .. "@" .. index
  end
  return table.concat(out, ",")
end
local ctxt, wide = layout(SOURCE, 100000, {
  greedyStretchLimit = false,
  justifyBetweenSyllables = true
})
local on
ctxt, on = layout(SOURCE, 600, {
  greedyStretchLimit = false,
  justifyBetweenSyllables = true
})
local line = on.lines[1]
local points = #(line.toJustify or { })
assert(line.justify, "ligne 1 doit être justifiée")
assert(points == 8, "points de justification attendus : 8, obtenus " .. tostring(points))
assert(line:getWhitespaceOnRight(ctxt) <= 0.5, "la ligne doit être remplie, blanc résiduel " .. tostring(line:getWhitespaceOnRight(ctxt)) .. " pt")
local stop = line.notationsStartIndex + line.numNotationsOnLine
local shifts = { }
for i = line.notationsStartIndex, stop - 1 do
  shifts[#shifts + 1] = on.notations[i + 1].bounds.x - wide.notations[i + 1].bounds.x
end
local total = shifts[#shifts]
local share = total / (#shifts - 1)
assert(total > points * ctxt.staffInterval * ctxt.maxExtraSpaceInStaffIntervals + 1e-9, "l'étirement total " .. tostring(total) .. " ne dépasse pas l'ancien plafond par point")
for k = 2, #shifts do
  local delta = shifts[k] - shifts[k - 1]
  assert(delta > 1e-6, "écart " .. tostring(k) .. " non étiré : " .. tostring(delta) .. " pt")
  assert(delta <= total / 2 + 1e-9, "écart " .. tostring(k) .. " concentré : " .. tostring(delta) .. " pt sur " .. tostring(total) .. " pt")
  assert(math.abs(delta - share) < 1e-5, "écart " .. tostring(k) .. " non égalisé : " .. tostring(delta) .. " pt au lieu de " .. tostring(share))
end
local barIndex = nil
for k = 1, #shifts do
  local n = on.notations[line.notationsStartIndex + k]
  if barIndex == nil and n and n.className == "FullBar" and k > 1 and k < #shifts - 1 then
    barIndex = k
  end
end
assert(barIndex ~= nil and barIndex > 1 and barIndex < #shifts - 1, "barre interne introuvable sur la ligne")
assert(math.abs((shifts[barIndex - 1] - shifts[barIndex - 2]) - share) < 1e-5, "espace avant la barre non étiré")
assert(math.abs((shifts[barIndex + 1] - shifts[barIndex]) - share) < 1e-5, "espace après la barre non étiré")
local offCtxt, off = layout(SOURCE, 240, {
  greedyStretchLimit = false,
  justifyBetweenSyllables = true
})
local lineRef = off.lines[1]
local riPoint = off.notations[2]
local ePoint = off.notations[3]
local barPoint = off.notations[4]
local stricter = D.ChantContext.new()
stricter:setFont("Fake", 16, { }, {
  Regular = E.fakeFont
})
stricter:setGlyphScaling(12 / stricter.glyphPunctumWidth)
stricter.hyphenThreshold = 3
local increments = lineRef:distributeJustifySpace(stricter, {
  riPoint,
  ePoint,
  barPoint
}, 14.4)
local minimum = lineRef:justifyMinimum(stricter, riPoint)
assert(increments[1] + 1e-9 >= minimum, "minimum intra-mot non respecté : " .. tostring(increments[1]) .. " < " .. tostring(minimum))
local sum = increments[1] + increments[2] + increments[3]
assert(math.abs(sum - 14.4) < 1e-9, "espace non intégralement réparti : " .. tostring(sum) .. " pt")
assert(increments[1] <= 14.4 / 2 + 1e-9, "minimum concentré sur un écart : " .. tostring(increments[1]) .. " sur 14,4 pt")
local greedyCtxt, greedyOff = layout(WORDS, 280, {
  greedyStretchLimit = false,
  justifyBetweenSyllables = true
})
local _, greedyOn = layout(WORDS, 280, {
  greedyStretchLimit = true,
  justifyBetweenSyllables = true
})
assert(breaks(greedyOff) == breaks(greedyOn), "greedyStretchLimit change les coupures")
assert(#greedyOff.lines == #greedyOn.lines)
assert(greedyOff.lines[1].justify == true, "greedyStretchLimit off : ligne 1 doit être justifiée")
assert(greedyOn.lines[1].justify == false, "greedyStretchLimit on : ligne trop étirée doit rester non justifiée")
return print("justify_distribution_spec : OK")
