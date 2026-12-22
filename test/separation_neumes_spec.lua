local E = require("exsurge.init")
local D = require("exsurge.drawing")
local layout
layout = function(content, width, opts)
  if width == nil then
    width = 400
  end
  if opts == nil then
    opts = { }
  end
  local ctxt = D.ChantContext.new()
  ctxt:setFont("Fake", 16, { }, {
    Regular = E.fakeFont
  })
  ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
  ctxt.unbreakableSyllableNotes = 0
  ctxt.unbreakableInitialNotes = 0
  ctxt.unbreakableFinalNotes = 0
  for key, value in pairs(opts) do
    ctxt[key] = value
  end
  local source = "name: T;\n%%\n(c4) " .. tostring(content) .. " (::)\n"
  local mappings = E.createMappingsFromSource(ctxt, source)
  local score = E.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return ctxt, score
end
local neumes
neumes = function(score)
  local out = { }
  local _list_0 = score.notations
  for _index_0 = 1, #_list_0 do
    local notation = _list_0[_index_0]
    if notation.isNeume then
      out[#out + 1] = notation
    end
  end
  return out
end
local spaceOf
spaceOf = function(notation, ctxt)
  local value = notation.trailingSpace
  if type(value) == "function" or (type(value) == "table" and value.__call) then
    value = value(ctxt)
  end
  return value
end
local punctum
punctum = function(ctxt)
  return ctxt.glyphPunctumWidth * ctxt.glyphScaling
end
local measure
measure = function(syllable)
  local ctxt, score = layout("a(" .. tostring(syllable) .. ")")
  local ns = neumes(score)
  assert(#ns == 2, tostring(syllable) .. " : deux neumes attendus, " .. tostring(#ns))
  local ts = spaceOf(ns[1], ctxt)
  local gap = ns[2].bounds.x - ns[1].bounds.x
  return {
    ctxt = ctxt,
    ns = ns,
    ts = ts,
    gap = gap,
    width = ns[1].bounds.width
  }
end
local _list_0 = {
  "f/g",
  "f!/g",
  "fe/g",
  "fe!/g"
}
for _index_0 = 1, #_list_0 do
  local syllable = _list_0[_index_0]
  local ctxt, ts, gap, width
  do
    local _obj_0 = measure(syllable)
    ctxt, ts, gap, width = _obj_0.ctxt, _obj_0.ts, _obj_0.gap, _obj_0.width
  end
  local expected = ctxt.intraNeumeSpacing
  assert(math.abs(ts - expected) < 1e-9, tostring(syllable) .. " : espace " .. tostring(ts) .. " au lieu de " .. tostring(expected))
  assert(math.abs(gap - (width + expected)) < 1e-6, tostring(syllable) .. " : écart " .. tostring(gap) .. " au lieu de " .. tostring(width + expected))
end
local _list_1 = {
  "f g",
  "fe g",
  "f! g",
  "fe! g"
}
for _index_0 = 1, #_list_1 do
  local syllable = _list_1[_index_0]
  local ctxt, ts, gap, width
  do
    local _obj_0 = measure(syllable)
    ctxt, ts, gap, width = _obj_0.ctxt, _obj_0.ts, _obj_0.gap, _obj_0.width
  end
  local expected = punctum(ctxt)
  assert(math.abs(ts - expected) < 1e-9, tostring(syllable) .. " : blanc " .. tostring(ts) .. " au lieu d'une note " .. tostring(expected))
  assert(math.abs(gap - (width + expected)) < 1e-6, tostring(syllable) .. " : écart " .. tostring(gap) .. " au lieu de " .. tostring(width + expected))
end
local slash = measure("fe/g")
local m = measure("fe!/g")
assert(math.abs(m.ts - slash.ts) < 1e-9, "fe!/g : largeur " .. tostring(m.ts) .. " ≠ / (" .. tostring(slash.ts) .. ")")
assert(math.abs(m.gap - slash.gap) < 1e-9, "fe!/g : écart " .. tostring(m.gap) .. " ≠ / (" .. tostring(slash.gap) .. ")")
local blank = measure("fe g")
assert(blank.ts > slash.ts + 1e-9, "le blanc (" .. tostring(blank.ts) .. ") n'est pas plus large que / (" .. tostring(slash.ts) .. ")")
local _list_2 = {
  "f//g",
  "f!//g",
  "fe//g",
  "fe!//g"
}
for _index_0 = 1, #_list_2 do
  local syllable = _list_2[_index_0]
  local ctxt, ts
  do
    local _obj_0 = measure(syllable)
    ctxt, ts = _obj_0.ctxt, _obj_0.ts
  end
  local expected = 2 * ctxt.intraNeumeSpacing
  assert(math.abs(ts - expected) < 1e-9, tostring(syllable) .. " : espace " .. tostring(ts) .. " au lieu de " .. tostring(expected))
end
assert(math.abs(measure("fe/!g").ts - slash.ts) < 1e-9)
local span
span = function(syllable)
  local _, score = layout("a(" .. tostring(syllable) .. ")")
  local ns = neumes(score)
  return ns[#ns].bounds:right() - ns[1].bounds.x
end
local reserve = 2 * slash.ctxt.intraNeumeSpacing
assert(math.abs(span("h h") - span("hhh")) <= reserve + 1e-6, "h h (" .. tostring(span("h h")) .. ") et hhh (" .. tostring(span("hhh")) .. ") diffèrent de plus que la réserve d'unisson " .. tostring(reserve))
local summary
summary = function(content, breaker)
  local _, score = layout(content, 90, {
    lineBreaking = breaker,
    avoidFinalWidow = false
  })
  local lines = { }
  local _list_3 = score.lines
  for _index_0 = 1, #_list_3 do
    local line = _list_3[_index_0]
    local ids = { }
    for k = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
      local notation = score.notations[k + 1]
      if notation.isNeume then
        ids[#ids + 1] = tostring(k)
      end
    end
    lines[#lines + 1] = table.concat(ids, "+")
  end
  return table.concat(lines, "|")
end
local source = "a(f) b(f/g) c(h) d(i)"
local _list_3 = {
  "greedy",
  "optimal"
}
for _index_0 = 1, #_list_3 do
  local breaker = _list_3[_index_0]
  assert(summary("a(f) b(f/g) c(h) d(i)", breaker) == "0+1|2|3|4", tostring(breaker) .. " : / doit couper entre les notes de b")
  local blankExpected
  if breaker == "greedy" then
    blankExpected = "0+1|2|3|4"
  else
    blankExpected = "0|1|2|3|4"
  end
  assert(summary("a(f) b(f g) c(h) d(i)", breaker) == blankExpected, tostring(breaker) .. " : le blanc doit rester un point de coupure (" .. tostring(blankExpected) .. ")")
  assert(summary("a(f) b(f!/g) c(h) d(i)", breaker) == "0|1+2|3|4", tostring(breaker) .. " : !/ ne doit pas couper entre les notes de b")
  assert(summary("a(f) b(f! g) c(h) d(i)", breaker) == "0|1+2|3|4", tostring(breaker) .. " : ! blanc ne doit pas couper entre les notes de b")
  assert(summary("a(f) b(f//g) c(h) d(i)", breaker) ~= "0|1+2|3|4", tostring(breaker) .. " : // doit rester coupable entre les notes de b")
  assert(summary("a(f) b(f!//g) c(h) d(i)", breaker) == "0|1+2|3|4", tostring(breaker) .. " : !// ne doit pas couper entre les notes de b")
end
local ctxt, score = layout("a(fe g) b(fe g) c(fe g) d(fe g) e(fe g)", 150, {
  condensingTolerance = 1
})
local intra = ctxt.intraNeumeSpacing
local seen = 0
local _list_4 = score.lines
for _index_0 = 1, #_list_4 do
  local line = _list_4[_index_0]
  for k = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 2 do
    local _continue_0 = false
    repeat
      local prev = score.notations[k + 1]
      local nxt = score.notations[k + 2]
      if not (prev.isNeume and nxt.isNeume and prev.trailingSpace and type(prev.trailingSpace) == "table" and prev.trailingSpace.code == " ") then
        _continue_0 = true
        break
      end
      local gap = nxt.bounds.x - prev.bounds:right()
      seen = seen + 1
      assert(gap >= intra + (prev.trailingSpace(ctxt) - intra) / 2 - 1e-6, "blanc compressé " .. tostring(gap) .. " sous la moitié de son excédent sur / (" .. tostring(intra) .. ")")
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
end
assert(seen > 0, "compression : aucun blanc mesuré")
return print("separation_neumes_spec: ok")
