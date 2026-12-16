local E = require("exsurge.init")
local D = require("exsurge.drawing")
local layout
layout = function(source, width, textSize)
  local ctxt = D.ChantContext.new()
  ctxt:setFont("Fake", textSize, { }, {
    Regular = E.fakeFont
  })
  ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
  ctxt.unbreakableSyllableNotes = 0
  ctxt.unbreakableInitialNotes = 0
  ctxt.unbreakableFinalNotes = 0
  ctxt.minimumDividerSpace = true
  ctxt.keepLyricsWithinStaffRight = true
  ctxt.justifyBetweenSyllables = true
  ctxt.greedyStretchLimit = false
  ctxt.hyphenate_within_syllables = true
  ctxt.rubric_italics = true
  local mappings = E.createMappingsFromSource(ctxt, source)
  local score = E.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return ctxt, score
end
local verse = "<i>Ps.</i> Dó(g)mi(hg)nus(gj) re(j)gná(j)vit,(j) de(j)có(ji)rem(jk) in(k)dú(jk)tus(j) est :(j.) *(:) in(jh~)dú(hj)tus(j) est(j) Dó(j)mi(j)nus(j) for(j)ti(j)tú(j)di(j)nem,(jji) et(gh) prae(ji)cín(h)xit(h) se.(g.) (::) "
local source = "name: Lux fulgebit;\nmode:8;\n%%\n(c4) " .. verse
local WIDTH = 565
local TEXT = 24
local ctxt, score = layout(source, WIDTH, TEXT)
local starOf
starOf = function(score)
  for k, n in ipairs(score.notations) do
    if n.isDivider and n:hasLyrics() then
      local _list_0 = n.lyrics
      for _index_0 = 1, #_list_0 do
        local l = _list_0[_index_0]
        if l.spans and l.spans[1] and l.spans[1].text == "*" then
          return k, n, l
        end
      end
    end
  end
  return nil
end
local index, bar, star = starOf(score)
assert(star, "astérisque de chœur introuvable")
local line = nil
local _list_0 = score.lines
for _index_0 = 1, #_list_0 do
  local l = _list_0[_index_0]
  if index > l.notationsStartIndex and index <= l.notationsStartIndex + l.numNotationsOnLine then
    line = l
  end
end
assert(line, "astérisque hors de toute ligne")
local left, right = star:getLeft(), star:getRight()
assert(right <= line.staffRight + 0.0001, "astérisque hors du système : droite " .. tostring(right) .. " > " .. tostring(line.staffRight))
local prevRight = 0
for k = index - 1, line.notationsStartIndex + 1, -1 do
  local n = score.notations[k]
  if n:hasLyrics() then
    prevRight = n.lyrics[#n.lyrics]:getRight()
    break
  end
end
assert(prevRight <= left + 0.0001, "parole précédente recouverte par l'astérisque : parole jusqu'à " .. tostring(prevRight) .. ", étoile à partir de " .. tostring(left))
for k = line.notationsStartIndex + 1, line.notationsStartIndex + line.numNotationsOnLine do
  local _continue_0 = false
  repeat
    local n = score.notations[k]
    if not (n.isNeume) then
      _continue_0 = true
      break
    end
    local overlap = math.min(right, n.bounds:right()) - math.max(left, n.bounds.x)
    assert(overlap <= 0.0001, tostring(n.className) .. " recouvert par l'astérisque de " .. tostring(overlap) .. " : étoile " .. tostring(left) .. ".." .. tostring(right) .. ", note " .. tostring(n.bounds.x) .. ".." .. tostring(n.bounds:right()))
    _continue_0 = true
  until true
  if not _continue_0 then
    break
  end
end
local ctxtNarrow, scoreNarrow = layout(source, 300, TEXT)
local checked = 0
local _list_1 = scoreNarrow.lines
for _index_0 = 1, #_list_1 do
  local _continue_0 = false
  repeat
    local l = _list_1[_index_0]
    if not (l.hasNotes) then
      _continue_0 = true
      break
    end
    local first = scoreNarrow.notations[l.notationsStartIndex + 1]
    assert(first, "ligne avec notes sans première notation")
    assert(first.bounds.x >= l.startingClef.bounds:right() - 0.0001, "première notation sous la clé : x=" .. tostring(first.bounds.x) .. " < fin de clé " .. tostring(l.startingClef.bounds:right()))
    checked = checked + 1
    _continue_0 = true
  until true
  if not _continue_0 then
    break
  end
end
return assert(checked > 0, "aucune ligne avec notes à la largeur 300")
