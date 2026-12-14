-- Port of Exsurge.Chant.Neumes.ts (40a2f01).

js = require "exsurge.js"
oop = require "exsurge.oop"
bit = require "bit"
CT = require "exsurge.chantconst"
{ :LiquescentType, :NoteShape, :NoteShapeModifiers } = CT
D = require "exsurge.drawing"
D.NoteShape = NoteShape
D.LiquescentType = LiquescentType
D.NoteShapeModifiers = NoteShapeModifiers
{ :ChantNotationElement, :GlyphCode, :InclinatumGlyphTurn, :LineaVisualizer, :MarkingPositionHint
  :NeumeBeamVisualizer, :NeumeLineVisualizer, :porrectusGlyphCode, :VirgaLineVisualizer } = D
Glyphs = require "exsurge.glyphs"
M = require "exsurge.markings"
{ :NoteBracket, :ledgerLinePosition } = M
{ :hasDrawnLedgerLine } = require "exsurge.ledgerlines"

band = bit.band

-- Neumes.ts:55
porrectusGlyph = (start_, end_) ->
  porrectusGlyphCode start_.staffPosition - end_.staffPosition,
    band(bit.bor(start_.shapeModifiers, end_.shapeModifiers), NoteShapeModifiers.Cavum) != 0

-- Neumes.ts:64
auctusHead = (note, glyph) ->
  return GlyphCode.PunctumQuadratumAscLiquescent if band(note.liquescent, LiquescentType.Ascending) != 0
  return GlyphCode.PunctumQuadratumDesLiquescent if band(note.liquescent, LiquescentType.Descending) != 0
  glyph

-- Neumes.ts:72
inclinatumGlyph = (ctxt, note) ->
  if band(note.liquescent, bit.bor(LiquescentType.Ascending, LiquescentType.Descending)) != 0
    return GlyphCode.PunctumInclinatumAuctus
  leaning = if ctxt.inclinatumLeaning then (note.leaning or note.automaticLeaning) else nil
  switch leaning
    when "ascending" then GlyphCode.PunctumInclinatumAscendens
    when "descending" then GlyphCode.PunctumInclinatumDescendens
    else GlyphCode.PunctumInclinatum

-- Neumes.ts:88
inclinatumStepAngle = math.atan 2 / 3
inclinatumLean = (6 * math.pi) / 180

-- Neumes.ts:93
inclinatumTurn = (note) -> InclinatumGlyphTurn[note.glyphVisualizer.glyphCode] or 0

-- Neumes.ts:99
inclinatumTopOffset = (ctxt, note) ->
  inclinatumTurn(note) * math.sin(inclinatumLean) * Glyphs.PunctumInclinatum.origin.y * ctxt.glyphScaling

-- Neumes.ts:106
porrectusThirdGlyph = (second, third) ->
  if band(third.liquescent, LiquescentType.Small) != 0
    GlyphCode.TerminatingAscLiquescent
  elseif band(third.liquescent, LiquescentType.Descending) != 0
    GlyphCode.PunctumQuadratumDesLiquescent
  else
    if third.staffPosition - second.staffPosition > 1 then GlyphCode.PodatusUpper else GlyphCode.PodatusUpperShort

-- Neumes.ts:120
flexusEndGlyph = (last) ->
  return GlyphCode.TerminatingDesLiquescent if band(last.liquescent, LiquescentType.Small) != 0
  return GlyphCode.PunctumQuadratumAscLiquescent if band(last.liquescent, LiquescentType.Ascending) != 0
  return GlyphCode.PunctumQuadratumDesLiquescent if band(last.liquescent, LiquescentType.Descending) != 0
  GlyphCode.PunctumQuadratum

-- Neumes.ts:128
beforeFlexusEndGlyph = (last) ->
  if band(last.liquescent, LiquescentType.Small) != 0 then GlyphCode.PunctumQuadratumDesLiquescent else GlyphCode.PunctumQuadratum

-- Neumes.ts:134
firstNoteGlyph = (first) ->
  return GlyphCode.TerminatingDesLiquescent if first.liquescent == LiquescentType.InitioDebilis
  return GlyphCode.Quilisma if first.shape == NoteShape.Quilisma
  GlyphCode.PunctumQuadratum

-- Neumes.ts:143
hasStrokeHint = (upper, lower) ->
  upper.shape == NoteShape.Default and lower.liquescent == LiquescentType.None and js.truthy(lower.shapeHint) and
    js.arr_includes(js.split16(lower.shapeHint, ","), "stroke")

-- Neumes.ts:153
punctumGlyphCode = (note) ->
  if note.liquescent != LiquescentType.None
    if note.shape == NoteShape.Inclinatum then GlyphCode.PunctumInclinatumLiquescent
    elseif note.shape == NoteShape.Oriscus then GlyphCode.OriscusLiquescent
    elseif band(note.liquescent, LiquescentType.Ascending) != 0 then GlyphCode.PunctumQuadratumAscLiquescent
    elseif band(note.liquescent, LiquescentType.Descending) != 0 then GlyphCode.PunctumQuadratumDesLiquescent
    else GlyphCode.PunctumQuadratumLiquescent
  else
    if note.shape == NoteShape.Inclinatum then GlyphCode.PunctumInclinatum
    elseif note.shape == NoteShape.Quilisma then GlyphCode.Quilisma
    else GlyphCode.PunctumQuadratum

-- Neumes.ts:1481
orisGetGlyphCode = (note, pointsToHigherNote) ->
  if band(note.shapeModifiers, NoteShapeModifiers.Ascending) != 0 then GlyphCode.OriscusAsc
  elseif band(note.shapeModifiers, NoteShapeModifiers.Descending) != 0 then GlyphCode.OriscusDes
  elseif pointsToHigherNote then GlyphCode.OriscusAsc
  else GlyphCode.OriscusDes

-- Neumes.ts:1493
orisGetLastNoteGlyphCode = (ctxt, note) ->
  staffPosition = ctxt.activeClef\pitchToStaffPosition note.pitch
  i = ctxt.currNotationIndex + 1
  while i < #ctxt.notations
    notation = ctxt.notations[i + 1]
    if notation.isNeume and not notation.hasNoWidth
      for nextNote in *notation.notes
        nextStaffPosition = ctxt.activeClef\pitchToStaffPosition nextNote.pitch
        if nextStaffPosition != staffPosition
          return orisGetGlyphCode note, nextStaffPosition > staffPosition
    i += 1
  orisGetGlyphCode note, false

-- Neumes.ts:1518
orisPointsToNextNeume = (note) ->
  not (band(note.shapeModifiers, NoteShapeModifiers.Ascending) != 0 or
    band(note.shapeModifiers, NoteShapeModifiers.Descending) != 0)

-- Neumes.ts:1148
gabcStaffPosition = (note) -> note.staffPosition - (note.staffPositionOffset or 0)

-- Neumes.ts:1153
hasEpisemaAbove = (note) ->
  for episema in *note.episemata
    return true if episema.positionHint == MarkingPositionHint.Above
  false

-- Neumes.ts:1199
fusedShift = (glyphs, index, fusedToNext) ->
  fusedToNext = false if fusedToNext == nil
  glyph = glyphs[index + 1]
  previous = glyphs[index]
  return 0 unless glyph and previous and glyph.fused
  first = glyph.notes[1]
  last = previous.notes[#previous.notes]
  nextIsFused = if index + 1 < #glyphs then glyphs[index + 2].fused else fusedToNext
  return 0 if band(last.liquescent, bit.bnot(LiquescentType.InitioDebilis)) != 0
  kind = glyph.kind
  if kind == "pes" or kind == "porrectus"
    return 0 if nextIsFused
  elseif kind == "virgaReversa"
    return 0
  return 0 if first.shape == NoteShape.Quilisma or first.quilismaQuadratum
  pkind = previous.kind
  unless pkind == "punctum" or pkind == "flexus" or pkind == "virgaReversa"
    return 0
  shift = gabcStaffPosition(first) - gabcStaffPosition(last)
  return 0 if math.abs(shift) > 5
  return 0 if shift > 0 and pkind == "virgaReversa"
  if shift < 0
    if kind == "pes"
      return shift if band(glyph.notes[2].liquescent, LiquescentType.Small) != 0 or first.shape == NoteShape.Oriscus
      return 0
    if (nextIsFused and kind == "flexus") or kind == "porrectus" or
        (pkind == "punctum" and previous.notes[1].liquescent == LiquescentType.InitioDebilis)
      return 0
  shift

-- Neumes.ts:1260
joinsPrevious = (glyphs, index, fusedToNext) ->
  shift = fusedShift glyphs, index, fusedToNext
  return true if shift > 0
  return false if shift == 0
  previous = glyphs[index]
  previous.kind != "flexus" and previous.notes[1].shape != NoteShape.Quilisma and
    not previous.notes[1].quilismaQuadratum

-- Neumes.ts:946
apostrophaGlyphCode = (note) ->
  if note.shape == NoteShape.Stropha
    if band(note.liquescent, bit.bor(LiquescentType.Ascending, LiquescentType.Descending)) != 0
      return GlyphCode.StrophaLiquescent
    return GlyphCode.Stropha
  auctusHead note, GlyphCode.PunctumQuadratum

-- Neumes.ts:173
NeumeBuilder = oop.extend nil, {
  init: (self, ctxt, neume, startingX) ->
    startingX = 0 if startingX == nil
    self.ctxt = ctxt
    self.neume = neume
    self.x = startingX
    self.lastNote = nil
    self.lineIsHanging = false
    self.minX = 0
    -- Vrai quand `lastNote` a été posé par `noteAt` dans ce neume : seules ces
    -- chaînes reçoivent une réserve latérale (pas les `advanceBy` explicites).
    self.chainedFromNoteAt = false
    -- Les neumes fusionnés soudent volontairement leurs glyphes.
    self.spacingDisabled = false
  lineFrom: (self, note) ->
    previousNotation = self.ctxt.notations[self.ctxt.currNotationIndex]
    if self.x == 0 and previousNotation and previousNotation.notes and
        previousNotation.trailingSpace == 0 and not self.neume.notes[1].fused
      self.lastNote = previousNotation.notes[#previousNotation.notes]
      self.minX = -self.ctxt.neumeLineWeight
    else
      self.lastNote = note
      self.lineIsHanging = true
    self.chainedFromNoteAt = false
    self
  -- Réserve latérale entre deux notes consécutives d'un même neume.
  -- Dérivée de l'interligne (intraNeumeSpacing, lui-même proportionnel à la
  -- largeur d'encre du punctum), avec pour plancher typographique l'épaisseur
  -- du trait de neume : deux glyphes ne peuvent pas se toucher.
  neumeSpacing: (self) ->
    math.max self.ctxt.intraNeumeSpacing, self.ctxt.neumeLineWeight * 2
  needsLineTo: (self, note, withStem) ->
    self.lastNote != nil and
      (self.ctxt.glyphMultiplier < 1 or self.lineIsHanging or
       (withStem and band(note.shapeModifiers, NoteShapeModifiers.Stemmed) != 0) or
       (self.lastNote.glyphVisualizer and self.lastNote.glyphVisualizer.align == "right") or
       math.abs(self.lastNote.staffPosition - note.staffPosition) > 1)
  addLineTo: (self, note) ->
    line = NeumeLineVisualizer.new self.ctxt, self.lastNote, note, self.lineIsHanging
    line.bounds.x = math.max self.minX, self.x - line.bounds.width
    self.neume\addVisualizer line
    line
  withSalicusStart: (self, first, second) ->
    self\noteAt first, GlyphCode.PunctumQuadratum
    self\advanceBy self.ctxt.intraNeumeSpacing if band(second.shapeModifiers, NoteShapeModifiers.Stemmed) == 0
    self\noteAt second, orisGetGlyphCode(second, true)
  noteAt: (self, note, glyph, withLineTo, withStem) ->
    withLineTo = true if withLineTo == nil
    withStem = true if withStem == nil
    error "NeumeBuilder.noteAt: note must be a valid note" unless note
    error "NeumeBuilder.noteAt: glyph must be a valid glyph code" unless glyph
    note\setGlyph self.ctxt, glyph
    noteAlignsRight = note.glyphVisualizer.align == "right"
    -- Réserve latérale entre deux notes chaînées par `noteAt` : les glyphes
    -- ne portent aucune chasse (boîtes d'encre pure), donc sans cela leurs
    -- encres se soudent (pièce 777, « cá » de multiplicábitur).
    if self.chainedFromNoteAt and self.lastNote and not noteAlignsRight and not self.spacingDisabled
      self.x += self\neumeSpacing!
    if withLineTo and self\needsLineTo(note, withStem)
      line = self\addLineTo note
      -- Le trait occupe sa propre largeur : on avance d'autant au lieu de
      -- reculer dessus, sinon le stem tombe dans l'interstice de la note
      -- voisine et la chevauche.
      self.x = line.bounds.x + line.bounds.width unless noteAlignsRight
    xOffset = 0
    if band(note.shapeModifiers, NoteShapeModifiers.Linea) != 0
      linea = LineaVisualizer.new self.ctxt, note
      self.neume\addVisualizer linea
      note.origin.x += linea.origin.x
      xOffset = linea.origin.x
    if noteAlignsRight and self.lastNote
      note.bounds.x = self.x - note.bounds.width
    else
      note.bounds.x = self.x + xOffset
      self.x += note.bounds.width + xOffset
    self.neume\addVisualizer note
    self.lastNote = note
    self.lineIsHanging = false
    self.chainedFromNoteAt = true
    self
  virgaAt: (self, note, withLineTo) ->
    withLineTo = true if withLineTo == nil
    glyph = if band(note.shapeModifiers, NoteShapeModifiers.Reverse) != 0
      auctusHead note, GlyphCode.PunctumQuadratum
    else
      GlyphCode.PunctumQuadratum
    self\noteAt note, glyph
    line = VirgaLineVisualizer.new self.ctxt, note
    self.x -= line.bounds.width
    if band(note.shapeModifiers, NoteShapeModifiers.Reverse) != 0
      line.bounds.x = 0
    else
      line.bounds.x = self.x
    self.neume\addVisualizer line
    self.lastNote = note
    self.lineIsHanging = false
    self
  oriscusAt: (self, note, glyph, withLineTo, fusedShiftArg) ->
    withLineTo = true if withLineTo == nil
    fusedShiftArg = 0 if fusedShiftArg == nil
    self\noteAt note, glyph, withLineTo
    if band(note.shapeModifiers, NoteShapeModifiers.Stemmed) != 0
      line = VirgaLineVisualizer.new self.ctxt, note, fusedShiftArg
      line.bounds.x = note.bounds.x
      self.neume\addVisualizer line
    self
  lineaAt: (self, note) ->
    note\setGlyph self.ctxt, GlyphCode.Linea
    linea = LineaVisualizer.new self.ctxt, note, true
    linea.bounds.x = self.x
    self.neume\addVisualizer linea
    note.bounds.x = linea.bounds.x + linea.origin.x
    note.bounds.y = linea.bounds.y + linea.bar.y
    note.bounds.width = linea.bounds.width - linea.origin.x * 2
    note.bounds.height = linea.bar.height
    note.origin.x = linea.origin.x + note.bounds.width / 2
    note.origin.y = note.bounds.height / 2
    self.neume\addVisualizer note
    self.x += linea.bounds.width
    self.lastNote = note
    self.lineIsHanging = false
    self
  advanceBy: (self, x) ->
    self.lastNote = nil
    self.lineIsHanging = false
    self.chainedFromNoteAt = false
    self.x += x
    self
  withLineEndingAt: (self, note) ->
    return self if self.lastNote == nil
    line = NeumeLineVisualizer.new self.ctxt, self.lastNote, note, true
    self.x -= line.bounds.width
    line.bounds.x = self.x
    self.neume\addVisualizer line
    self.lastNote = note
    self.chainedFromNoteAt = false
    self
  withPodatus: (self, lowerNote, upperNote) ->
    upperGlyph = nil
    lowerGlyph = nil
    if lowerNote.liquescent == LiquescentType.InitioDebilis
      upperGlyph = if upperNote.liquescent == LiquescentType.None then GlyphCode.PunctumQuadratum else GlyphCode.PunctumQuadratumDesLiquescent
      lowerGlyph = GlyphCode.TerminatingDesLiquescent
    elseif band(upperNote.liquescent, LiquescentType.Small) != 0
      lowerGlyph = GlyphCode.BeginningAscLiquescent
      upperGlyph = GlyphCode.TerminatingAscLiquescent
    elseif band(upperNote.liquescent, LiquescentType.Ascending) != 0
      lowerGlyph = GlyphCode.PunctumQuadratum
      upperGlyph = GlyphCode.PunctumQuadratumAscLiquescent
    elseif band(upperNote.liquescent, LiquescentType.Descending) != 0
      lowerGlyph = GlyphCode.PunctumQuadratum
      upperGlyph = GlyphCode.PunctumQuadratumDesLiquescent
    else
      diff = upperNote.staffPosition - lowerNote.staffPosition + (if self.ctxt.glyphMultiplier <= 0.85 then 1 else 0)
      lowerGlyph = if diff > 1 then GlyphCode.PodatusLower else GlyphCode.PodatusLowerShort
      upperGlyph = if diff > 1 then GlyphCode.PodatusUpper else GlyphCode.PodatusUpperShort
    lowerGlyph = GlyphCode.Quilisma if lowerNote.shape == NoteShape.Quilisma
    if lowerNote.quilismaQuadratum and band(upperNote.liquescent, LiquescentType.Small) == 0
      upperGlyph = auctusHead upperNote, GlyphCode.PunctumQuadratum
    self\noteAt(lowerNote, lowerGlyph)\noteAt upperNote, upperGlyph
    self.lastNote = nil
    self.chainedFromNoteAt = false
    self
  withPesQuassus: (self, lower, upper) ->
    self\noteAt lower, (if lower.shape == NoteShape.Oriscus then orisGetGlyphCode(lower, true) else GlyphCode.PunctumQuadratum), true, false
    if upper.staffPosition - lower.staffPosition == 1
      self\virgaAt upper
    else
      glyph = if upper.liquescent == LiquescentType.LargeDescending then GlyphCode.PunctumQuadratumDesLiquescent else GlyphCode.PunctumQuadratum
      self\noteAt(upper, glyph)\withLineEndingAt lower
    self
  withClivisUpper: (self, upper, lower, glyph) ->
    glyph = GlyphCode.PunctumQuadratum if glyph == nil
    if upper.shape == NoteShape.Oriscus
      self\oriscusAt upper, orisGetGlyphCode(upper, false), false
    else
      if lower
        self\lineFrom lower
        self.lineIsHanging = lower.staffPosition < upper.staffPosition
        if band(lower.liquescent, LiquescentType.Small) != 0
          glyph = GlyphCode.BeginningDesLiquescent
      self\noteAt upper, glyph
    self
  withClivisLower: (self, lower) ->
    lowerGlyph = nil
    if band(lower.liquescent, LiquescentType.Small) != 0
      lowerGlyph = GlyphCode.TerminatingDesLiquescent
    elseif lower.liquescent == LiquescentType.Ascending
      lowerGlyph = GlyphCode.PunctumQuadratumAscLiquescent
    elseif lower.liquescent == LiquescentType.Descending
      lowerGlyph = GlyphCode.PunctumQuadratumDesLiquescent
    else
      lowerGlyph = GlyphCode.PunctumQuadratum
    self\noteAt lower, lowerGlyph
  withClivis: (self, upper, lower) ->
    self\withClivisUpper upper, lower
    self\withClivisLower lower
    self.lastNote = nil
    self
  withInclinata: (self, notes) ->
    staffPosition = notes[1].staffPosition
    prevStaffPosition = notes[1].staffPosition
    advanceWidth = Glyphs.PunctumInclinatum.bounds.width * self.ctxt.glyphScaling
    stemNotes = {}
    beamCount = nil
    lastWithBeams = -1
    for i = 1, #notes
      note = notes[i]
      continue unless note.inclinataFlags
      beamCount = beamCount or note.inclinataFlags
      lastWithBeams = i - 1
    for i = 1, #notes
      note = notes[i]
      if band(note.liquescent, LiquescentType.Small) != 0
        note\setGlyph self.ctxt, GlyphCode.PunctumInclinatumLiquescent
      elseif band(note.liquescent, LiquescentType.Large) != 0
        note\setGlyph self.ctxt, GlyphCode.Stropha
      else
        note\setGlyph self.ctxt, inclinatumGlyph(self.ctxt, note)
      staffPosition = note.staffPosition
      multiple = math.abs prevStaffPosition - staffPosition
      if multiple == 0
        multiple = 1.1
      else
        multiple *= (if multiple >= 1 then 2 else 4) / 3
      if i > 1
        turn = (inclinatumTurn(notes[i - 1]) or inclinatumTurn(note)) * js.jssign(staffPosition - prevStaffPosition)
        if turn != 0
          multiple *= math.tan(inclinatumStepAngle + turn * inclinatumLean) / math.tan(inclinatumStepAngle)
        self.x += advanceWidth * multiple
      note.bounds.x = self.x
      self.neume\addVisualizer note
      stemNotes[#stemNotes + 1] = note if i - 1 <= lastWithBeams
      prevStaffPosition = staffPosition
    if #stemNotes > 0
      firstNote = stemNotes[1]
      lastNote = stemNotes[#stemNotes]
      stemX = (note) -> note.bounds.x + inclinatumTopOffset(self.ctxt, note)
      startCoord = { x: stemX(firstNote), staffPosition: firstNote.staffPosition + 4 }
      endCoord = { x: stemX(lastNote), staffPosition: lastNote.staffPosition + 4 }
      getStaffPositionForX = (x) ->
        if x == startCoord.x
          startCoord.staffPosition
        else
          startCoord.staffPosition + ((x - startCoord.x) / (endCoord.x - startCoord.x)) * (endCoord.staffPosition - startCoord.staffPosition)
      for note in *stemNotes
        stem = NeumeLineVisualizer.new self.ctxt, note, getStaffPositionForX(stemX(note))
        stem.bounds.x = stemX(note) + (note.bounds.width / 2) - (stem.bounds.width / 2)
        self.neume\addVisualizer stem
      while beamCount > 0
        beamCount -= 1
        beams = NeumeBeamVisualizer.new self.ctxt, startCoord.x + firstNote.bounds.width / 2,
          endCoord.x + lastNote.bounds.width / 2, startCoord.staffPosition, endCoord.staffPosition, beamCount
        self.neume\addVisualizer beams
    self
  withPorrectusSwash: (self, start_, end_) ->
    self.x = self\addLineTo(start_).bounds.x if self\needsLineTo start_, false
    start_\setGlyph self.ctxt, porrectusGlyph(start_, end_)
    start_.bounds.x = self.x
    end_\setGlyph self.ctxt, GlyphCode.None
    self.x = start_.bounds\right!
    end_.bounds.x = self.x - end_.bounds.width
    self.neume\addVisualizer start_
    self.neume\addVisualizer end_
    self.lastNote = end_
    self.lineIsHanging = false
    self
}

-- Neumes.ts:619
Neume = oop.extend ChantNotationElement, {
  className: "Neume"
  init: (self, notes) ->
    notes = {} if notes == nil
    ChantNotationElement.init self
    self.isNeume = true
    self.notes = notes
    for note in *notes
      note.neume = self
  addNote: (self, note) ->
    note.neume = self
    self.notes[#self.notes + 1] = note
  performLayout: (self, ctxt) ->
    ChantNotationElement.performLayout self, ctxt
  finishLayout: (self, ctxt) ->
    bracketWidth = self\layoutLeftBracket ctxt
    rightBracketX = self.bounds\right!
    self.ledgerLines = self\drawnLedgerLines ctxt
    self\positionMarkings!
    for note in *self.notes
      for mark in *note.episemata
        mark\performLayout ctxt
        self\addVisualizer mark
      for mark in *note.morae
        mark\performLayout ctxt
        self\addVisualizer mark
        rightBracketX = math.max rightBracketX, mark.bounds\right!
      if note.ictus
        note.ictus\performLayout ctxt
        self\addVisualizer note.ictus
      if note.accent
        note.accent\performLayout ctxt
        self\addVisualizer note.accent
      if note.choralSign
        note.choralSign\performLayout ctxt
        self\addVisualizer note.choralSign
      if note.choralNabc
        note.choralNabc\performLayout ctxt
        self\addVisualizer note.choralNabc if note.choralNabc.neumes
    self\layoutRightBracket ctxt, rightBracketX
    self.origin.x = self.notes[1].origin.x + bracketWidth
    self.origin.y = self.notes[1].origin.y
    ChantNotationElement.finishLayout self, ctxt
  layoutLeftBracket: (self, ctxt) ->
    ranges = self.notes[1].bracketRanges
    return 0 unless ranges and ranges.start
    bracket = NoteBracket.new ctxt, false, ranges.start.low, ranges.start.high
    width = bracket.bounds.width
    for vis in *self.visualizers
      vis.bounds.x += width
    self.bounds.x += width
    self\addVisualizer bracket
    width
  layoutRightBracket: (self, ctxt, x) ->
    ranges = self.notes[#self.notes].bracketRanges
    return unless ranges and ranges.end
    bracket = NoteBracket.new ctxt, true, ranges.end.low, ranges.end.high
    bracket.bounds.x = x
    self\addVisualizer bracket
  drawnLedgerLines: (self, ctxt) ->
    result = {}
    notes = self.notes or {}
    isStroke = (note) -> js.truthy(note) and js.truthy(note.glyphVisualizer) and js.truthy(note.glyphVisualizer.porrectusNoteDiff)
    isInsideStaff = (note) -> note.staffPosition > ledgerLinePosition(ctxt, false) and note.staffPosition < ledgerLinePosition(ctxt, true)
    for i = 1, #notes
      note = notes[i]
      for isAbove in *{ true, false }
        continue unless hasDrawnLedgerLine note, isAbove
        staffPosition = ledgerLinePosition ctxt, isAbove
        line = { element: note, endElem: note, staffPosition: staffPosition }
        punctumWidth = ctxt.glyphPunctumWidth * ctxt.glyphScaling
        if isStroke(note) and self\isClivisStroke(i - 1)
          line.x1 = note.bounds.x
          line.x2 = note.bounds.x + punctumWidth
        elseif isStroke(notes[i - 1]) and self\isClivisStroke(i - 2)
          line.x2 = notes[i - 1].bounds\right!
          line.x1 = line.x2 - punctumWidth
        elseif isStroke(notes[i - 1])
          upper = notes[i - 1]
          continue if not isInsideStaff(upper) or hasDrawnLedgerLine(upper, isAbove)
          line.element = upper
          line.endElem = upper
        elseif isStroke(notes[i - 2]) and not self\isClivisStroke(i - 3)
          continue if not isAbove or notes[i - 1].staffPosition >= staffPosition
        result[#result + 1] = line
    result
  isClivisStroke: (self, index) -> index == #self.notes - 2
  resetDependencies: (self) -> nil
  build: (self, ctxt) -> NeumeBuilder.new ctxt, self
  positionEpisemata: (self, note, position) ->
    for episema in *note.episemata
      episema.positionHint = position if episema.positionHint == MarkingPositionHint.Default
    note.choralSign.positionHint = position if note.choralSign
    note.choralNabc.positionHint = position if note.choralNabc
    #note.episemata
  positionEpisemataAbove: (self, note) -> self\positionEpisemata note, MarkingPositionHint.Above
  positionEpisemataBelow: (self, note) -> self\positionEpisemata note, MarkingPositionHint.Below
  positionPodatusEpisemata: (self, bottomNote, topNote) ->
    self\positionEpisemataBelow bottomNote
    self\positionEpisemataAbove topNote
    topNote.ictus.positionHint = MarkingPositionHint.Above if topNote.ictus
  positionInclinataMorae: (self, notes) ->
    sliced = {}
    if #notes >= 2
      sliced = { notes[#notes - 1], notes[#notes] }
    elseif #notes == 1
      sliced = { notes[1] }
    notes = sliced
    return if #notes < 2 or notes[2].staffPosition > notes[1].staffPosition
    bottomNote = notes[2]
    topNote = notes[1]
    if math.abs(js.jsmod(bottomNote.staffPosition, 2)) == 1 and
        topNote.staffPosition - bottomNote.staffPosition == 1 and #bottomNote.morae > 0
      mark = bottomNote.morae[#bottomNote.morae]
      mark.positionHint = MarkingPositionHint.Below if mark and mark.positionHint == MarkingPositionHint.Default
  positionPodatusMorae: (self, bottomNote, topNote) ->
    mark = nil
    if math.abs(js.jsmod(bottomNote.staffPosition, 2)) == 1
      if #bottomNote.morae == 1
        mark = bottomNote.morae[1]
      elseif #topNote.morae > 1
        mark = topNote.morae[1]
      if mark and mark.positionHint == MarkingPositionHint.Default
        mark.positionHint = MarkingPositionHint.Below
    if #bottomNote.morae > 0 and #topNote.morae == 0
      bottomNote.morae[1].ignoreBounds = true
  positionPodatusMarkings: (self, bottomNote, topNote) ->
    self\positionPodatusEpisemata bottomNote, topNote
    self\positionPodatusMorae bottomNote, topNote
  positionTorculusMarkings: (self, firstNote, secondNote, thirdNote) ->
    hasTopEpisema = self\positionClivisMarkings secondNote, thirdNote
    n = self\positionEpisemata firstNote, (if js.truthy(hasTopEpisema) then MarkingPositionHint.Above else MarkingPositionHint.Below)
    hasTopEpisema = if js.truthy(n) then hasTopEpisema else n
    hasTopEpisema
  positionClivisMorae: (self, firstNote, secondNote) ->
    morae = {}
    for m in *firstNote.morae
      morae[#morae + 1] = m
    for m in *secondNote.morae
      morae[#morae + 1] = m
    if #secondNote.morae > 0 and firstNote.staffPosition - secondNote.staffPosition == 1 and
        math.abs(js.jsmod(secondNote.staffPosition, 2)) == 1
      morae[#morae].positionHint = MarkingPositionHint.Below
  positionClivisEpisemata: (self, firstNote, secondNote) ->
    hasTopEpisema = self\positionEpisemataAbove firstNote
    self\positionEpisemata secondNote, (if js.truthy(hasTopEpisema) then MarkingPositionHint.Above else MarkingPositionHint.Below)
    hasTopEpisema
  positionClivisMarkings: (self, firstNote, secondNote) ->
    self\positionClivisMorae firstNote, secondNote
    self\positionClivisEpisemata firstNote, secondNote
  positionPorrectusMarkings: (self, firstNote, secondNote, thirdNote) ->
    self\positionClivisEpisemata firstNote, secondNote
    self\positionPodatusMarkings secondNote, thirdNote
  positionPorrectusFlexusMarkings: (self, first, second, third, fourth) ->
    hasTopEpisema = self\positionEpisemataAbove first
    r = self\positionClivisMarkings third, fourth
    hasTopEpisema = if js.truthy(r) then r else hasTopEpisema
    self\positionEpisemata second, (if js.truthy(hasTopEpisema) then MarkingPositionHint.Above else MarkingPositionHint.Below)
  positionMarkings: (self) -> nil
}

-- Neumes.ts:914
Apostropha = oop.extend Neume, {
  className: "Apostropha"
  positionMarkings: (self) ->
    positionHint = MarkingPositionHint.Above
    for episema in *self.notes[1].episemata
      if episema.positionHint == MarkingPositionHint.Default
        episema.positionHint = positionHint
      else
        positionHint = episema.positionHint
      positionHint = if positionHint == MarkingPositionHint.Above then MarkingPositionHint.Below else MarkingPositionHint.Above
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    self\build(ctxt)\noteAt self.notes[1], apostrophaGlyphCode(self.notes[1])
    self\finishLayout ctxt
}
Apostropha.getNoteGlyphCode = apostrophaGlyphCode

-- Neumes.ts:964
Bivirga = oop.extend Neume, {
  className: "Bivirga"
  positionMarkings: (self) ->
    self\positionEpisemataAbove self.notes[1]
    self\positionEpisemataAbove self.notes[2]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    self\build(ctxt)\virgaAt(self.notes[1])\advanceBy(ctxt.intraNeumeSpacing)\virgaAt self.notes[2]
    self\finishLayout ctxt
}

-- Neumes.ts:988
Trivirga = oop.extend Neume, {
  className: "Trivirga"
  positionMarkings: (self) ->
    self\positionEpisemataAbove self.notes[1]
    self\positionEpisemataAbove self.notes[2]
    self\positionEpisemataAbove self.notes[3]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    self\build(ctxt)\virgaAt(self.notes[1])\advanceBy(ctxt.intraNeumeSpacing)\virgaAt(self.notes[2])\advanceBy(ctxt.intraNeumeSpacing)\virgaAt self.notes[3]
    self\finishLayout ctxt
}

-- Neumes.ts:1012
Climacus = oop.extend Neume, {
  className: "Climacus"
  positionMarkings: (self) ->
    for note in *self.notes
      self\positionEpisemataAbove note
    self\positionInclinataMorae self.notes
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    rest = {}
    for i = 2, #self.notes
      rest[#rest + 1] = self.notes[i]
    self\build(ctxt)\virgaAt(self.notes[1])\advanceBy(ctxt.intraNeumeSpacing)\withInclinata rest
    self\finishLayout ctxt
}

-- Neumes.ts:1035
Clivis = oop.extend Neume, {
  className: "Clivis"
  positionMarkings: (self) -> self\positionClivisMarkings self.notes[1], self.notes[2]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    upper = self.notes[1]
    lower = self.notes[2]
    if hasStrokeHint upper, lower
      self\build(ctxt)\lineFrom(lower)\withPorrectusSwash upper, lower
    else
      self\build(ctxt)\withClivis upper, lower
    self\finishLayout ctxt
}

-- Neumes.ts:1059
Ancus = oop.extend Neume, {
  className: "Ancus"
  positionMarkings: (self) ->
    self\positionClivisMarkings self.notes[1], self.notes[3]
    self\positionClivisMarkings self.notes[2], self.notes[3]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    upper = self.notes[1]
    middle = self.notes[2]
    lower = self.notes[3]
    builder = self\build ctxt
    builder\withClivisUpper upper, middle
    middleGlyph = GlyphCode.PunctumQuadratum
    middleGlyph = GlyphCode.BeginningDesLiquescent if band(lower.liquescent, LiquescentType.Small) != 0
    if upper.staffPosition - middle.staffPosition > 1
      builder\withClivisUpper middle, upper, middleGlyph
    else
      builder\withClivisUpper middle, nil, middleGlyph
    builder\withClivisLower lower
    builder.lastNote = nil
    self\finishLayout ctxt
}

-- Neumes.ts:1096
Distropha = oop.extend Neume, {
  className: "Distropha"
  positionMarkings: (self) ->
    self\positionEpisemataAbove self.notes[1]
    self\positionEpisemataAbove self.notes[2]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    glyphCodes = {}
    for note in *self.notes
      glyphCodes[#glyphCodes + 1] = apostrophaGlyphCode note
    glyphAdvance = ctxt.intraNeumeSpacing
    for i = 1, math.min(2, #glyphCodes)
      if glyphCodes[i] == GlyphCode.Stropha or glyphCodes[i] == GlyphCode.StrophaLiquescent
        glyphAdvance -= ctxt.intraNeumeSpacing / 4
    self\build(ctxt)\noteAt(self.notes[1], glyphCodes[1])\advanceBy(glyphAdvance)\noteAt self.notes[2], glyphCodes[2]
    self\finishLayout ctxt
}

-- Neumes.ts:1123
FusedGlyphKind = {
  Punctum: "punctum"
  Flexus: "flexus"
  Pes: "pes"
  Porrectus: "porrectus"
  Virga: "virga"
  VirgaReversa: "virgaReversa"
}

-- Neumes.ts:1167
FusedNeume = oop.extend Neume, {
  className: "FusedNeume"
  init: (self, glyphs) ->
    glyphs = {} if glyphs == nil
    notes = {}
    for glyph in *glyphs
      for note in *glyph.notes
        notes[#notes + 1] = note
    Neume.init self, notes
    self.glyphs = glyphs
    self.fusedToNext = false
    self.fusedToPrevious = false
  isClivisStroke: (self, index) ->
    note = self.notes[index + 1]
    i = -1
    for gi = 1, #self.glyphs
      if self.glyphs[gi].notes[1] == note
        i = gi - 1
        break
    i >= 0 and self.glyphs[i + 1].kind == FusedGlyphKind.Flexus and
      fusedShift(self.glyphs, i + 1, self.fusedToNext) <= 0
  positionMarkings: (self) ->
    glyphs = self.glyphs
    for i = #glyphs, 1, -1
      gi = i - 1
      notes = glyphs[i].notes
      nxt = glyphs[i + 1]
      kind = glyphs[i].kind
      if kind == FusedGlyphKind.Punctum
        if (if gi == 0 then not self.fusedToPrevious else fusedShift(glyphs, gi, self.fusedToNext) < 0) and
            fusedShift(glyphs, gi + 1, self.fusedToNext) > 0
          self\positionEpisemata notes[1], (if hasEpisemaAbove(nxt.notes[1]) then MarkingPositionHint.Above else MarkingPositionHint.Below)
        else
          self\positionEpisemataAbove notes[1]
      elseif kind == FusedGlyphKind.Flexus
        if joinsPrevious(glyphs, gi + 1, self.fusedToNext) and hasEpisemaAbove(nxt.notes[1])
          self\positionEpisemataAbove notes[2]
        self\positionClivisMarkings notes[1], notes[2]
      elseif kind == FusedGlyphKind.Pes
        self\positionPodatusMarkings notes[1], notes[2]
      elseif kind == FusedGlyphKind.Porrectus
        self\positionPorrectusMarkings notes[1], notes[2], notes[3]
      else
        self\positionEpisemataAbove notes[1]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    builder = self\build ctxt
    builder.spacingDisabled = true
    glyphs = self.glyphs
    for i = 1, #glyphs
      gi = i - 1
      glyph = glyphs[i]
      notes = glyph.notes
      builder.lastNote = nil unless joinsPrevious(glyphs, gi, self.fusedToNext)
      kind = glyph.kind
      if kind == FusedGlyphKind.Punctum
        if notes[1].linea
          builder\lineaAt notes[1]
        elseif not glyph.fused and notes[1].shape == NoteShape.Oriscus
          builder\oriscusAt notes[1], self\getNoteGlyphCode(ctxt, notes[1]), true,
            fusedShift(glyphs, gi + 1, self.fusedToNext)
        else
          builder\noteAt notes[1], self\getNoteGlyphCode(ctxt, notes[1]), true, false
      elseif kind == FusedGlyphKind.Virga
        builder\virgaAt notes[1]
        builder.x = notes[1].bounds\right!
      elseif kind == FusedGlyphKind.VirgaReversa
        builder\noteAt notes[1], GlyphCode.PunctumQuadratum
        stem = VirgaLineVisualizer.new ctxt, notes[1], fusedShift(glyphs, gi + 1, self.fusedToNext)
        stem.bounds.x = notes[1].bounds.x
        self\addVisualizer stem
      elseif kind == FusedGlyphKind.Flexus
        self\withFlexus builder, glyph, fusedShift(glyphs, gi + 1, self.fusedToNext)
      elseif kind == FusedGlyphKind.Pes
        self\withPes builder, notes[1], notes[2]
      elseif kind == FusedGlyphKind.Porrectus
        builder\lineFrom notes[2] unless glyph.fused
        builder\withPorrectusSwash(notes[1], notes[2])\noteAt notes[3], porrectusThirdGlyph(notes[2], notes[3])
    self\finishLayout ctxt
  withFlexus: (self, builder, glyph, shiftToNext) ->
    upper = glyph.notes[1]
    lower = glyph.notes[2]
    if (shiftToNext > 0 and upper.shape != NoteShape.Oriscus) or (shiftToNext == 0 and hasStrokeHint(upper, lower))
      builder\lineFrom lower unless glyph.fused
      builder\withPorrectusSwash upper, lower
      return
    if not glyph.fused
      builder\withClivisUpper upper, lower
    elseif upper.shape == NoteShape.Oriscus
      builder\noteAt upper, orisGetGlyphCode(upper, false), true, false
    else
      builder\noteAt upper, (if band(lower.liquescent, LiquescentType.Small) != 0 then GlyphCode.BeginningDesLiquescent else GlyphCode.PunctumQuadratum)
    builder\withClivisLower lower
  withPes: (self, builder, lower, upper) ->
    if lower.shape != NoteShape.Oriscus then builder\withPodatus(lower, upper) else builder\withPesQuassus lower, upper
    builder.lastNote = nil
  getNoteGlyphCode: (self, ctxt, note) ->
    if note.shape == NoteShape.Oriscus and note.liquescent == LiquescentType.None
      position = self\nextPositionInNeume note
      return orisGetLastNoteGlyphCode(ctxt, note) if position == nil
      return orisGetGlyphCode note, position > gabcStaffPosition(note)
    punctumGlyphCode note
  nextPositionInNeume: (self, note) ->
    position = gabcStaffPosition note
    start = js.arr_indexof self.notes, note
    for i = start + 1, #self.notes - 1
      nextPosition = gabcStaffPosition self.notes[i + 1]
      return nextPosition if nextPosition != position
    nil
  resetDependencies: (self) ->
    for note in *self.notes
      if note.shape == NoteShape.Oriscus and orisPointsToNextNeume(note) and self\nextPositionInNeume(note) == nil
        self.needsLayout = true
}
FusedNeume.fusedShift = fusedShift
FusedNeume.joinsPrevious = joinsPrevious

-- Neumes.ts:1454
Oriscus = oop.extend Neume, {
  className: "Oriscus"
  positionMarkings: (self) -> self\positionEpisemataAbove self.notes[1]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    note = self.notes[1]
    glyph = nil
    if note.liquescent != LiquescentType.None
      glyph = GlyphCode.OriscusLiquescent
    else
      glyph = orisGetLastNoteGlyphCode ctxt, note
    self\build(ctxt)\oriscusAt note, glyph
    self\finishLayout ctxt
  resetDependencies: (self) ->
    self.needsLayout = true if orisPointsToNextNeume self.notes[1]
}
Oriscus.getGlyphCode = orisGetGlyphCode
Oriscus.getLastNoteGlyphCode = orisGetLastNoteGlyphCode
Oriscus.pointsToNextNeume = orisPointsToNextNeume

-- Neumes.ts:1533
PesOriscus = oop.extend Neume, {
  className: "PesOriscus"
  positionMarkings: (self) -> self\positionPodatusMarkings self.notes[1], self.notes[2]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    lower = self.notes[1]
    upper = self.notes[2]
    self\build(ctxt)\noteAt(lower, GlyphCode.PunctumQuadratum)\noteAt upper, orisGetLastNoteGlyphCode(ctxt, upper)
    self\finishLayout ctxt
  resetDependencies: (self) ->
    self.needsLayout = true if orisPointsToNextNeume self.notes[2]
}

-- Neumes.ts:1564
PesQuadratum = oop.extend Neume, {
  className: "PesQuadratum"
  positionMarkings: (self) -> self\positionPodatusMarkings self.notes[1], self.notes[2]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    lower = self.notes[1]
    upper = self.notes[2]
    if upper.liquescent != LiquescentType.None
      self\build(ctxt)\withPodatus lower, upper
    else
      glyph = if lower.liquescent == LiquescentType.InitioDebilis then GlyphCode.TerminatingDesLiquescent else GlyphCode.PunctumQuadratum
      self\build(ctxt)\noteAt(lower, glyph)\virgaAt upper
    self\finishLayout ctxt
}

-- Neumes.ts:1594
PesQuassus = oop.extend Neume, {
  className: "PesQuassus"
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    self\build(ctxt)\withPesQuassus self.notes[1], self.notes[2]
    self\finishLayout ctxt
}

-- Neumes.ts:1607
PesSubpunctis = oop.extend Neume, {
  className: "PesSubpunctis"
  positionMarkings: (self) ->
    self\positionPodatusEpisemata self.notes[1], self.notes[2]
    for i = 3, #self.notes
      self\positionEpisemataAbove self.notes[i]
    rest = {}
    for i = 2, #self.notes
      rest[#rest + 1] = self.notes[i]
    self\positionInclinataMorae rest
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    rest = {}
    for i = 3, #self.notes
      rest[#rest + 1] = self.notes[i]
    self\build(ctxt)\withPodatus(self.notes[1], self.notes[2])\advanceBy(ctxt.intraNeumeSpacing * 0.68)\withInclinata rest
    self\finishLayout ctxt
}

-- Neumes.ts:1636
Podatus = oop.extend Neume, {
  className: "Podatus"
  positionMarkings: (self) -> self\positionPodatusMarkings self.notes[1], self.notes[2]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    self\build(ctxt)\withPodatus self.notes[1], self.notes[2]
    self\finishLayout ctxt
}

-- Neumes.ts:1653
Porrectus = oop.extend Neume, {
  className: "Porrectus"
  positionMarkings: (self) -> self\positionPorrectusMarkings self.notes[1], self.notes[2], self.notes[3]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    first = self.notes[1]
    second = self.notes[2]
    third = self.notes[3]
    self\build(ctxt)\lineFrom(second)\withPorrectusSwash(first, second)\noteAt third, porrectusThirdGlyph(second, third)
    self\finishLayout ctxt
}

-- Neumes.ts:1677
PorrectusFlexus = oop.extend Neume, {
  className: "PorrectusFlexus"
  positionMarkings: (self) ->
    self\positionPorrectusFlexusMarkings self.notes[1], self.notes[2], self.notes[3], self.notes[4]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    first = self.notes[1]
    second = self.notes[2]
    third = self.notes[3]
    fourth = self.notes[4]
    self\build(ctxt)\lineFrom(second)\withPorrectusSwash(first, second)\noteAt(third, beforeFlexusEndGlyph(fourth))\noteAt fourth, flexusEndGlyph(fourth)
    self\finishLayout ctxt
}

-- Neumes.ts:1707
PunctaInclinata = oop.extend Neume, {
  className: "PunctaInclinata"
  positionMarkings: (self) -> self\positionInclinataMorae self.notes
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    self\build(ctxt)\withInclinata self.notes
    self\finishLayout ctxt
}

-- Neumes.ts:1724
Punctum = oop.extend Neume, {
  className: "Punctum"
  positionMarkings: (self) -> self\positionEpisemataAbove self.notes[1]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    note = self.notes[1]
    if note.linea
      self\build(ctxt)\lineaAt note
      self\finishLayout ctxt
      return
    self\build(ctxt)\noteAt note, punctumGlyphCode(note)
    self\finishLayout ctxt
}

-- Neumes.ts:1749
Salicus = oop.extend Neume, {
  className: "Salicus"
  positionMarkings: (self) ->
    for note in *self.notes
      self\positionEpisemataBelow note
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    first = self.notes[1]
    second = self.notes[2]
    third = self.notes[3]
    builder = self\build(ctxt)\withSalicusStart first, second
    if band(third.liquescent, LiquescentType.Small) != 0
      builder\noteAt third, GlyphCode.TerminatingAscLiquescent
    elseif third.liquescent == LiquescentType.Ascending
      builder\noteAt third, GlyphCode.PunctumQuadratumAscLiquescent
    elseif third.liquescent == LiquescentType.Descending
      builder\noteAt third, GlyphCode.PunctumQuadratumDesLiquescent
    else
      builder\virgaAt third
    self\finishLayout ctxt
}

-- Neumes.ts:1782
SalicusFlexus = oop.extend Neume, {
  className: "SalicusFlexus"
  positionMarkings: (self) ->
    hasTopEpisema = self\positionTorculusMarkings self.notes[2], self.notes[3], self.notes[4]
    self\positionEpisemata self.notes[1], (if js.truthy(hasTopEpisema) then MarkingPositionHint.Above else MarkingPositionHint.Below)
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    first = self.notes[1]
    second = self.notes[2]
    third = self.notes[3]
    fourth = self.notes[4]
    builder = self\build(ctxt)\withSalicusStart first, second
    builder\noteAt(third, beforeFlexusEndGlyph(fourth))\noteAt fourth, flexusEndGlyph(fourth)
    self\finishLayout ctxt
}

-- Neumes.ts:1816
Scandicus = oop.extend Neume, {
  className: "Scandicus"
  positionMarkings: (self) ->
    if self.notes[3].shape == NoteShape.Virga
      self\positionPodatusMarkings self.notes[1], self.notes[2]
      self\positionEpisemataAbove self.notes[3]
    else
      self\positionEpisemataBelow self.notes[1]
      self\positionPodatusMarkings self.notes[2], self.notes[3]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    first = self.notes[1]
    second = self.notes[2]
    third = self.notes[3]
    if third.shape == NoteShape.Virga
      self\build(ctxt)\withPodatus(first, second)\virgaAt third
    else
      glyph = if first.shape == NoteShape.Quilisma then GlyphCode.Quilisma else GlyphCode.PunctumQuadratum
      self\build(ctxt)\noteAt(first, glyph)\withPodatus second, third
    self\finishLayout ctxt
}

-- Neumes.ts:1857
ScandicusFlexus = oop.extend Neume, {
  className: "ScandicusFlexus"
  positionMarkings: (self) ->
    if self.notes[3].shape == NoteShape.Virga
      self\positionPodatusMarkings self.notes[1], self.notes[2]
      self\positionClivisMarkings self.notes[3], self.notes[4]
    else
      self\positionEpisemataBelow self.notes[1]
      self\positionPodatusMarkings self.notes[2], self.notes[3]
      self\positionEpisemataAbove self.notes[4]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    first = self.notes[1]
    second = self.notes[2]
    third = self.notes[3]
    fourth = self.notes[4]
    if third.shape == NoteShape.Virga
      self\build(ctxt)\withPodatus(first, second)\advanceBy(ctxt.intraNeumeSpacing)\withClivis third, fourth
    else
      fourthGlyph = GlyphCode.PunctumQuadratum
      if band(fourth.liquescent, LiquescentType.Ascending) != 0
        fourthGlyph = GlyphCode.PunctumQuadratumAscLiquescent
      elseif band(fourth.liquescent, LiquescentType.Descending) != 0
        fourthGlyph = GlyphCode.PunctumQuadratumDesLiquescent
      self\build(ctxt)\noteAt(first, GlyphCode.PunctumQuadratum)\withPodatus(second, third)\advanceBy(ctxt.intraNeumeSpacing)\noteAt fourth, fourthGlyph
    self\finishLayout ctxt
}

-- Neumes.ts:1904
Torculus = oop.extend Neume, {
  className: "Torculus"
  positionMarkings: (self) -> self\positionTorculusMarkings self.notes[1], self.notes[2], self.notes[3]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    self\build(ctxt)\noteAt(self.notes[1], firstNoteGlyph(self.notes[1]))\noteAt(self.notes[2], GlyphCode.PunctumQuadratum)\noteAt self.notes[3], flexusEndGlyph(self.notes[3])
    self\finishLayout ctxt
}

-- Neumes.ts:1928
TorculusResupinus = oop.extend Neume, {
  className: "TorculusResupinus"
  positionMarkings: (self) ->
    self\positionPorrectusMarkings self.notes[2], self.notes[3], self.notes[4]
    self\positionClivisEpisemata self.notes[2], self.notes[1]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    first = self.notes[1]
    second = self.notes[2]
    third = self.notes[3]
    fourth = self.notes[4]
    self\build(ctxt)\noteAt(first, firstNoteGlyph(first))\withPorrectusSwash(second, third)\noteAt fourth, porrectusThirdGlyph(third, fourth)
    self\finishLayout ctxt
}

-- Neumes.ts:1954
TorculusResupinusFlexus = oop.extend Neume, {
  className: "TorculusResupinusFlexus"
  positionMarkings: (self) ->
    self\positionPorrectusFlexusMarkings self.notes[2], self.notes[3], self.notes[4], self.notes[5]
    self\positionClivisEpisemata self.notes[2], self.notes[1]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    first = self.notes[1]
    second = self.notes[2]
    third = self.notes[3]
    fourth = self.notes[4]
    fifth = self.notes[5]
    self\build(ctxt)\noteAt(first, firstNoteGlyph(first))\withPorrectusSwash(second, third)\noteAt(fourth, beforeFlexusEndGlyph(fifth))\noteAt fifth, flexusEndGlyph(fifth)
    self\finishLayout ctxt
}

-- Neumes.ts:1991
Tristropha = oop.extend Neume, {
  className: "Tristropha"
  positionMarkings: (self) ->
    self\positionEpisemataAbove self.notes[1]
    self\positionEpisemataAbove self.notes[2]
    self\positionEpisemataAbove self.notes[3]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    glyphCodes = {}
    for note in *self.notes
      glyphCodes[#glyphCodes + 1] = apostrophaGlyphCode note
    glyphAdvance = if glyphCodes[1] == GlyphCode.Stropha or glyphCodes[1] == GlyphCode.StrophaLiquescent
      ctxt.intraNeumeSpacing / 2
    else
      ctxt.intraNeumeSpacing
    self\build(ctxt)\noteAt(self.notes[1], glyphCodes[1])\advanceBy(glyphAdvance)\noteAt(self.notes[2], glyphCodes[2])\advanceBy(glyphAdvance)\noteAt self.notes[3], glyphCodes[3]
    self\finishLayout ctxt
}

-- Neumes.ts:2022
Virga = oop.extend Neume, {
  className: "Virga"
  positionMarkings: (self) -> self\positionEpisemataAbove self.notes[1]
  performLayout: (self, ctxt) ->
    Neume.performLayout self, ctxt
    self\build(ctxt)\virgaAt self.notes[1]
    self\finishLayout ctxt
}

return {
  :Neume, :NeumeBuilder, :Apostropha, :Bivirga, :Trivirga, :Climacus, :Clivis, :Ancus
  :Distropha, :FusedNeume, :FusedGlyphKind, :Oriscus, :PesOriscus, :PesQuadratum
  :PesQuassus, :PesSubpunctis, :Podatus, :Porrectus, :PorrectusFlexus, :PunctaInclinata
  :Punctum, :Salicus, :SalicusFlexus, :Scandicus, :ScandicusFlexus, :Torculus
  :TorculusResupinus, :TorculusResupinusFlexus, :Tristropha, :Virga
  :gabcStaffPosition, :punctumGlyphCode, :inclinatumGlyph
}
