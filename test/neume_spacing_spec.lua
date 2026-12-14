local Drawing = require("exsurge.drawing")
local Gabc = require("exsurge.gabc")
local Chant = require("exsurge.chant")
local init = require("exsurge.init")
local SOURCE = [[name: NeumeSpacing;
%%
(c4) cá(ixff/hihhghvGFg)bi(e)tur. (::)
]]
local layout
layout = function()
  local ctxt = Drawing.ChantContext.new()
  ctxt:setFont("Fake", 16, { }, {
    Regular = init.fakeFont
  })
  ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
  local mappings = Gabc.createMappingsFromSource(ctxt, SOURCE)
  local score = Chant.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  return score, ctxt
end
local score, ctxt = layout()
local floorGap = math.max(ctxt.intraNeumeSpacing, ctxt.neumeLineWeight * 2)
assert(floorGap > 0)
local notesOf
notesOf = function(notation)
  local out = { }
  local _list_0 = notation.notes
  for _index_0 = 1, #_list_0 do
    local note = _list_0[_index_0]
    out[#out + 1] = note
  end
  return out
end
local stemsOf
stemsOf = function(notation)
  local out = { }
  local _list_0 = notation.visualizers
  for _index_0 = 1, #_list_0 do
    local viz = _list_0[_index_0]
    if viz.svgTag == "rect" and viz.bounds then
      out[#out + 1] = viz
    end
  end
  return out
end
local assertNoteChainSpacing
assertNoteChainSpacing = function(notation)
  local notes = notesOf(notation)
  assert(#notes >= 2, "notation sans chaîne de notes")
  for i = 1, #notes - 1 do
    local _continue_0 = false
    repeat
      local previous = notes[i]
      local following = notes[i + 1]
      if following.glyphVisualizer.align == "right" then
        _continue_0 = true
        break
      end
      local gap = following.bounds.x - (previous.bounds.x + previous.bounds.width)
      assert(gap >= floorGap - 1e-9, "écart " .. tostring(gap) .. " < plancher " .. tostring(floorGap) .. " (" .. tostring(notation.className) .. " note " .. tostring(i) .. ")")
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
end
local assertStemsOutsideNotes
assertStemsOutsideNotes = function(notation)
  local stems = stemsOf(notation)
  local notes = notesOf(notation)
  for _index_0 = 1, #stems do
    local stem = stems[_index_0]
    local sx0 = stem.bounds.x
    local sx1 = stem.bounds.x + stem.bounds.width
    local sy0 = stem.bounds.y
    local sy1 = stem.bounds.y + stem.bounds.height
    for _index_1 = 1, #notes do
      local note = notes[_index_1]
      local nx0 = note.bounds.x
      local nx1 = note.bounds.x + note.bounds.width
      local ny0 = note.bounds.y
      local ny1 = note.bounds.y + note.bounds.height
      local overlapX = math.min(sx1, nx1) - math.max(sx0, nx0)
      local overlapY = math.min(sy1, ny1) - math.max(sy0, ny0)
      assert(not (overlapX > 1e-9 and overlapY > 1e-9), "stem [" .. tostring(sx0) .. ", " .. tostring(sx1) .. "] chevauche la note [" .. tostring(nx0) .. ", " .. tostring(nx1) .. "] (" .. tostring(notation.className) .. ")")
    end
  end
end
local byClass = { }
local _list_0 = score.notations
for _index_0 = 1, #_list_0 do
  local notation = _list_0[_index_0]
  if notation.notes and notation.className then
    byClass[notation.className] = notation
  end
end
assert(byClass.Torculus, "torculus absent de la séquence")
assert(byClass.Clivis, "clivis absente de la séquence")
assert(#byClass.Torculus.notes == 3)
assert(#byClass.Clivis.notes == 2)
assertNoteChainSpacing(byClass.Torculus)
assertNoteChainSpacing(byClass.Clivis)
assertStemsOutsideNotes(byClass.Clivis)
local widthOf
widthOf = function(notation)
  local left = math.huge
  local right = -math.huge
  local _list_1 = notation.visualizers
  for _index_0 = 1, #_list_1 do
    local viz = _list_1[_index_0]
    if viz.bounds then
      left = math.min(left, viz.bounds.x)
      right = math.max(right, viz.bounds.x + viz.bounds.width)
    end
  end
  return right - left
end
assert(widthOf(byClass.Distropha) == ctxt.intraNeumeSpacing + 2 * ctxt.staffInterval, "la distropha ne doit pas recevoir de réserve supplémentaire")
return print("neume_spacing_spec: ok (plancher " .. tostring(floorGap) .. ")")
