local E = require("exsurge.init")
local D = require("exsurge.drawing")
local SOURCE = "name: T;\n%%\n(c4) a(f) b(g) c(h) d(i) (:) e(j) f(k) g(l) h(m) (::)\n"
local UNISON = "name: U;\n%%\n(c4) a(f) b(g) c(g) d(a) e(b) (::)\n"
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
  local out = { }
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
local maxGap
maxGap = function(score, line)
  local best = 0
  local _list_0 = gaps(score, line)
  for _index_0 = 1, #_list_0 do
    local gap = _list_0[_index_0]
    best = math.max(best, gap)
  end
  return best
end
local naturalGap
naturalGap = function(source, a, b)
  local _, score = layout(source, 5000)
  local line = score.lines[1]
  local ls = lyrics(score, line)
  for i = 2, #ls do
    if ls[i - 1].originalText == a and ls[i].originalText == b then
      return ls[i]:getLeft() - ls[i - 1]:getRight()
    end
  end
  return error("paroles " .. tostring(a) .. "/" .. tostring(b) .. " introuvables")
end
local ctxt, off = layout(SOURCE, 280, {
  greedyStretchLimit = false
})
local _, on = layout(SOURCE, 280, {
  greedyStretchLimit = true
})
assert(breaks(on) == breaks(off), "coupures changées : " .. tostring(breaks(on)) .. " != " .. tostring(breaks(off)))
assert(#on.lines == #off.lines)
local lineOff, lineOn = off.lines[1], on.lines[1]
assert(lineOff.justify == true, "option off : ligne 1 doit rester justifiée")
assert(lineOn.justify == false, "option on : ligne trop étirée doit rester non justifiée")
assert(maxGap(on, lineOn) < maxGap(off, lineOff), "option on : écart maximal non réduit (" .. tostring(maxGap(on, lineOn)) .. " >= " .. tostring(maxGap(off, lineOff)) .. ")")
local nat = naturalGap(SOURCE, "a", "b")
assert(math.abs((gaps(on, lineOn)[1]) - nat) < 1e-6, "écart naturel modifié : " .. tostring(gaps(on, lineOn)[1]) .. " au lieu de " .. tostring(nat))
local cap = ctxt.staffInterval * ctxt.maxExtraSpaceInStaffIntervals
assert(maxGap(off, lineOff) - nat > cap + 1e-9, "cas de référence sous le plafond")
local ctxt2, offU = layout(UNISON, 130, {
  greedyStretchLimit = false
})
local onU
_, onU = layout(UNISON, 130, {
  greedyStretchLimit = true
})
assert(breaks(onU) == breaks(offU), "unisson : coupures changées " .. tostring(breaks(onU)) .. " != " .. tostring(breaks(offU)))
assert(#onU.lines == #offU.lines)
assert((breaks(onU):match("^Punctum@2")), "unisson : coupure avant b attendue, " .. tostring(breaks(onU)))
for index, line in ipairs(onU.lines) do
  if line.justify then
    local p = #(line.toJustify or { })
    if p > 0 then
      local extra = line:getWhitespaceOnRight(ctxt2)
      if extra > 0 then
        assert(extra / p <= ctxt2.staffInterval * ctxt2.maxExtraSpaceInStaffIntervals + 1e-9, "ligne " .. tostring(index) .. " étirée au-delà du plafond : " .. tostring(extra / p))
      end
    end
  end
end
local ctxt3, offN = layout(SOURCE, 160, {
  greedyStretchLimit = false
})
local onN
_, onN = layout(SOURCE, 160, {
  greedyStretchLimit = true
})
assert(#onN.lines == #offN.lines, "systèmes : " .. tostring(#onN.lines) .. " != " .. tostring(#offN.lines))
assert(breaks(onN) == breaks(offN), "coupures ordinaires modifiées : " .. tostring(breaks(onN)) .. " != " .. tostring(breaks(offN)))
return print("greedy_stretch_spec : OK")
