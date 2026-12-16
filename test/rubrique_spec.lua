local init = require("exsurge.init")
local D = require("exsurge.drawing")
local Gabc = require("exsurge.gabc")
local Chant = require("exsurge.chant")
local SOURCE = [[name: Rubrique;
%%
(c3) in(g) re(g)gno(g) cae(g)ló(ghr1)rum.(h.) (::)
<i>Praeter</i>() <i>punctum,</i>() <i>omnia</i>() <i>fiunt</i>() <i>ut</i>() <i>in</i>() <i>tono</i>() <i>praecedenti,</i>() <i>servata</i>() <i>intervallorum</i>() <i>differentia.</i>() <i>In</i>() <i>monosyllaba</i>() <i>vel</i>() <i>hebraica</i>() <i>voce</i>() <i>ita</i>() <i>fit</i>() <i>punctum</i>() :
A/ nés(h)ci(h)o(gr1) vos.(g.) (::)
]]
local count
count = function(text, needle)
  local n = 0
  local pos = 1
  while true do
    local at = text:find(needle, pos, true)
    if not (at) then
      break
    end
    n = n + 1
    pos = at + #needle
  end
  return n
end
local systems
systems = function(svg)
  local starts = { }
  local pos = 1
  while true do
    local at = svg:find('<g class="chantLine"', pos, true)
    if not (at) then
      break
    end
    starts[#starts + 1] = at
    pos = at + 1
  end
  local out = { }
  for i = 1, #starts do
    out[i] = svg:sub(starts[i], (starts[i + 1] or #svg + 1) - 1)
  end
  return out
end
local chunks = systems(init.render_svg(SOURCE, 200, { }))
local rubricIndex = nil
for i, chunk in ipairs(chunks) do
  if chunk:find("Praeter", 1, true) then
    rubricIndex = i
  end
end
assert(rubricIndex, "la rubrique doit être gravée")
local rubric = chunks[rubricIndex]
assert(count(rubric, 'class="staffLine"') == 0, "la rubrique ne doit pas avoir de lignes de portée")
assert(count(rubric, "ChantNotationElement DoClef") == 0, "la rubrique ne doit pas avoir de clé")
assert(count(rubric, "ChantNotationElement Custos") == 0, "la rubrique ne doit pas avoir de custos")
assert(count(rubric, 'class=" note"') == 0, "la rubrique ne doit pas avoir de note")
local uses = count(rubric, '<use xlink:href="#')
local emptyUses = count(rubric, '<use xlink:href="#None"')
assert(uses == emptyUses, "la rubrique ne doit produire que des glyphes vides")
assert(#chunks >= 3, "la rubrique doit former un système à part")
local noted = 0
for i, chunk in ipairs(chunks) do
  local _continue_0 = false
  repeat
    if i == rubricIndex then
      _continue_0 = true
      break
    end
    if chunk:find('class=" note"', 1, true) then
      noted = noted + 1
      assert(count(chunk, 'class="staffLine"') == 4, "un système noté garde ses quatre lignes")
    end
    _continue_0 = true
  until true
  if not _continue_0 then
    break
  end
end
assert(noted >= 2, "les deux systèmes notés doivent rester")
local prevChunk = chunks[rubricIndex - 1]
assert(count(prevChunk, "ChantNotationElement Custos") == 0, "pas de custos à la fin du système précédent la rubrique")
local layout
layout = function(source, width)
  local ctxt = D.ChantContext.new()
  ctxt:setFont("Fake", 16, { }, {
    Regular = init.fakeFont
  })
  local mappings = Gabc.createMappingsFromSource(ctxt, source)
  local score = Chant.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return {
    score = score,
    ctxt = ctxt
  }
end
local score, ctxt
do
  local _obj_0 = layout(SOURCE, 200)
  score, ctxt = _obj_0.score, _obj_0.ctxt
end
local textLine = nil
local _list_0 = score.lines
for _index_0 = 1, #_list_0 do
  local line = _list_0[_index_0]
  local notes = 0
  for k = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
    local notation = score.notations[k + 1]
    if notation.isNeume and notation.notes and #notation.notes > 0 then
      notes = notes + 1
    end
  end
  if notes == 0 then
    textLine = line
  end
end
assert(textLine, "un système sans notes doit exister à 200")
assert(textLine.notationBounds.y > -ctxt.staffInterval, "pas d'espace de portée au-dessus de la rubrique")
assert(textLine.custos == nil, "pas de custos dans la rubrique")
local CONTROL = [[name: Témoin;
%%
(c4) a(f) <i>gloria</i>() b(g) (::)
]]
local control = systems(init.render_svg(CONTROL, 400))
assert(#control == 1, "le témoin tient sur un système")
assert(count(control[1], 'class="staffLine"') == 4, "le témoin garde sa portée")
assert(count(control[1], "ChantNotationElement DoClef") == 1, "le témoin garde sa clé")
assert(control[1]:find("gloria", 1, true))
assert(count(control[1], 'class=" note"') == 2, "le témoin garde ses deux notes")
local wide = systems(init.render_svg(SOURCE, 400))
local shared = nil
for _index_0 = 1, #wide do
  local chunk = wide[_index_0]
  if chunk:find("Praeter", 1, true) then
    shared = chunk
  end
end
assert(shared, "à 400 la rubrique est gravée")
assert(count(shared, 'class="staffLine"') == 4, "une ligne notée garde sa portée")
assert(count(shared, 'class=" note"') > 0, "une ligne notée garde ses notes")
local CUSTOS_SOURCE = [[name: Custos seuls;
%%
(c4) Ky(f)ri(g)e(h) (z) a(k+) b(j+) c(l+) d(b+) e(a+) (::)
]]
local custosChunks = systems(init.render_svg(CUSTOS_SOURCE, 400))
assert(#custosChunks == 2, "le saut de ligne doit isoler la ligne de custos")
local custosLine = custosChunks[2]
assert(count(custosLine, 'class="staffLine"') == 4, "une ligne de custos garde sa portée")
assert(count(custosLine, "ChantNotationElement DoClef") == 1, "une ligne de custos garde sa clé")
assert(count(custosLine, "ChantNotationElement Custos") == 5, "les cinq custos explicites doivent être gravés")
local _list_1 = {
  "a",
  "b",
  "c",
  "d",
  "e"
}
for _index_0 = 1, #_list_1 do
  local letter = _list_1[_index_0]
  assert(custosLine:find(">" .. letter .. "<", 1, true, "la parole " .. tostring(letter) .. " du custos doit être gravée"))
end
local custosLayout = layout(CUSTOS_SOURCE, 400)
assert(custosLayout.score.lines[2].hasNotes, "un custos explicite compte comme note pour rangeHasNotes")
return print("rubrique_spec: ok")
