local E = require("exsurge.init")
local D = require("exsurge.drawing")
local SOURCE = "name: T;\n%%\n(c4) Ky(f)ri(g)e(h) (:) le(j)i(j)son(k) (:) Chri(l)ste(m) (:) e(n)le(o)i(p)son.(q) (::)\n"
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
  local mappings = E.createMappingsFromSource(ctxt, source)
  local score = E.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return ctxt, score
end
local lyrics
lyrics = function(score, line)
  local out = { }
  for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
    local _continue_0 = false
    repeat
      local notation = score.notations[i + 1]
      if not (notation and notation.lyrics and notation.lyrics[1] and notation.lyrics[1].originalText) then
        _continue_0 = true
        break
      end
      out[#out + 1] = notation.lyrics[1]
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
  return out
end
local gaps
gaps = function(score, line)
  local ls = lyrics(score, line)
  local out = {
    0
  }
  for i = 2, #ls do
    out[#out + 1] = ls[i]:getLeft() - ls[i - 1]:getRight()
  end
  return out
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
local ctxt, off = layout(SOURCE, 240)
local cap = ctxt.staffInterval * ctxt.maxExtraSpaceInStaffIntervals
assert(math.abs(cap - 6) < 1e-9, "plafond attendu 6 pt (12 × 0,5), obtenu " .. tostring(cap))
assert(#off.lines == 3)
assert(breaks(off) == "FullBar@4,FullBar@8,DoubleBar@14", "coupures de référence : " .. tostring(breaks(off)))
local expected = {
  {
    0,
    14.4,
    21.6
  },
  {
    0,
    21.6,
    14.4
  }
}
local _list_0 = {
  1,
  2
}
for _index_0 = 1, #_list_0 do
  local lineIndex = _list_0[_index_0]
  local line = off.lines[lineIndex]
  assert((line.numWithinWordPoints or 0) == 0, "point intra-mot avec l'option désactivée")
  assert(math.abs(line:getWhitespaceOnRight(ctxt) - 19.573137) < 1e-6, "blanc résiduel déplacé (ligne " .. tostring(lineIndex) .. ")")
  local actual = gaps(off, line)
  assert(#actual == #expected[lineIndex])
  for i = 2, #actual do
    assert(math.abs(actual[i] - expected[lineIndex][i]) < 1e-6, "écart " .. tostring(i) .. " de la ligne " .. tostring(lineIndex) .. " : " .. tostring(actual[i]) .. " au lieu de " .. tostring(expected[lineIndex][i]))
  end
end
local _, on = layout(SOURCE, 240, {
  justifyWithinWords = true
})
assert(#on.lines == #off.lines, "systèmes : " .. tostring(#off.lines) .. " sans option, " .. tostring(#on.lines) .. " avec")
assert(breaks(on) == breaks(off), "coupures modifiées : " .. tostring(breaks(on)) .. " au lieu de " .. tostring(breaks(off)))
local _list_1 = {
  1,
  2
}
for _index_0 = 1, #_list_1 do
  local lineIndex = _list_1[_index_0]
  local offLine, onLine = off.lines[lineIndex], on.lines[lineIndex]
  assert(onLine.numWithinWordPoints == 2, "points intra-mot : " .. tostring(onLine.numWithinWordPoints) .. " (ligne " .. tostring(lineIndex) .. ")")
  local offGaps, onGaps = gaps(off, offLine), gaps(on, onLine)
  assert(#offGaps == #onGaps)
  for i = 2, #offGaps do
    local delta = onGaps[i] - offGaps[i]
    assert(delta > 0.01, "écart non étiré (ligne " .. tostring(lineIndex) .. ", écart " .. tostring(i) .. ")")
    assert(delta <= cap + 1e-9, "écart étiré de " .. tostring(delta) .. " pt > plafond " .. tostring(cap))
    assert(math.abs(delta - cap) < 1e-9, "écart " .. tostring(i) .. " de la ligne " .. tostring(lineIndex) .. " étiré de " .. tostring(delta) .. " pt au lieu du plafond")
  end
  local ls = lyrics(on, onLine)
  for i = 1, #ls - 1 do
    assert(ls[i].needsConnector, "tiret absent au point intra-mot (" .. tostring(ls[i].originalText) .. ")")
  end
  assert(onLine:getWhitespaceOnRight(ctxt) < offLine:getWhitespaceOnRight(ctxt), "le blanc résiduel n'a pas diminué (ligne " .. tostring(lineIndex) .. ")")
end
local line = off.lines[1]
local point = { }
local increments = line:distributeJustifySpace(ctxt, {
  point
}, 137.6)
assert(math.abs(increments[1] - cap) < 1e-9, "un seul point : " .. tostring(increments[1]) .. " pt")
increments = line:distributeJustifySpace(ctxt, {
  point,
  point
}, 137.6)
for i = 1, 2 do
  assert(math.abs(increments[i] - cap) < 1e-9, "point " .. tostring(i) .. " : " .. tostring(increments[i]) .. " pt")
end
increments = line:distributeJustifySpace(ctxt, {
  point,
  point
}, 9)
for i = 1, 2 do
  assert(math.abs(increments[i] - 4.5) < 1e-9, "sous le plafond, point " .. tostring(i) .. " : " .. tostring(increments[i]) .. " pt")
end
assert(next(line:distributeJustifySpace(ctxt, { }, 9)) == nil, "aucun point : aucun incrément")
local svg
svg = function(opts)
  return select(1, E.render_svg(SOURCE, 240, opts))
end
assert(svg() == svg({
  justifyWithinWords = false
}))
assert(svg() ~= svg({
  justifyWithinWords = true
}))
local sources = {
  SOURCE,
  "name: T;\n%%\n(c4) al(f)le(g)lu(h)ia(i) (:) Ky(j)ri(k)e(l) (::)\n",
  "name: T;\n%%\n(c4) In(f) me(g)di(h)o(i) Ec(k)cle(j)si(h)ae(g) (,) A(f)lle(g)lu(h)ia,(i) al(j)le(k)lu(l)ia.(m) (::)\n"
}
for _index_0 = 1, #sources do
  local source = sources[_index_0]
  local _list_2 = {
    120,
    160,
    200,
    240,
    300
  }
  for _index_1 = 1, #_list_2 do
    local width = _list_2[_index_1]
    local _list_3 = {
      "greedy",
      "optimal"
    }
    for _index_2 = 1, #_list_3 do
      local lineBreaking = _list_3[_index_2]
      local without
      _, without = layout(source, width, {
        lineBreaking = lineBreaking
      })
      local enabled
      _, enabled = layout(source, width, {
        lineBreaking = lineBreaking,
        justifyWithinWords = true
      })
      assert(#enabled.lines == #without.lines, "systèmes modifiés (largeur " .. tostring(width) .. ", " .. tostring(lineBreaking) .. ") : " .. tostring(#without.lines) .. " → " .. tostring(#enabled.lines))
      assert(breaks(enabled) == breaks(without), "coupures modifiées (largeur " .. tostring(width) .. ", " .. tostring(lineBreaking) .. ")")
    end
  end
end
return print("justify_within_words_spec : OK")
