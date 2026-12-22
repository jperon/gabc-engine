local E = require("exsurge.init")
local D = require("exsurge.drawing")
local layout
layout = function(content, width, textSize, opts)
  if width == nil then
    width = 400
  end
  if textSize == nil then
    textSize = 16
  end
  if opts == nil then
    opts = { }
  end
  local ctxt = D.ChantContext.new()
  ctxt:setFont("Fake", textSize, { }, {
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
local approx
approx = function(a, b)
  return math.abs(a - b) < 1e-6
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
local notationGaps
notationGaps = function(score)
  local out = { }
  local _list_0 = score.lines
  for _index_0 = 1, #_list_0 do
    local line = _list_0[_index_0]
    local prev = nil
    for idx = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
      local _continue_0 = false
      repeat
        local notation = score.notations[idx + 1]
        if not (notation and notation.isNeume) then
          _continue_0 = true
          break
        end
        if prev then
          out[#out + 1] = {
            gap = notation.bounds.x - prev.bounds:right(),
            prev = prev,
            curr = notation
          }
        end
        prev = notation
        _continue_0 = true
      until true
      if not _continue_0 then
        break
      end
    end
  end
  return out
end
local endsWithMora
endsWithMora = function(notation)
  local last = notation.notes and notation.notes[#notation.notes]
  return last and last.morae and #last.morae > 0
end
local ctxt = layout("a(iji/hih/ghFE.)")
local intra = ctxt.intraNeumeSpacing
local punctum = ctxt.glyphPunctumWidth * ctxt.glyphScaling
local ns = neumes(layout("a(h/g)"))
assert(#ns == 2, "h/g : deux neumes attendus")
local slashNominal = ns[2].bounds.x - ns[1].bounds:right()
assert(approx(slashNominal, intra), "h/g : coupure " .. tostring(slashNominal) .. " au lieu de " .. tostring(intra))
local _list_0 = {
  {
    "h//g",
    2 * intra
  },
  {
    "h g",
    punctum
  },
  {
    "h/!g",
    intra
  },
  {
    "h!//g",
    2 * intra
  },
  {
    "h/0g",
    intra / 2
  }
}
for _index_0 = 1, #_list_0 do
  local _des_0 = _list_0[_index_0]
  local syllable, expected
  syllable, expected = _des_0[1], _des_0[2]
  ns = neumes(layout("a(" .. tostring(syllable) .. ")"))
  assert(#ns == 2, tostring(syllable) .. " : deux neumes attendus")
  local gap = ns[2].bounds.x - ns[1].bounds:right()
  assert(approx(gap, expected), tostring(syllable) .. " : écart " .. tostring(gap) .. " au lieu de " .. tostring(expected))
end
local implicit = neumes(layout("a(hihgh)"))
assert(#implicit >= 2, "hihgh : deux neumes attendus")
assert(approx(implicit[2].bounds.x - implicit[1].bounds:right(), slashNominal), "frontière implicite " .. tostring(implicit[2].bounds.x - implicit[1].bounds:right()) .. " ≠ / (" .. tostring(slashNominal) .. ")")
local _list_1 = {
  400,
  220,
  200
}
for _index_0 = 1, #_list_1 do
  local width = _list_1[_index_0]
  local score
  ctxt, score = layout("lo(iji/hih/ghFE.)", width, 16, {
    condensingTolerance = 1
  })
  local gaps = notationGaps(score)
  assert(#gaps >= 2, "width " .. tostring(width) .. " : " .. tostring(#gaps) .. " écarts, au moins 2 attendus")
  for _index_1 = 1, #gaps do
    local _continue_0 = false
    repeat
      local _des_0 = gaps[_index_1]
      local gap, prev
      gap, prev = _des_0.gap, _des_0.prev
      if endsWithMora(prev) then
        _continue_0 = true
        break
      end
      assert(gap >= ctxt.intraNeumeSpacing - 1e-6, "width " .. tostring(width) .. " : coupure " .. tostring(gap) .. " sous l'espace ordinaire " .. tostring(ctxt.intraNeumeSpacing))
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
end
local _list_2 = {
  400,
  220,
  200
}
for _index_0 = 1, #_list_2 do
  local width = _list_2[_index_0]
  local score
  ctxt, score = layout("lo(iji//hih//ghFE.)", width, 16, {
    condensingTolerance = 1
  })
  local _list_3 = notationGaps(score)
  for _index_1 = 1, #_list_3 do
    local _continue_0 = false
    repeat
      local _des_0 = _list_3[_index_1]
      local gap, prev
      gap, prev = _des_0.gap, _des_0.prev
      if endsWithMora(prev) then
        _continue_0 = true
        break
      end
      assert(gap >= ctxt.intraNeumeSpacing - 1e-6, "width " .. tostring(width) .. " : « // » " .. tostring(gap) .. " sous l'espace ordinaire " .. tostring(ctxt.intraNeumeSpacing))
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
end
local score
ctxt, score = layout("lo(jv.iji//hihghFE.)", 200, 30, {
  keepLyricsWithinStaffRight = true,
  condensingTolerance = 0.5
})
local seen = 0
local _list_3 = notationGaps(score)
for _index_0 = 1, #_list_3 do
  local _continue_0 = false
  repeat
    local _des_0 = _list_3[_index_0]
    local gap, prev
    gap, prev = _des_0.gap, _des_0.prev
    if endsWithMora(prev) then
      _continue_0 = true
      break
    end
    seen = seen + 1
    assert(gap >= ctxt.intraNeumeSpacing - 1e-6, "livre : coupure " .. tostring(gap) .. " sous l'espace ordinaire " .. tostring(ctxt.intraNeumeSpacing))
    _continue_0 = true
  until true
  if not _continue_0 then
    break
  end
end
assert(seen > 0, "livre : aucune coupure mesurée")
ns = neumes(layout("a(h!g)"))
assert(approx(ns[2].bounds.x - ns[1].bounds:right(), 0), "h!g : joint " .. tostring(ns[2].bounds.x - ns[1].bounds:right()) .. " au lieu de 0")
return print("neume_cut_spacing_spec: ok")
