-- Port of addAccent.ts (40a2f01): the accented form of a vowel.

accentedVowels = {
  "Æ": "Ǽ"
  "Œ": "Œ́"
  "A": "Á"
  "E": "É"
  "I": "Í"
  "O": "Ó"
  "U": "Ú"
  "Y": "Ý"
  "æ": "ǽ"
  "œ": "œ́"
  "a": "á"
  "e": "é"
  "i": "í"
  "o": "ó"
  "u": "ú"
  "y": "ý"
}

-- AddAccent.ts:20
addAccent = (vowel) -> accentedVowels[vowel] or vowel

return { :addAccent }
