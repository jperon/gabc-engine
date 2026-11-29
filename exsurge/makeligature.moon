-- Port of makeLigature.ts (40a2f01).

-- makeLigature.ts:1
ligatures = {
  AE: "Æ"
  Ae: "Æ"
  ae: "æ"
  OE: "Œ"
  Oe: "Œ"
  oe: "œ"
}

-- makeLigature.ts:10
makeLigature = (vowels) -> ligatures[vowels] or vowels

return { :makeLigature }
