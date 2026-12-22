local E = require("exsurge.init")
local D = require("exsurge.drawing")
local layoutSource
layoutSource = function(source, width, textSize, opts)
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
  local mappings = E.createMappingsFromSource(ctxt, source)
  local score = E.ChantScore.new(ctxt, mappings, false)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return ctxt, score
end
local layout
layout = function(content, width, opts)
  if width == nil then
    width = 400
  end
  if opts == nil then
    opts = { }
  end
  return layoutSource("name: T;\n%%\n(c4) " .. tostring(content) .. " (::)\n", width, 16, opts)
end
local readFile
readFile = function(path)
  local f = io.open(path, "rb")
  local data = f:read("*a")
  f:close()
  return data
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
local punctum = ctxt.glyphPunctumWidth * ctxt.glyphScaling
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
    "g!/h",
    intra
  },
  {
    "g!//h",
    2 * intra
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
  "g h",
  "g! h"
}
for _index_0 = 1, #_list_1 do
  local syllable = _list_1[_index_0]
  local m = notationGapsOf(syllable)
  assert(#m.gaps == 1 and approx(m.gaps[1], punctum), tostring(syllable) .. " : blanc " .. tostring(m.gaps[1]) .. " au lieu d'une note " .. tostring(punctum))
end
local _list_2 = {
  "h/h",
  "h!/h",
  "h!//h"
}
for _index_0 = 1, #_list_2 do
  local syllable = _list_2[_index_0]
  local m = gapsOf(syllable)
  local expected
  if syllable == "h!//h" then
    expected = 2 * intra
  else
    expected = intra
  end
  assert(#m.gaps == 1 and approx(m.gaps[1], expected), tostring(syllable) .. " : unisson " .. tostring(m.gaps[1]) .. " au lieu de " .. tostring(expected))
end
local _list_3 = {
  "h h",
  "h! h"
}
for _index_0 = 1, #_list_3 do
  local syllable = _list_3[_index_0]
  local m = gapsOf(syllable)
  assert(#m.gaps == 1 and approx(m.gaps[1], punctum), tostring(syllable) .. " : unisson " .. tostring(m.gaps[1]) .. " au lieu du blanc " .. tostring(punctum))
end
local _list_4 = {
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
for _index_0 = 1, #_list_4 do
  local _des_0 = _list_4[_index_0]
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
local notesPerLine
notesPerLine = function(score)
  local out = { }
  local _list_5 = score.lines
  for _index_0 = 1, #_list_5 do
    local line = _list_5[_index_0]
    local ns = { }
    for idx = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
      local _continue_0 = false
      repeat
        local notation = score.notations[idx + 1]
        if not (notation and notation.isNeume) then
          _continue_0 = true
          break
        end
        local _list_6 = notation.notes
        for _index_1 = 1, #_list_6 do
          local note = _list_6[_index_1]
          ns[#ns + 1] = {
            staffPosition = note.staffPosition,
            x = notation.bounds.x + note.bounds.x,
            right = notation.bounds.x + note.bounds:right()
          }
        end
        _continue_0 = true
      until true
      if not _continue_0 then
        break
      end
    end
    out[#out + 1] = ns
  end
  return out
end
local unisonGapsIn
unisonGapsIn = function(score)
  local out = { }
  local _list_5 = notesPerLine(score)
  for _index_0 = 1, #_list_5 do
    local ns = _list_5[_index_0]
    for i = 1, #ns - 1 do
      if ns[i].staffPosition == ns[i + 1].staffPosition then
        out[#out + 1] = ns[i + 1].x - ns[i].right
      end
    end
  end
  return out
end
local checkUnisons
checkUnisons = function(label, syllable, count, width, opts)
  if width == nil then
    width = 400
  end
  if opts == nil then
    opts = { }
  end
  local score
  ctxt, score = layout("a(" .. tostring(syllable) .. ")", width, opts)
  gaps = unisonGapsIn(score)
  assert(#gaps == count, tostring(label) .. " : " .. tostring(#gaps) .. " unissons, " .. tostring(count) .. " attendus")
  for _index_0 = 1, #gaps do
    local gap = gaps[_index_0]
    assert(gap > 0, tostring(label) .. " : unisson " .. tostring(gap) .. " non strictement positif")
    assert(approx(gap, ctxt.intraNeumeSpacing), tostring(label) .. " : unisson " .. tostring(gap) .. " au lieu de " .. tostring(ctxt.intraNeumeSpacing) .. " (espace doublé ou manquant)")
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
local compressed
compressed = function(syllable, width)
  if width == nil then
    width = 116
  end
  return layout("a(" .. tostring(syllable) .. ")", width, {
    condensingTolerance = 1
  })
end
local checkCompressed
checkCompressed = function(label, syllable, count)
  local score
  ctxt, score = compressed(syllable)
  gaps = unisonGapsIn(score)
  assert(#gaps == count, tostring(label) .. " : " .. tostring(#gaps) .. " unissons, " .. tostring(count) .. " attendus")
  for _index_0 = 1, #gaps do
    local gap = gaps[_index_0]
    assert(gap > 0, tostring(label) .. " : unisson " .. tostring(gap) .. " non strictement positif")
    assert(approx(gap, ctxt.intraNeumeSpacing), tostring(label) .. " : unisson " .. tostring(gap) .. " au lieu de " .. tostring(ctxt.intraNeumeSpacing))
  end
end
checkCompressed("ixjjvIG' compressé", "ixjjvIG'", 1)
checkCompressed("Béniamin compressé", "jjjkvJ'IGh_g/h!iw!jvIHijhhg.", 3)
checkCompressed("Congregáte compressé", "hf/hhf//hhf//hhjvIH.!f!hhjvIH'/!ihh'hf", 6)
checkCompressed("Dómini compressé", "f_[oh:h]g_[oh:h]d_[oh:h]fv.efd.!fg!hvhg", 1)
checkCompressed("hhg compressé", "hhg", 1)
checkCompressed("ghhg compressé", "ghhg", 1)
checkCompressed("hh compressé", "hh", 1)
checkCompressed("hhh compressé", "hhh", 2)
local jointCtxt, jointScore = compressed("h!h")
local jointNs = notesOf(jointScore)
assert(approx(jointNs[2].x - jointNs[1].right, 0), "h!h compressé : joint " .. tostring(jointNs[2].x - jointNs[1].right) .. " au lieu de 0")
local clivisCtxt, clivisScore = compressed("hg")
local clivisNs = notesOf(clivisScore)
assert(approx(clivisNs[2].x - clivisNs[1].right, 0), "hg compressé : clivis " .. tostring(clivisNs[2].x - clivisNs[1].right) .. " au lieu de 0")
local _, pesScore = compressed("gh")
local pesNs = notesOf(pesScore)
assert(pesNs[2].x < pesNs[1].right, "gh compressé : recouvrement du PodatusUpper perdu")
local bookCtxt, bookScore = layoutSource(readFile("test/fixtures/224-29.gabc"), 800, 30, {
  keepLyricsWithinStaffRight = true,
  condensingTolerance = 0.5
})
local bookPairGap = nil
local _list_5 = bookScore.lines
for _index_0 = 1, #_list_5 do
  local line = _list_5[_index_0]
  local prev = nil
  for idx = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
    local _continue_0 = false
    repeat
      local notation = bookScore.notations[idx + 1]
      if not (notation and notation.isNeume) then
        _continue_0 = true
        break
      end
      if prev and prev.notes[1] and prev.notes[1].sourceGabc == "j" and notation.notes[1] and notation.notes[1].sourceGabc == "jv" then
        bookPairGap = notation.bounds.x - prev.bounds:right()
        break
      end
      prev = notation
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
end
assert(bookPairGap ~= nil, "224-29 : paire j/jv introuvable dans la ligne")
assert(bookPairGap > 0, "224-29 : écart j/jv " .. tostring(bookPairGap) .. " non strictement positif")
assert(approx(bookPairGap, bookCtxt.intraNeumeSpacing), "224-29 : écart j/jv " .. tostring(bookPairGap) .. " au lieu de " .. tostring(bookCtxt.intraNeumeSpacing))
local M = require("exsurge.chantline")
local wordSource = readFile("test/fixtures/224-29.gabc")
local wordOpts = {
  keepLyricsWithinStaffRight = true,
  condensingTolerance = 1
}
local wordCtxt, wordScore = layoutSource(wordSource, 500, 16, wordOpts)
local interwordMinimum = wordCtxt.staffInterval * wordCtxt.dimensions.interwordspacenotes
assert(interwordMinimum > 0)
local liTarGap
liTarGap = function(score)
  local _list_6 = score.lines
  for _index_0 = 1, #_list_6 do
    local line = _list_6[_index_0]
    local prev = nil
    local lastLyric = nil
    for idx = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
      local _continue_0 = false
      repeat
        local notation = score.notations[idx + 1]
        if not (notation and notation.isNeume) then
          _continue_0 = true
          break
        end
        local text
        if notation.lyrics and notation.lyrics[1] and notation.lyrics[1].originalText then
          text = notation.lyrics[1].originalText
        else
          text = ""
        end
        if prev and text == "tar" and lastLyric == "li" then
          return notation.bounds.x - prev.bounds:right()
        end
        if text ~= "" then
          lastLyric = text
        end
        prev = notation
        _continue_0 = true
      until true
      if not _continue_0 then
        break
      end
    end
  end
  return nil
end
local withX = liTarGap(wordScore)
assert(withX ~= nil, "224-29 : frontière li/tar introuvable")
assert(withX >= interwordMinimum - 1e-6, "li->tar " .. tostring(withX) .. " sous l'espace inter-verbal " .. tostring(interwordMinimum))
assert(withX > interwordMinimum + 1e-6, "li->tar " .. tostring(withX) .. " collé au plancher " .. tostring(interwordMinimum) .. " alors que d'autres mots gardent leur marge")
local noXScore
_, noXScore = layoutSource(wordSource:gsub("li%(ixjjvIG'%)", "li(ijjvIG')"), 500, 16, wordOpts)
local withoutX = liTarGap(noXScore)
assert(withoutX ~= nil, "224-29 sans x : frontière li/tar introuvable")
assert(withoutX > withX + 1e-6, "sans x, li->tar " .. tostring(withoutX) .. " devrait dépasser " .. tostring(withX) .. " (le x déclenche la compression)")
local _list_6 = wordScore.lines
for _index_0 = 1, #_list_6 do
  local line = _list_6[_index_0]
  local prev = nil
  for idx = line.notationsStartIndex, line.notationsStartIndex + line.numNotationsOnLine - 1 do
    local notation = wordScore.notations[idx + 1]
    if notation and notation.isNeume and prev and prev.isNeume and M.startsWordWithLyrics(notation) then
      local gap = notation.bounds.x - prev.bounds:right()
      assert(gap >= interwordMinimum - 1e-6, "frontière de mot " .. tostring(gap) .. " sous l'espace inter-verbal " .. tostring(interwordMinimum))
    end
    prev = notation
  end
end
local gapBetweenSources
gapBetweenSources = function(syllable, before, after)
  local score
  ctxt, score = layout("a(" .. tostring(syllable) .. ")", 100000)
  local ns = notesOf(score)
  for i = 1, #ns - 1 do
    local srcA = ns[i].note.sourceGabc or ""
    local srcB = ns[i + 1].note.sourceGabc or ""
    if srcA:sub(1, #before) == before and srcB:sub(1, #after) == after then
      return ns[i + 1].x - ns[i].right
    end
  end
  return nil
end
local expected = gapBetweenSources("f/hvGFg", "f/", "hv")
assert(expected ~= nil, "f/hvGFg : paire f/hv introuvable")
assert(approx(expected, intra), "f/hvGFg : espace explicite " .. tostring(expected) .. " au lieu de " .. tostring(intra))
local _list_7 = {
  "fhvGFg",
  "d!efhvGFg",
  "g_[oh:h]fhvGFgvFE",
  "de'fhvGFgef",
  "g_[oh:h]fhvGFgf"
}
for _index_0 = 1, #_list_7 do
  local syllable = _list_7[_index_0]
  local gap = gapBetweenSources(syllable, "f", "hv")
  assert(gap ~= nil, tostring(syllable) .. " : paire f/hv introuvable")
  assert(approx(gap, expected), tostring(syllable) .. " : écart implicite f->hv " .. tostring(gap) .. " au lieu de " .. tostring(expected) .. " (espace de /)")
end
local jointGap = gapBetweenSources("d!efhvGFg", "d!", "e")
assert(jointGap ~= nil and approx(jointGap, 0), "d!efhvGFg : joint d!e " .. tostring(tostring(jointGap)) .. " au lieu de 0")
return print("joint_spacing_spec: ok")
