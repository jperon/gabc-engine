local js = require("exsurge.js")
local ex = require("exsurge")
local Drawing = require("exsurge.drawing")
local Gabc = require("exsurge.gabc")
local Chant = require("exsurge.chant")
local tallFont = {
  unitsPerEm = 1000,
  layout = function(text)
    local ascent
    if text:find("Q", 1, true) then
      ascent = 1000
    else
      ascent = 700
    end
    return {
      advanceWidth = 500 * js.length16(text),
      bbox = {
        minX = 0,
        maxY = ascent,
        height = 900
      }
    }
  end
}
local layout
layout = function(source)
  local ctxt = Drawing.ChantContext.new()
  ctxt:setFont("Fake", 16, { }, {
    Regular = tallFont
  })
  local mappings = Gabc.createMappingsFromSource(ctxt, source)
  local score = Chant.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, 1200)
  assert(#score.lines == 1, "lyric_descent_spec : un seul système attendu")
  local line = score.lines[1]
  local maxOrigin = 0
  local lowestNote = -math.huge
  for i = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
    local notation = score.notations[i + 1]
    local _list_0 = notation.lyrics
    for _index_0 = 1, #_list_0 do
      local lyric = _list_0[_index_0]
      if lyric.text and lyric.text ~= "" then
        maxOrigin = math.max(maxOrigin, lyric.origin.y)
      end
    end
    if notation.isNeume then
      local _list_1 = notation.notes
      for _index_0 = 1, #_list_1 do
        local note = _list_1[_index_0]
        lowestNote = math.max(lowestNote, note.bounds.y + note.bounds.height)
      end
    end
  end
  return {
    ctxt = ctxt,
    line = line,
    maxOrigin = maxOrigin,
    lowestNote = lowestNote,
    margin = ctxt.minSpaceBelowStaff * ctxt.staffInterval,
    staffBottom = (ctxt.staffLineWeight / 2 - 1) * ctxt.staffInterval
  }
end
local near
near = function(a, b, label)
  return assert(math.abs(a - b) < 1e-6, tostring(label) .. " : " .. tostring(a) .. " ≠ " .. tostring(b))
end
local normal = layout([[name: T;
%%
(c4) Mi(f) se(g) (::)
]])
near(normal.line.lyricLineBaseline, normal.staffBottom + normal.margin + normal.maxOrigin, "système normal : ligne de base")
local low = layout([[name: T;
%%
(c4) Mi(a) se(g) (::)
]])
assert(low.lowestNote > low.staffBottom, "lyric_descent_spec : la note devrait être sous la portée")
near(low.line.lyricLineBaseline - low.maxOrigin, low.lowestNote + low.margin, "note grave sous une syllabe : haut des paroles")
local melisma = layout([[name: T;
%%
(c4) Mi(f) (a) se(g) (::)
]])
local highMelisma = layout([[name: T;
%%
(c4) Mi(f) (h) se(g) (::)
]])
assert(melisma.lowestNote > melisma.staffBottom, "lyric_descent_spec : le mélisme devrait descendre sous la portée")
near(melisma.line.lyricLineBaseline, highMelisma.line.lyricLineBaseline, "mélisme grave : ligne de base inchangée")
local apart = layout([[name: T;
%%
(c4) Mi(a) se(g) Quí(h) (::)
]])
local plain = layout([[name: T;
%%
(c4) Mi(a) se(g) mi(h) (::)
]])
near(apart.line.lyricLineBaseline, plain.line.lyricLineBaseline, "ascendante éloignée : ligne de base")
near(apart.line.lyricLineBaseline - 10.08, apart.lowestNote + apart.margin, "ascendante éloignée : la syllabe grave seule décide")
local together = layout([[name: T;
%%
(c4) Quí(a) se(g) (::)
]])
near(together.line.lyricLineBaseline - together.maxOrigin, together.lowestNote + together.margin, "ascendante au-dessus de la note grave")
return print("lyric_descent_spec: ok")
