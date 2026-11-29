local T = require("exsurge.text")
local L = T.language.latin
local S = T.language.spanish
local same
same = function(got, want)
  assert(#got == #want, "expected " .. tostring(#want) .. " syllables, got " .. tostring(#got))
  for i = 1, #want do
    assert(got[i] == want[i], "syllable " .. tostring(i) .. ": " .. tostring(got[i]) .. " vs " .. tostring(want[i]))
  end
end
same(L:syllabifyWord("Christe"), {
  "Chris",
  "te"
})
same(L:syllabifyWord("Iesu"), {
  "Ie",
  "su"
})
same(L:syllabifyWord("alleluia"), {
  "al",
  "le",
  "lu",
  "ia"
})
same(L:syllabifyWord("cuius"), {
  "cu",
  "ius"
})
same(L:syllabifyWord("euge"), {
  "e",
  "u",
  "ge"
})
same(L:syllabifyWord("la-crima"), {
  "la",
  "cri",
  "ma"
})
same(L:syllabifyWord("architectus"), {
  "ar",
  "chi",
  "tec",
  "tus"
})
same(L:syllabifyWord("quoniam"), {
  "quo",
  "ni",
  "am"
})
same(L:syllabifyWord("Angelus"), {
  "An",
  "ge",
  "lus"
})
same(L:syllabifyWord("Ángelus"), {
  "Án",
  "ge",
  "lus"
})
same(L:syllabifyWord("de-scribo"), {
  "de",
  "scri",
  "bo"
})
same(L:syllabifyWord("ter-ra"), {
  "ter",
  "",
  "ra"
})
same(L:syllabifyWord("san-ctus"), {
  "san",
  "",
  "ctus"
})
same(L:syllabifyWord("aé"), {
  "aé"
})
same(L:syllabifyWord("pius"), {
  "pi",
  "us"
})
same(S:syllabifyWord("cristiano"), {
  "cris",
  "tia",
  "no"
})
same(S:syllabifyWord("ahora"), {
  "a",
  "ho",
  "ra"
})
same(S:syllabifyWord("leer"), {
  "le",
  "er"
})
same(S:syllabifyWord("queso"), {
  "que",
  "so"
})
same(S:syllabifyWord("guerra"), {
  "gue",
  "rra"
})
same(S:syllabifyWord("ciudad"), {
  "ciu",
  "dad"
})
local check
check = function(v, found, startIndex, length)
  return assert(v.found == found and v.startIndex == startIndex and v.length == length, "vowel segment " .. tostring(v.found) .. "/" .. tostring(v.startIndex) .. "/" .. tostring(v.length))
end
check(L:findVowelSegment("Christe", 0), true, 3, 1)
check(L:findVowelSegment("Kyrie", 0), true, 1, 1)
check(L:findVowelSegment("quoniam", 0), true, 2, 1)
check(L:findVowelSegment("Deus", 0), true, 1, 2)
check(L:findVowelSegment("euge", 0), true, 0, 2)
check(L:findVowelSegment("amén", 1), true, 2, 1)
check(L:findVowelSegment("quae", 0), true, 2, 2)
check(T.language.english:findVowelSegment("Christe", 0), true, 0, 7)
check(S:findVowelSegment("guerra", 0), true, 2, 1)
check(T.language.churchSlavonic:findVowelSegment("Gospodi", 0, {
  {
    index = 1,
    endIndex = 2
  }
}), true, 4, 1)
check(T.language.churchSlavonic:findVowelSegment("smrt", 0), true, 1, 1)
check(T.language.hungarian:findVowelSegment("Isten", 0), true, 0, 1)
local sw = L:syllabify("Christe eleison")
assert(#sw == 2)
same(sw[1], {
  "Chris",
  "te"
})
same(sw[2], {
  "e",
  "le",
  "i",
  "son"
})
return print("text_spec: ok")
