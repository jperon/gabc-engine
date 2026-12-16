-- Rubrique sans notes : un système qui ne porte que des syllabes sans notes
-- (texte) est gravé en texte seul, sans portée, sans clé, sans custos.
-- Voir docs/agents/linebreaking.md.

init = require "exsurge.init"
D = require "exsurge.drawing"
Gabc = require "exsurge.gabc"
Chant = require "exsurge.chant"

SOURCE = [[name: Rubrique;
%%
(c3) in(g) re(g)gno(g) cae(g)ló(ghr1)rum.(h.) (::)
<i>Praeter</i>() <i>punctum,</i>() <i>omnia</i>() <i>fiunt</i>() <i>ut</i>() <i>in</i>() <i>tono</i>() <i>praecedenti,</i>() <i>servata</i>() <i>intervallorum</i>() <i>differentia.</i>() <i>In</i>() <i>monosyllaba</i>() <i>vel</i>() <i>hebraica</i>() <i>voce</i>() <i>ita</i>() <i>fit</i>() <i>punctum</i>() :
A/ nés(h)ci(h)o(gr1) vos.(g.) (::)
]]

count = (text, needle) ->
  n = 0
  pos = 1
  while true
    at = text\find needle, pos, true
    break unless at
    n += 1
    pos = at + #needle
  n

-- Systèmes (groupes <g class="chantLine">) du SVG, dans l'ordre.
systems = (svg) ->
  starts = {}
  pos = 1
  while true
    at = svg\find '<g class="chantLine"', pos, true
    break unless at
    starts[#starts + 1] = at
    pos = at + 1
  out = {}
  for i = 1, #starts
    out[i] = svg\sub starts[i], (starts[i + 1] or #svg + 1) - 1
  out

-- 1. À 200, la rubrique occupe son propre système : texte seul, sans portée,
-- clé, custos ni glyphe de notation ; les systèmes notés gardent leur portée.
chunks = systems init.render_svg SOURCE, 200, {}
rubricIndex = nil
for i, chunk in ipairs chunks
  rubricIndex = i if chunk\find "Praeter", 1, true
assert rubricIndex, "la rubrique doit être gravée"
rubric = chunks[rubricIndex]
assert count(rubric, 'class="staffLine"') == 0, "la rubrique ne doit pas avoir de lignes de portée"
assert count(rubric, "ChantNotationElement DoClef") == 0, "la rubrique ne doit pas avoir de clé"
assert count(rubric, "ChantNotationElement Custos") == 0, "la rubrique ne doit pas avoir de custos"
assert count(rubric, 'class=" note"') == 0, "la rubrique ne doit pas avoir de note"
uses = count rubric, '<use xlink:href="#'
emptyUses = count rubric, '<use xlink:href="#None"'
assert uses == emptyUses, "la rubrique ne doit produire que des glyphes vides"
assert #chunks >= 3, "la rubrique doit former un système à part"
noted = 0
for i, chunk in ipairs chunks
  continue if i == rubricIndex
  if chunk\find 'class=" note"', 1, true
    noted += 1
    assert count(chunk, 'class="staffLine"') == 4, "un système noté garde ses quatre lignes"
assert noted >= 2, "les deux systèmes notés doivent rester"
prevChunk = chunks[rubricIndex - 1]
assert count(prevChunk, "ChantNotationElement Custos") == 0,
  "pas de custos à la fin du système précédent la rubrique"

-- 2. Hauteur : le système de la rubrique ne réserve pas d'espace de portée
-- au-dessus du texte, et ne porte pas de custos.
layout = (source, width) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", 16, {}, { Regular: init.fakeFont }
  mappings = Gabc.createMappingsFromSource ctxt, source
  score = Chant.ChantScore.new ctxt, mappings, false
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  { :score, :ctxt }

{ :score, :ctxt } = layout SOURCE, 200
textLine = nil
for line in *score.lines
  notes = 0
  for k = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1
    notation = score.notations[k + 1]
    notes += 1 if notation.isNeume and notation.notes and #notation.notes > 0
  textLine = line if notes == 0
assert textLine, "un système sans notes doit exister à 200"
assert textLine.notationBounds.y > -ctxt.staffInterval,
  "pas d'espace de portée au-dessus de la rubrique"
assert textLine.custos == nil, "pas de custos dans la rubrique"

-- 3. Témoins : des syllabes sans notes au milieu d'une ligne notée ne
-- suppriment pas sa portée ; à 400 la rubrique partage la ligne des notes.
CONTROL = [[name: Témoin;
%%
(c4) a(f) <i>gloria</i>() b(g) (::)
]]
control = systems init.render_svg CONTROL, 400
assert #control == 1, "le témoin tient sur un système"
assert count(control[1], 'class="staffLine"') == 4, "le témoin garde sa portée"
assert count(control[1], "ChantNotationElement DoClef") == 1, "le témoin garde sa clé"
assert control[1]\find "gloria", 1, true
assert count(control[1], 'class=" note"') == 2, "le témoin garde ses deux notes"

wide = systems init.render_svg SOURCE, 400
shared = nil
for chunk in *wide
  shared = chunk if chunk\find "Praeter", 1, true
assert shared, "à 400 la rubrique est gravée"
assert count(shared, 'class="staffLine"') == 4, "une ligne notée garde sa portée"
assert count(shared, 'class=" note"') > 0, "une ligne notée garde ses notes"

-- 4. Custos explicites seuls : une ligne qui ne porte que des custos
-- explicites à paroles (a(k+) … e(a+), comme la fin du corpus
-- line-breaks-and-custodes) n'est pas « sans notes » au sens rubrique :
-- le glyphe de custos porte une position de portée, et sa parole est
-- gravée dans le même fragment. Le chemin texte seul supprimerait les
-- deux. La ligne garde donc portée, clé, glyphes et paroles.
CUSTOS_SOURCE = [[name: Custos seuls;
%%
(c4) Ky(f)ri(g)e(h) (z) a(k+) b(j+) c(l+) d(b+) e(a+) (::)
]]
custosChunks = systems init.render_svg CUSTOS_SOURCE, 400
assert #custosChunks == 2, "le saut de ligne doit isoler la ligne de custos"
custosLine = custosChunks[2]
assert count(custosLine, 'class="staffLine"') == 4, "une ligne de custos garde sa portée"
assert count(custosLine, "ChantNotationElement DoClef") == 1, "une ligne de custos garde sa clé"
assert count(custosLine, "ChantNotationElement Custos") == 5, "les cinq custos explicites doivent être gravés"
for letter in *{"a", "b", "c", "d", "e"}
  assert custosLine\find ">" .. letter .. "<", 1, true,
    "la parole #{letter} du custos doit être gravée"
custosLayout = layout CUSTOS_SOURCE, 400
assert custosLayout.score.lines[2].hasNotes,
  "un custos explicite compte comme note pour rangeHasNotes"

print "rubrique_spec: ok"
