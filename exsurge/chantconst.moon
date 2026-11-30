-- The enums of Exsurge.Chant.ts (40a2f01), kept apart so that Neumes, Gabc
-- and Chant can share them without a require cycle.

-- Chant.ts:74
LiquescentType = {
  None: 0
  Large: 1
  Small: 2
  Ascending: 4
  Descending: 8
  InitioDebilis: 16
  LargeAscending: 5
  LargeDescending: 9
  SmallAscending: 6
  SmallDescending: 10
}

-- Chant.ts:94
NoteShape = {
  Default: 0
  Virga: 1
  Inclinatum: 2
  Quilisma: 3
  Stropha: 4
  Oriscus: 5
}

-- Chant.ts:108
NoteShapeModifiers = {
  None: 0
  Ascending: 1
  Descending: 2
  Cavum: 4
  Stemmed: 8
  Linea: 16
  Reverse: 32
}

return { :LiquescentType, :NoteShape, :NoteShapeModifiers }
