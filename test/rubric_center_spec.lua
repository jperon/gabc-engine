local harnais = require("harnais")
local gabc
gabc = function(body)
  return "name: RubricCenter;\n%%\n(c3) " .. body .. " (::)\n"
end
local score_of
score_of = function(body, width, opts)
  if width == nil then
    width = 400
  end
  if opts == nil then
    opts = { }
  end
  local ctxt = harnais.context()
  for key, value in pairs(opts) do
    ctxt[key] = value
  end
  return harnais.layout(ctxt, gabc(body), width)
end
local findLyric
findLyric = function(body, needle, width, opts)
  if width == nil then
    width = 400
  end
  if opts == nil then
    opts = { }
  end
  local score = score_of(body, width, opts)
  for i = 0, #score.notations - 1 do
    local _list_0 = score.notations[i + 1].lyrics or { }
    for _index_0 = 1, #_list_0 do
      local lyric = _list_0[_index_0]
      if lyric.originalText and lyric.originalText:find(needle, 1, true) then
        return lyric, score
      end
    end
  end
  return error("parole introuvable : " .. tostring(needle))
end
local failures = { }
local check
check = function(label, f)
  local ok, err = pcall(f)
  if not (ok) then
    failures[#failures + 1] = tostring(label) .. " : " .. tostring(err)
  end
end
for _, rubric in ipairs({
  "<i>ij.</i>",
  "<i>ii.</i>"
}) do
  check("centrage sur " .. tostring(rubric), function()
    local lyric = findLyric("Chri(h)ste,(gh) au(f)di(g) nos. " .. rubric .. "(h.)", "nos.")
    return assert(lyric.vowelSegmentStart == 1, "voyelle " .. tostring(lyric.vowelSegmentStart) .. " au lieu de 1 (le o de nos)")
  end)
end
check("centrage sur son", function()
  local lyric = findLyric("i(e)son. <i>ij.</i>(f.)", "son.")
  return assert(lyric.vowelSegmentStart == 1, "voyelle " .. tostring(lyric.vowelSegmentStart) .. " au lieu de 1 (le o de son)")
end)
local litanies = "Chri(h)ste,(gh) au(f)di(g) nos. <i>ii.</i>(h.) (::) " .. "Chri(h)ste,(g) ex(h)áu(f)di(g) nos. <i>ii.</i>(h.)"
check("césure en fin de système", function()
  local score = score_of(litanies, 170, {
    hyphenateWithinSyllables = true
  })
  local _list_0 = score.lines
  for _index_0 = 1, #_list_0 do
    local line = _list_0[_index_0]
    if line.intraSyllableSplit then
      local split = line.intraSyllableSplit
      error("césure intra-syllabe à l'offset " .. tostring(split.offset) .. " : « " .. tostring(split.prefix.text) .. "- » / « " .. tostring(split.lyric.text) .. " »")
    end
  end
end)
check("candidats de césure", function()
  local lyric = findLyric("nos. <i>ii.</i>(h.)", "nos.")
  return assert(#lyric:intraSyllableCandidates() == 0, "une frontière de césure subsiste dans la rubrique")
end)
check("rubrique seule", function()
  local lyric = findLyric("<i>ij.</i>(gh//efED.)", "ij.")
  return assert(lyric.vowelSegmentStart == 0, "voyelle " .. tostring(lyric.vowelSegmentStart) .. " au lieu de 0")
end)
check("astérisque et rubrique", function()
  local lyric = findLyric("* <i>ij.</i>(ghGF)", "ij.")
  return assert(lyric.vowelSegmentStart == 2, "voyelle " .. tostring(lyric.vowelSegmentStart) .. " au lieu de 2")
end)
check("rubrique avant le texte", function()
  local lyric = findLyric("<i>Ps.</i> Be(h)", "Ps.")
  return assert(lyric.vowelSegmentStart == 5, "voyelle " .. tostring(lyric.vowelSegmentStart) .. " au lieu de 5")
end)
check("italique chanté ra", function()
  local lyric = findLyric("o(g)<i>ra</i>(f)", "ra")
  return assert(lyric.vowelSegmentStart == 1, "voyelle " .. tostring(lyric.vowelSegmentStart) .. " au lieu de 1")
end)
check("italique chanté tú", function()
  local lyric = findLyric("vir<i>tú</i>tis(h)", "vir")
  return assert(lyric.vowelSegmentStart == 1, "voyelle " .. tostring(lyric.vowelSegmentStart) .. " au lieu de 1")
end)
check("deux mots romains", function()
  local lyric = findLyric("et ad(h)", "et ad")
  return assert(lyric.vowelSegmentStart == 3, "voyelle " .. tostring(lyric.vowelSegmentStart) .. " au lieu de 3")
end)
check("centrage explicite", function()
  local lyric = findLyric("nos. <i>{ij.}</i>(h.)", "nos.")
  assert(lyric.centerStartIndex == 5, "le centrage explicite doit rester à 5 : " .. tostring(lyric.centerStartIndex))
  return assert(lyric.vowelSegmentStart == 5, "voyelle " .. tostring(lyric.vowelSegmentStart) .. " au lieu de 5")
end)
local checkLength
checkLength = function(label, body, needle, expected, width, opts)
  if width == nil then
    width = 400
  end
  if opts == nil then
    opts = { }
  end
  return check(label, function()
    local lyric = findLyric(body, needle, width, opts)
    local actual = lyric:sungLength()
    return assert(actual == expected, "longueur chantée " .. tostring(actual) .. " au lieu de " .. tostring(expected))
  end)
end
checkLength("longueur ij", "nos. <i>ij.</i>(h.)", "nos.", 4)
checkLength("longueur ii", "nos. <i>ii.</i>(h.)", "nos.", 4)
checkLength("longueur espace de fin", "nos. <i>ij.</i> (h.)", "nos.", 4)
checkLength("longueur deux rubriques", "nos. <i>ij.</i> <i>Ps.</i>(h.)", "nos.", 4)
checkLength("longueur rubrique seule", "<i>ij.</i>(h.)", "ij.", 3)
checkLength("longueur astérisque", "* <i>ij.</i>(h.)", "*", 5)
checkLength("longueur rubrique avant", "<i>Ps.</i> Be(h)", "Ps.", 6)
checkLength("longueur deux mots", "et ad(h)", "et ad", 5)
checkLength("longueur sans espace", "vir<i>tú</i>tis(h)", "vir", 8)
checkLength("longueur rubrique au milieu", "nos. <i>ij.</i> sunt(h)", "nos.", 13)
checkLength("longueur sans couleur", "nos. <i>ij.</i>(h.)", "nos.", 4, 400, {
  rubric_italics = false
})
checkLength("longueur avec connecteur", "nos. <i>ij.</i>(h)ter(g)", "nos.", 4, 60)
if #failures > 0 then
  error("\n" .. table.concat(failures, "\n"))
end
return print("rubric_center_spec: ok")
