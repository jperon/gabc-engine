local E = require("exsurge.init")
local D = require("exsurge.drawing")
local layout
layout = function(content, width)
  if width == nil then
    width = 400
  end
  local ctxt = D.ChantContext.new()
  ctxt:setFont("Fake", 16, { }, {
    Regular = E.fakeFont
  })
  ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
  ctxt.unbreakableSyllableNotes = 0
  ctxt.unbreakableInitialNotes = 0
  ctxt.unbreakableFinalNotes = 0
  local source = "name: T;\n%%\n(c4) " .. tostring(content) .. " (::)\n"
  local mappings = E.createMappingsFromSource(ctxt, source)
  local score = E.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return ctxt, score
end
local notesOf
notesOf = function(score)
  local out = { }
  local _list_0 = score.notations
  for _index_0 = 1, #_list_0 do
    local notation = _list_0[_index_0]
    if notation.isNeume then
      local _list_1 = notation.notes
      for _index_1 = 1, #_list_1 do
        local note = _list_1[_index_1]
        out[#out + 1] = {
          note = note,
          neume = notation,
          x = notation.bounds.x + note.bounds.x,
          right = notation.bounds.x + note.bounds:right(),
          staffPosition = note.staffPosition
        }
      end
    end
  end
  return out
end
local gapsOf
gapsOf = function(syllable)
  local ctxt, score = layout("a(" .. tostring(syllable) .. ")")
  local ns = notesOf(score)
  local gaps = { }
  for i = 1, #ns - 1 do
    gaps[#gaps + 1] = ns[i + 1].x - ns[i].right
  end
  return {
    ctxt = ctxt,
    ns = ns,
    gaps = gaps,
    score = score
  }
end
local notationGapsOf
notationGapsOf = function(syllable)
  local ctxt, score = layout("a(" .. tostring(syllable) .. ")")
  local list = { }
  local _list_0 = score.notations
  for _index_0 = 1, #_list_0 do
    local notation = _list_0[_index_0]
    if notation.isNeume then
      list[#list + 1] = notation
    end
  end
  local gaps = { }
  for i = 1, #list - 1 do
    gaps[#gaps + 1] = list[i + 1].bounds.x - list[i].bounds:right()
  end
  return {
    ctxt = ctxt,
    gaps = gaps,
    list = list
  }
end
local approx
approx = function(a, b)
  return math.abs(a - b) < 1e-6
end
local ctxt, gaps
do
  local _obj_0 = gapsOf("g!h")
  ctxt, gaps = _obj_0.ctxt, _obj_0.gaps
end
assert(#gaps == 1 and approx(gaps[1], 0), "g!h : joint " .. tostring(gaps[1]) .. " au lieu de 0")
local intra = ctxt.intraNeumeSpacing
local _list_0 = {
  {
    "g/h",
    intra
  },
  {
    "g//h",
    2 * intra
  },
  {
    "g h",
    intra
  },
  {
    "g!/h",
    intra
  },
  {
    "g!//h",
    2 * intra
  },
  {
    "g! h",
    intra
  }
}
for _index_0 = 1, #_list_0 do
  local _des_0 = _list_0[_index_0]
  local syllable, expected
  syllable, expected = _des_0[1], _des_0[2]
  local m = notationGapsOf(syllable)
  assert(#m.gaps == 1 and approx(m.gaps[1], expected), tostring(syllable) .. " : écart de notation " .. tostring(m.gaps[1]) .. " au lieu de " .. tostring(expected))
end
local _list_1 = {
  "h/h",
  "h h",
  "h!/h",
  "h!//h",
  "h! h"
}
for _index_0 = 1, #_list_1 do
  local syllable = _list_1[_index_0]
  local m = gapsOf(syllable)
  local expected
  if syllable == "h!//h" then
    expected = 2 * intra
  else
    expected = intra
  end
  assert(#m.gaps == 1 and approx(m.gaps[1], expected), tostring(syllable) .. " : unisson " .. tostring(m.gaps[1]) .. " au lieu de " .. tostring(expected))
end
local _list_2 = {
  {
    "hh",
    {
      intra
    }
  },
  {
    "hhh",
    {
      intra,
      intra
    }
  },
  {
    "hhg",
    {
      intra,
      0
    }
  }
}
for _index_0 = 1, #_list_2 do
  local _des_0 = _list_2[_index_0]
  local syllable, expected
  syllable, expected = _des_0[1], _des_0[2]
  local m = gapsOf(syllable)
  assert(#m.gaps == #expected, tostring(syllable) .. " : " .. tostring(#m.gaps) .. " joints, " .. tostring(#expected) .. " attendus")
  for i = 1, #expected do
    assert(approx(m.gaps[i], expected[i]), tostring(syllable) .. " : joint " .. tostring(i) .. " = " .. tostring(m.gaps[i]) .. " au lieu de " .. tostring(expected[i]))
  end
end
local m = gapsOf("ghhg")
assert(#m.gaps == 3, "ghhg : " .. tostring(#m.gaps) .. " joints, 3 attendus")
assert(m.gaps[1] < 0, "ghhg : recouvrement du PodatusUpper perdu (" .. tostring(m.gaps[1]) .. ")")
assert(approx(m.gaps[2], intra), "ghhg : unisson " .. tostring(m.gaps[2]) .. " au lieu de " .. tostring(intra))
assert(approx(m.gaps[3], 0), "ghhg : clivis " .. tostring(m.gaps[3]) .. " au lieu de 0")
local implicit = gapsOf("hvGFe!fwg")
local explicit = gapsOf("hvGF!/e!fwg")
assert(#implicit.gaps == #explicit.gaps, "frontière implicite : " .. tostring(#implicit.gaps) .. " écarts contre " .. tostring(#explicit.gaps))
for i = 1, #explicit.gaps do
  assert(approx(implicit.gaps[i], explicit.gaps[i]), "frontière implicite : écart " .. tostring(i) .. " = " .. tostring(implicit.gaps[i]) .. " au lieu de " .. tostring(explicit.gaps[i]))
end
assert(approx(implicit.gaps[3], intra), "frontière implicite F->e : " .. tostring(implicit.gaps[3]) .. " au lieu de " .. tostring(intra))
assert(approx(implicit.gaps[4], 0), "joint e!f : " .. tostring(implicit.gaps[4]) .. " au lieu de 0")
local pes = gapsOf("gh")
assert(pes.ns[2].right == pes.ns[1].right, "pes : le PodatusUpper n'est plus aligné à droite")
assert(pes.gaps[1] < 0, "pes : recouvrement du PodatusUpper perdu (" .. tostring(pes.gaps[1]) .. ")")
local clivis = gapsOf("hg")
assert(#clivis.gaps == 1 and approx(clivis.gaps[1], 0), "clivis : joint " .. tostring(clivis.gaps[1]) .. " au lieu de 0")
local torculus = gapsOf("hih")
assert(#torculus.gaps == 2 and approx(torculus.gaps[1], 0) and approx(torculus.gaps[2], 0), "torculus : joints " .. tostring(table.concat(torculus.gaps, ',')) .. " au lieu de 0,0")
local climacus = gapsOf("jIH")
assert(#climacus.gaps >= 1 and climacus.gaps[#climacus.gaps] < 0, "climacus : chevauchement des inclinata perdu (" .. tostring(climacus.gaps[#climacus.gaps]) .. ")")
local joint = gapsOf("h!h")
assert(#joint.gaps == 1 and approx(joint.gaps[1], 0), "h!h : joint " .. tostring(joint.gaps[1]) .. " au lieu de 0")
local quilisma = gapsOf("hhw")
assert(#quilisma.gaps == 1 and approx(quilisma.gaps[1], intra), "hhw : unisson " .. tostring(quilisma.gaps[1]) .. " au lieu de " .. tostring(intra))
local unisonGapsOf
unisonGapsOf = function(syllable)
  m = gapsOf(syllable)
  local out = { }
  for i = 1, #m.gaps do
    if m.ns[i].staffPosition == m.ns[i + 1].staffPosition then
      out[#out + 1] = m.gaps[i]
    end
  end
  return out
end
local checkUnisons
checkUnisons = function(label, syllable, count)
  gaps = unisonGapsOf(syllable)
  assert(#gaps == count, tostring(label) .. " : " .. tostring(#gaps) .. " unissons, " .. tostring(count) .. " attendus")
  for _index_0 = 1, #gaps do
    local gap = gaps[_index_0]
    assert(approx(gap, intra), tostring(label) .. " : unisson " .. tostring(gap) .. " au lieu de " .. tostring(intra) .. " (espace doublé ou manquant)")
  end
end
checkUnisons("ixjjvIG'", "ixjjvIG'", 1)
checkUnisons("Dómini", "f_[oh:h]g_[oh:h]d_[oh:h]fv.efd.!fg!hvhg", 1)
checkUnisons("Béniamin", "jjjkvJ'IGh_g/h!iw!jvIHijhhg.", 3)
checkUnisons("Congregáte", "hf/hhf//hhf//hhjvIH.!f!hhjvIH'/!ihh'hf", 6)
local witness = gapsOf("hvhg")
assert(approx(witness.gaps[2], 0), "hvhg : clivis h-g " .. tostring(witness.gaps[2]) .. " au lieu de 0")
local N = require("exsurge.neumes")
local C = require("exsurge.chant")
ctxt = D.ChantContext.new()
ctxt:setFont("Fake", 16, { }, {
  Regular = E.fakeFont
})
ctxt:setGlyphScaling(12 / ctxt.glyphPunctumWidth)
ctxt.activeClef = C.Clef.default()
local first = C.Note.new()
local second = C.Note.new()
first.staffPosition = 5
second.staffPosition = 5
local chain = N.Neume.new({
  first,
  second
})
local builder = N.NeumeBuilder.new(ctxt, chain)
builder:noteAt(first, D.GlyphCode.PunctumQuadratum)
builder:noteAt(second, D.GlyphCode.PunctumQuadratum)
local chainGap = second.bounds.x - (first.bounds.x + first.bounds.width)
assert(approx(chainGap, ctxt.intraNeumeSpacing), "chaîne noteAt d'unisson : " .. tostring(chainGap) .. " au lieu de " .. tostring(ctxt.intraNeumeSpacing))
return print("joint_spacing_spec: ok")
