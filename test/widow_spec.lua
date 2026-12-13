local ex = require("exsurge")
local Drawing = require("exsurge.drawing")
local Gabc = require("exsurge.gabc")
local Chant = require("exsurge.chant")
local ctxt = Drawing.ChantContext.new()
assert(ctxt.avoidFinalWidow == true)
assert(ctxt.widowNeumes == 1)
assert(ctxt.widowWidth == 0.15)
assert(ctxt.widowMaxCompression == 0.5)
local SOURCE = [[name: Veuve;
%%
(c4) Al(f)le(g)lú(h)ia(i) (::)
]]
local layout
layout = function(width, opts)
  if opts == nil then
    opts = { }
  end
  ctxt = Drawing.ChantContext.new()
  ctxt:setFont("Fake", 16, { }, {
    Regular = ex.fakeFont
  })
  ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
  for key, value in pairs(opts) do
    ctxt[key] = value
  end
  local mappings = Gabc.createMappingsFromSource(ctxt, SOURCE)
  local score = Chant.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return score
end
local neumes
neumes = function(score)
  local counts = { }
  local _list_0 = score.lines
  for _index_0 = 1, #_list_0 do
    local line = _list_0[_index_0]
    local count = 0
    for k = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
      local notation = score.notations[k + 1]
      if notation.isNeume and notation.notes and #notation.notes > 0 then
        count = count + 1
      end
    end
    counts[#counts + 1] = count
  end
  return counts
end
local summary
summary = function(score)
  return table.concat(neumes(score), ",")
end
local checkWithinLine
checkWithinLine = function(score, label)
  for li, line in ipairs(score.lines) do
    for k = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
      local notation = score.notations[k + 1]
      assert(notation.bounds:right() <= line.staffRight + 0.0001, tostring(label) .. " : système " .. tostring(li) .. ", notation " .. tostring(k) .. " déborde")
      local prev = score.notations[k]
      if k > line.notationsStartIndex and prev and prev.isNeume and notation.isNeume then
        assert(notation.bounds.x >= prev.bounds:right() - 0.0001, tostring(label) .. " : système " .. tostring(li) .. ", notations " .. tostring(k - 1) .. "/" .. tostring(k) .. " se chevauchent")
      end
      if k > line.notationsStartIndex and prev then
        for j = 1, math.min(#prev.lyrics, #notation.lyrics) do
          local p, c = prev.lyrics[j], notation.lyrics[j]
          if p and c and p.originalText and c.originalText then
            assert(c:getLeft() >= p:getRight() - 0.0001, tostring(label) .. " : système " .. tostring(li) .. ", paroles " .. tostring(k - 1) .. "/" .. tostring(k) .. " se chevauchent")
          end
        end
      end
    end
  end
end
local _list_0 = {
  "greedy",
  "optimal"
}
for _index_0 = 1, #_list_0 do
  local breaker = _list_0[_index_0]
  local opts = {
    lineBreaking = breaker
  }
  local label = breaker
  local off = layout(130, {
    lineBreaking = breaker,
    avoidFinalWidow = false
  })
  assert(summary(off) == "3,1", tostring(label) .. " : avant, 3,1 attendu, vu " .. tostring(summary(off)))
  local on = layout(130, opts)
  assert(summary(on) == "2,2", tostring(label) .. " : rééquilibrage, 2,2 attendu, vu " .. tostring(summary(on)))
  checkWithinLine(on, label)
  off = layout(140, {
    lineBreaking = breaker,
    avoidFinalWidow = false
  })
  assert(summary(off) == "3,1", tostring(label) .. " : avant 140, 3,1 attendu, vu " .. tostring(summary(off)))
  on = layout(140, opts)
  assert(summary(on) == "4", tostring(label) .. " : compression, 4 attendu, vu " .. tostring(summary(on)))
  checkWithinLine(on, label)
  assert(summary(layout(140, {
    lineBreaking = breaker,
    widowMaxCompression = 0.3
  })) == "2,2")
  assert(summary(layout(140, opts)) == "4")
  assert(summary(layout(130, {
    lineBreaking = breaker,
    widowNeumes = 0,
    widowWidth = 0.05
  })) == "3,1")
  assert(summary(layout(130, {
    lineBreaking = breaker,
    widowNeumes = 0,
    widowWidth = 0.5
  })) == "2,2")
  assert(summary(layout(130, {
    lineBreaking = breaker,
    avoidFinalWidow = false
  })) == "3,1")
end
return print("widow_spec: ok")
