-- Port of Exsurge.Chant.ts (40a2f01).

js = require "exsurge.js"
oop = require "exsurge.oop"
core = require "exsurge.core"
{ :Pitch, :Rect, :Step } = core
CT = require "exsurge.chantconst"
{ :LiquescentType, :NoteShape, :NoteShapeModifiers } = CT
D = require "exsurge.drawing"
{ :ChantLayoutElement, :GlyphVisualizer, :GlyphCode, :CavumGlyphCode, :QuickSvg, :MarkingPositionHint
  :A, :put, :ordered_get, :TextTypes, :LyricType } = D
S = require "exsurge.signs"
{ :Custos, :Accidental, :InsertionCursor } = S
N = require "exsurge.neumes"
ledger = require "exsurge.ledgerlines"
{ :determineLedgerLines } = ledger
textmod = require "exsurge.text"

lazy = {}
need = (name) ->
  lazy[name] = lazy[name] or require name
  lazy[name]

-- Chant.ts:74: the enums are shared from chantconst

-- bit helpers (LuaJIT has the bit library)
bit = require "bit"
band = bit.band
bit_val = (value, mask) -> band(value, mask) != 0

-- Chant.ts:125
Note = oop.extend ChantLayoutElement, {
  init: (self, pitch) ->
    ChantLayoutElement.init self
    self.pitch = if pitch != nil then pitch else nil
    self.glyphVisualizer = nil
    self.staffPosition = 4
    self.liquescent = LiquescentType.None
    self.shape = NoteShape.Default
    self.shapeModifiers = NoteShapeModifiers.None
    self.neume = nil
    self.episemata = {}
    self.morae = {}

  -- Chant.ts:296
  setGlyph: (self, ctxt, glyphCode) ->
    if js.truthy(bit_val(self.shapeModifiers, NoteShapeModifiers.Cavum))
      glyphCode = CavumGlyphCode[glyphCode] or glyphCode
    if self.glyphVisualizer
      self.glyphVisualizer\setGlyph ctxt, glyphCode
    else
      self.glyphVisualizer = GlyphVisualizer.new ctxt, glyphCode
    self.glyphVisualizer\setStaffPosition ctxt, self.staffPosition
    self.bounds.x = self.glyphVisualizer.bounds.x
    self.bounds.y = self.glyphVisualizer.bounds.y
    self.bounds.width = self.glyphVisualizer.bounds.width
    self.bounds.height = self.glyphVisualizer.bounds.height
    self.origin.x = self.glyphVisualizer.origin.x
    self.origin.y = self.glyphVisualizer.origin.y

  shapeModifierMatches: (self, shapeModifier) ->
    if shapeModifier == NoteShapeModifiers.None
      self.shapeModifiers == NoteShapeModifiers.None
    else
      band(self.shapeModifiers, shapeModifier) != 0

  createSvgFragment: (self, ctxt) ->
    self.glyphVisualizer.bounds.x = self.bounds.x
    self.glyphVisualizer.bounds.y = self.bounds.y
    self.glyphVisualizer\createSvgFragment ctxt, self
}
Note.className = "Note"

-- Chant.ts:355
Clef = oop.extend S.ChantNotationElementBase or D.ChantNotationElement, {
  className: "Clef"
  init: (self, staffPosition, octave, defaultAccidental) ->
    D.ChantNotationElement.init self
    self.isClef = true
    self.staffPosition = staffPosition
    self.octave = octave
    self.defaultAccidental = defaultAccidental
    self.activeAccidental = defaultAccidental
    self.keepWithNext = true
  resetAccidentals: (self) -> self.activeAccidental = self.defaultAccidental
  pitchToStaffPosition: (self, pitch) -> nil
  glyphCode: (self) -> GlyphCode.None
  performLayout: (self, ctxt) ->
    ctxt.activeClef = self
    D.ChantNotationElement.performLayout self, ctxt
    glyph = GlyphVisualizer.new ctxt, self\glyphCode!
    glyph\setStaffPosition ctxt, self.staffPosition
    self\addVisualizer glyph
    self\finishLayout ctxt
  pitchAt: (self, step, octaveOffset, staffPosition) ->
    if self.activeAccidental and self.activeAccidental.staffPosition == staffPosition
      step += self.activeAccidental.accidentalType
    Pitch.new step, self.octave + octaveOffset
  finishLayout: (self, ctxt) ->
    if self.defaultAccidental
      accidentalGlyph = self.defaultAccidental\createGlyphVisualizer ctxt
      accidentalGlyph.bounds.x += self.visualizers[1].bounds\right! + ctxt.intraNeumeSpacing
      self\addVisualizer accidentalGlyph
    self\addSecondClef ctxt if self.secondClef
    D.ChantNotationElement.finishLayout self, ctxt
  hide: (self, ctxt) ->
    self.visualizers = {}
    self.bounds.width = 0 if ctxt.clefVisibility == "invisible"
  addSecondClef: (self, ctxt) ->
    secondClef = self.secondClef
    secondClef\performLayout ctxt
    ctxt.activeClef = self
    x = if math.abs(secondClef.staffPosition - self.staffPosition) > 2 then 0 else self.bounds\right! + ctxt.intraNeumeSpacing
    for visualizer in *secondClef.visualizers
      visualizer.bounds.x += x
      self\addVisualizer visualizer
  clone: (self) ->
    return self.model\clone! if self.model
    clone = getmetatable(self).new self.staffPosition, self.octave, self.defaultAccidental
    clone.small = self.small
    clone.sans = self.sans
    clone.secondClef = self.secondClef and self.secondClef\clone!
    clone.sourceGabc = self.sourceGabc
    clone.sourceIndex = self.sourceIndex
    clone.elementIndex = self.elementIndex
    clone.model = self
    clone
}

-- Chant.ts:489
DiatonicClef = oop.extend Clef, {
  init: (self, staffPosition, octave, defaultAccidental) ->
    Clef.init self, staffPosition, octave, defaultAccidental
    self.leadingSpace = 0
  pitchToStaffPosition: (self, pitch) ->
    (pitch.octave - self.octave) * 7 + self.staffPosition +
      Pitch.stepToStaffOffset(pitch.step) - Pitch.stepToStaffOffset(self.clefStep)
  staffPositionToPitch: (self, staffPosition) ->
    offset = staffPosition - self.staffPosition + Pitch.stepToStaffOffset(self.clefStep)
    self\pitchAt Pitch.staffOffsetToStep(offset), math.floor(offset / 7), staffPosition
}

-- Chant.ts:515
DoClef = oop.extend DiatonicClef, {
  className: "DoClef"
  clefStep: Step.Do
  glyphCode: (self) -> GlyphCode.DoClef
}
__defaultDoClef = DoClef.new 7, 2
Clef.default = -> __defaultDoClef

-- Chant.ts:527
FaClef = oop.extend DiatonicClef, {
  className: "FaClef"
  clefStep: Step.Fa
  glyphCode: (self) -> GlyphCode.FaClef
}

-- Chant.ts:540
clefType = (clef) ->
  return nil unless clef
  if js.isa clef, DoClef then "c" elseif js.isa clef, FaClef then "f" else nil

-- Chant.ts:542
TrebleClef = oop.extend DiatonicClef, {
  className: "TrebleClef"
  init: (self, staffPosition, octave, defaultAccidental, small) ->
    small = false if small == nil
    DiatonicClef.init self, staffPosition, octave, defaultAccidental
    self.small = small
  clefStep: Step.So
  glyphCode: (self) -> if self.small then GlyphCode.TrebleClefSmall else GlyphCode.TrebleClef
}

-- Chant.ts:563
ChiRhoClef = oop.extend Clef, {
  className: "ChiRhoClef"
  init: (self, staffPosition, octave, defaultAccidental, sans) ->
    sans = false if sans == nil
    Clef.init self, staffPosition, octave, defaultAccidental
    self.leadingSpace = 0
    self.sans = sans
  pitchToStaffPosition: (self, pitch) ->
    halfSteps = (pitch.octave - self.octave) * 12 + pitch.step
    self.staffPosition + (halfSteps * 2) / 3
  staffPositionToPitch: (self, staffPosition) ->
    halfSteps = math.ceil(((staffPosition - self.staffPosition) * 3) / 2 - 0.5)
    octaveOffset = math.floor halfSteps / 12
    self\pitchAt halfSteps - octaveOffset * 12, octaveOffset, staffPosition
  glyphCode: (self) -> if self.sans then GlyphCode.ChiRhoClefSans else GlyphCode.ChiRhoClef
}

-- Chant.ts:603
TextOnly = oop.extend D.ChantNotationElement, {
  className: "TextOnly"
  init: (self, sourceIndex, sourceLength) ->
    D.ChantNotationElement.init self
    self.sourceIndex = sourceIndex
    self.sourceLength = sourceLength
    self.sourceGabc = ""
    self.trailingSpace = 0
  performLayout: (self, ctxt) ->
    D.ChantNotationElement.performLayout self, ctxt
    self\addVisualizer GlyphVisualizer.new(ctxt, GlyphCode.None)
    self.origin.x = 0
    self.origin.y = -ctxt.staffInterval
    self\finishLayout ctxt
}

-- Chant.ts:632
ChantLineBreak = oop.extend D.ChantNotationElement, {
  className: "ChantLineBreak"
  init: (self, justify, custos) ->
    custos = "auto" if custos == nil
    D.ChantNotationElement.init self
    self.calculatedTrailingSpace = 0
    self.layoutTrailingSpace = 0
    self.trailingSpace = 0
    self.justify = justify
    self.custos = custos
  performLayout: (self, ctxt) ->
    self.layoutId = D.newLayoutId!
    self.bounds = Rect.new 0, 0, 0, 0
    self.needsLayout = false
  clone: (self) ->
    lb = getmetatable(self).new!
    lb.justify = self.justify
    lb.custos = self.custos
    lb
}

-- Chant.ts:695
ChantMapping = oop.extend nil, {
  init: (self, source, notations, sourceIndex) ->
    self.source = source
    self.notations = notations
    self.sourceIndex = sourceIndex
}

-- Chant.ts:774
dropCapLineCount = (ctxt) ->
  lines = math.floor ctxt.dropCapLines
  if lines >= 0 and lines < math.huge then lines else 1

-- Chant.ts:781
dropCapPlacement = (ctxt) ->
  position = ctxt.dropCapPosition
  anchor = ctxt.dropCapAnchor
  {
    position: (if position == "firsttop" or position == "firstbaseline" or position == "lastbottom" then position else "lastbaseline")
    anchor: (if anchor == "top" or anchor == "bottom" then anchor else "baseline")
  }

-- Veuve finale : le dernier système réduit à un reliquat (une note, un mot
-- bref) est inesthétique. `lineContentMetrics` mesure le reliquat sans les
-- barres ni le custos (la barre finale est poussée au bord droit quand le
-- système est justifié) ; `isWidowLine` le compare aux seuils du contexte.
lineContentMetrics = (score, line) ->
  notations = score.notations
  neumes = 0
  right = line.staffLeft
  last = line.notationsStartIndex + line.numNotationsOnLine - 1
  for k = line.notationsStartIndex, last
    notation = notations[k + 1]
    continue unless notation
    if notation.isNeume and notation.notes and #notation.notes > 0
      neumes += 1
    unless notation.isDivider or notation.isClef or js.isa(notation, Custos)
      right = math.max right, notation.bounds\right!
      for lyric in *notation.lyrics
        right = math.max right, lyric\getRight!
  { :neumes, width: right - line.staffLeft }

isWidowLine = (ctxt, score, line) ->
  return false unless line
  return false unless line.notationsStartIndex + line.numNotationsOnLine >= #score.notations
  metrics = lineContentMetrics score, line
  return true if ctxt.widowNeumes and metrics.neumes <= ctxt.widowNeumes
  span = line.staffRight - line.staffLeft
  if ctxt.widowWidth and span > 0 and span < math.huge and
      metrics.width <= ctxt.widowWidth * span
    return true
  false

-- État du contexte au début d'une ligne, pour refaire la fin du score sans
-- fausser la clé courante. Une fin qui traverse un objet ouvert (barre de
-- respiration, coulé, ligne supplémentaire) n'est jamais refaite : ces objets
-- gardent des références mutables que la reconstruction perdrait.
lineStartState = (ctxt) ->
  open = ctxt.lastStartBrace != nil or
    (ctxt.openSlurs != nil and next(ctxt.openSlurs) != nil) or
    (ctxt.openLedgerLines != nil and next(ctxt.openLedgerLines) != nil)
  { activeClef: ctxt.activeClef, currNotationIndex: ctxt.currNotationIndex, :open }

restoreLineStart = (ctxt, state) ->
  ctxt.activeClef = state.activeClef
  ctxt.currNotationIndex = state.currNotationIndex
  ctxt.lastStartBrace = nil
  ctxt.openSlurs = nil
  ctxt.openLedgerLines = nil

-- Chant.ts:835
ChantScore = oop.extend nil, {
  init: (self, ctxt, mappings, useDropCap) ->
    mappings = {} if mappings == nil
    self.mappings = mappings
    self.lines = {}
    -- Cache de disposition des lignes, valable pour ce score seulement : il
    -- ne sert qu'à réutiliser des lignes À L'INTÉRIEUR d'un même rendu. Le
    -- garder au niveau du module retenait chaque ChantLine rendue et tout son
    -- graphe (notes, notations, paroles) après le rendu.
    self.lineLayoutInputs = {}
    self.notes = {}
    self.staffLineCount = 4
    self.language = nil
    self.titles = need("exsurge.titles").Titles.new(ctxt, self) if ctxt
    self.startingClef = nil
    self.useDropCap = useDropCap
    self.dropCap = nil
    self.dropCapRelayouts = 0
    self.annotation = nil
    self.annotationScale = (ctxt and ctxt.annotationScale) or 1
    self.compiled = false
    self.autoColoring = true
    self.needsLayout = true
    self.extendLastSystemStaffLines = true
    self.bounds = Rect.new!
    self.pages = { self }
    self.firstPageEmpty = false
    if ctxt
      self\updateNotations ctxt

  -- Chant.ts:1000
  copyLines: (self, startLine, endLine) ->
    result = getmetatable(self).new!
    result.lines = {}
    for i = startLine + 1, endLine
      result.lines[#result.lines + 1] = self.lines[i]
    result.bounds = self.bounds\clone!
    lastLine = result.lines[#result.lines]
    result.bounds.height = lastLine.bounds\bottom! - lastLine.origin.y
    if startLine == 0
      result.titles = self.titles
      result.dropCap = self.dropCap
      result.annotation = self.annotation
      dropCap = self.dropCap
      if dropCap and endLine <= self\lastLineBesideDropCap!
        result.bounds.height = math.max result.bounds.height,
          result.lines[1].bounds.y + dropCap.bounds.y - dropCap.origin.y + dropCap.bounds.height
    result

  -- Chant.ts:1021
  updateSelection: (self, selection) ->
    self.selection = selection
    elementSelection = (selection and selection.element) or { indices: {} }
    selectedIndices = elementSelection.indices
    selectedSet = {}
    for index in *selectedIndices
      selectedSet[index] = true
    insertion = elementSelection.insertion
    if not insertion and #selectedIndices == 1 and js.isa(self.notes[selectedIndices[1] + 1], TextOnly)
      insertion = { afterElementIndex: selectedIndices[1] }
    for i = 1, #self.notes
      self.notes[i].selected = selectedSet[i - 1] == true
    (self.startingClef.model or self.startingClef).selected = selectedSet[-1] == true
    for line in *self.lines
      line.insertionCursor = nil
    self.insertionElement = nil
    insertionLine = nil
    if insertion
      if type(insertion.chantLine) == "number"
        insertionLine = self.lines[insertion.chantLine + 1]
        self.insertionElement = insertionLine.startingClef
        insertionLine.insertionCursor = InsertionCursor.new!
      elseif type(insertion.afterElementIndex) == "number"
        self.insertionElement = self.notes[insertion.afterElementIndex + 1]
        if not self.insertionElement
          insertionLine = self.lines[1]
          self.insertionElement = insertionLine.startingClef
        elseif self.insertionElement.neume
          self.insertionElement = self.insertionElement.neume
        unless insertionLine
          insertionLine = self.insertionElement.line or self.lines[#self.lines]
          index = self.insertionElement.notationIndex
          if index != nil and index < insertionLine.notationsStartIndex
            self.insertionElement = insertionLine.startingClef
        insertionLine.insertionCursor = InsertionCursor.new!

  -- Chant.ts:1078
  updateNotations: (self, ctxt) ->
    self.notations = {}
    self.notes = {}
    self.hasLyrics = false
    self.hasAboveLinesText = false
    self.hasTranslations = false
    elementSelection = (self.selection and self.selection.element) or { indices: {} }
    selectedSet = {}
    for index in *elementSelection.indices
      selectedSet[index] = true
    nonNoteElementCount = 0
    self.startingClef = nil
    for mapping in *self.mappings
      for notation in *mapping.notations
        notation.score = self
        notation.mapping = mapping
        unless self.startingClef
          if notation.isNeume
            self.startingClef = Clef.default!
          elseif notation.isClef
            self.startingClef = notation
            continue
        self.notations[#self.notations + 1] = notation
        notation.notationIndex = #self.notations - 1
        self.hasLyrics = true if not self.hasLyrics and notation\hasLyrics!
        self\updateLanguage notation
        self.hasAboveLinesText = true if not self.hasAboveLinesText and notation.alText
        self.hasTranslations = true if not self.hasTranslations and notation.translationText
        elements = notation.notes or { notation }
        for element in *elements
          self.notes[#self.notes + 1] = element
          elementIndex = #self.notes - 1
          element.elementIndex = elementIndex
          if js.isa element, Note
            element.noteIndex = elementIndex - nonNoteElementCount
          else
            nonNoteElementCount += 1
          element.selected = selectedSet[elementIndex] == true
    self.startingClef = Clef.default! unless self.startingClef
    self.startingClef.elementIndex = -1
    self\updateVerseNumbers!
    if self.useDropCap or self.dropCap
      self\recreateDropCap ctxt
    else
      self\updateFirstWordStyles ctxt
    self.needsLayout = true

  -- Chant.ts:1157
  updateVerseNumbers: (self) ->
    inEffect = {}
    for notation in *self.notations
      for lyricIndex = 1, #notation.lyrics
        lyric = notation.lyrics[lyricIndex]
        if lyric.verseNumber or lyric.endsVerseNumbers
          inEffect[lyricIndex] = lyric.verseNumber
        elseif lyric.verseNumberInEffect != inEffect[lyricIndex]
          lyric.verseNumberInEffect = inEffect[lyricIndex]
          lyric.verseNumberCopy = nil

  -- Chant.ts:1173
  updateLanguage: (self, notation) ->
    return unless self.language
    for lyric in *notation.lyrics
      if lyric and lyric.language != self.language
        lyric.language = self.language
        notation.needsLayout = true

  -- Chant.ts:1183
  recreateDropCap: (self, ctxt) ->
    self.dropCap = nil
    useDropCap = self.useDropCap and dropCapLineCount(ctxt) != 0
    first = nil
    for notation in *self.notations
      if notation\hasLyrics! and notation.lyrics[1] != nil and notation.lyrics[1].spans and #notation.lyrics[1].spans > 0
        first = notation
        break
    for notation in *self.notations
      lyrics = notation.lyrics[1]
      if notation == first
        hadDropCap = lyrics.dropCap
        if not useDropCap or not hadDropCap
          lyrics\setFirstWordStyles ctxt, nil
        if useDropCap
          self.dropCap = lyrics\generateDropCap ctxt
        else
          lyrics\removeDropCap ctxt
        if not useDropCap or not hadDropCap or lyrics.dropCap != hadDropCap
          notation.needsLayout = true
      elseif lyrics and lyrics.dropCap
        lyrics\removeDropCap ctxt
        notation.needsLayout = true
    self\updateFirstWordStyles ctxt

  -- Chant.ts:1229
  updateBrackets: (self) ->
    ranges = {}
    start = nil
    range = nil
    hadRanges = false
    for notation in *self.notations
      for note in *(notation.notes or {})
        hadRanges = true if note.bracketRanges
        if note.bracketStart and not start
          start = note
          range = { low: note.staffPosition, high: note.staffPosition }
        continue unless start
        range.low = math.min range.low, note.staffPosition
        range.high = math.max range.high, note.staffPosition
        if note.bracketEnd
          entry = ranges[start] or {}
          entry.start = range
          ranges[start] = entry
          entry = ranges[note] or {}
          entry.end = range
          ranges[note] = entry
          start = nil
    return if next(ranges) == nil and not hadRanges
    sameRange = (a, b) ->
      a == b or (js.truthy(a) and js.truthy(b) and a.low == b.low and a.high == b.high)
    none = {}
    for notation in *self.notations
      for note in *(notation.notes or {})
        before = note.bracketRanges or none
        after = ranges[note] or none
        continue if sameRange(before.start, after.start) and sameRange(before.end, after.end)
        note.bracketRanges = ranges[note]
        notation.needsLayout = true

  -- Chant.ts:1275
  updateFirstWordStyles: (self, ctxt) ->
    lyrics = {}
    for notation in *self.notations
      lyric = if notation\hasLyrics! then notation.lyrics[1] else nil
      continue if not lyric or not lyric.spans or #lyric.spans == 0
      lyrics[#lyrics + 1] = lyric
      if lyric.lyricType != LyricType.BeginningSyllable and lyric.lyricType != LyricType.MiddleSyllable
        break
    for lyric in *(self.firstWordLyrics or {})
      if not js.arr_includes(lyrics, lyric) and lyric\setFirstWordStyles(ctxt, nil)
        lyric.notation.needsLayout = true
    for i = 1, #lyrics
      if lyrics[i]\setFirstWordStyles(ctxt, (if i == 1 then "syllable" else "word"))
        lyrics[i].notation.needsLayout = true
    self.firstWordLyrics = lyrics

  -- Chant.ts:1303
  initializeLayout: (self, ctxt) ->
    ctxt.activeClef = self.startingClef
    ctxt.notations = self.notations
    ctxt.currNotationIndex = 0
    ctxt.staffLineCount = self.staffLineCount
    self\updateBrackets!
    determineLedgerLines ctxt, self.notations
    self.dropCap\measureAtSize(ctxt) if self.dropCap
    self.annotation\recalculateMetrics(ctxt) if self.annotation

  -- Chant.ts:1320
  performLayout: (self, ctxt, force) ->
    return if not force and self.needsLayout == false
    ctxt\noticeFontChanges!
    ctxt\updateHyphenWidth!
    self\initializeLayout ctxt
    for i = 0, #self.notations - 1
      notation = self.notations[i + 1]
      if force or notation.needsLayout
        ctxt.currNotationIndex = i
        notation\performLayout ctxt
      elseif notation.isClef
        ctxt.activeClef = notation
    self.needsLayout = false

  performLayoutAsync: (self, ctxt, finishedCallback) ->
    self\performLayout ctxt
    finishedCallback self if finishedCallback

  -- Chant.ts:1373
  waitForLyricFont: (self, ctxt, ready) -> ready!

  -- Chant.ts:1493
  linesBesideDropCap: (self) -> if self.dropCap then (self.dropCap.linesBeside or 1) else 0

  -- Chant.ts:1501
  lastLineBesideDropCap: (self) ->
    math.max 0, math.min(self\linesBesideDropCap!, #self.lines) - 1

  -- Chant.ts:1506
  staffTop: (self, ctxt) -> ctxt\calculateHeightFromStaffPosition self.staffLineCount * 2 - 1

  -- Chant.ts:1522
  lineExtent: (self, ctxt, lineIndex, width) ->
    left = 0
    textLeft = 0
    if lineIndex == 0 or lineIndex < self\linesBesideDropCap!
      if self.dropCap
        left = self.dropCap\indentForLine lineIndex
      if self.annotation and (not ctxt.mergeAnnotationWithTextLeft or self.dropCap)
        -- L'annotation est centrée sur staffLeft / 2 (chantline.moon) et le
        -- rendu du livre honore text-anchor : une largeur suffit à la
        -- contenir, mais elle touche alors la portée quand la lettrine est
        -- étroite. 1,1 garde 5 % de marge de chaque côté sans changer la
        -- pagination de l'extrait (1,15 en coûte deux pages).
        left = math.max left, self.annotation.bounds.width * 1.1 + self.annotation.padding * 2
      textLeft = left if self.dropCap and
        (self.dropCap.textBesideDropCap or not self\dropCapOnFirstLine(ctxt))
    { left: left, right: (if width > 0 then width else math.huge), textLeft: textLeft }

  -- Chant.ts:1542
  dropCapOnFirstLine: (self, ctxt) ->
    placement = dropCapPlacement ctxt
    self\linesBesideDropCap! == 1 and placement.anchor == "baseline" and
      (placement.position == "lastbaseline" or placement.position == "firstbaseline")

  -- Chant.ts:1559
  annotationTop: (self, ctxt, dropCapBaseline, centered) ->
    staffTop = self\staffTop ctxt
    lowest = dropCapBaseline - self.annotation.bounds.height - self.annotation.padding - self.dropCap.origin.y
    if lowest < staffTop then lowest elseif centered then (staffTop + lowest) / 2 else staffTop

  -- Chant.ts:1572
  startDropCapLayout: (self, ctxt) ->
    dropCap = self.dropCap
    return if not dropCap or self.dropCapRelayouts != 0
    dropCap.linesBeside = dropCap\linesBesideCount ctxt
    dropCap\measureAtSize ctxt if dropCap.sizeForLines

  -- Chant.ts:1589
  fitDropCap: (self, ctxt) ->
    dropCap = self.dropCap
    placement = dropCapPlacement ctxt
    relayouts = self.dropCapRelayouts
    self.dropCapRelayouts = 0
    if not dropCap or (self\linesBesideDropCap! < 2 and not dropCap.fitToOneLine) or
        not ctxt\hasDefaultDropCapSize! or
        not ((placement.position == "lastbaseline" and placement.anchor == "baseline") or
             (placement.position == "firsttop" and placement.anchor == "top"))
      return false
    dropCap\fitBoundsToLetter ctxt
    first = self.lines[1]
    last = self.lines[self\lastLineBesideDropCap! + 1]
    size = dropCap.sizeForLines
    reach = last.bounds.y - first.bounds.y + last.lyricLineBaseline - self\staffTop(ctxt)
    fitted = (dropCap.fontSize(ctxt) * reach) / dropCap.origin.y
    return false unless fitted > 0
    dropCap\measureAtSize ctxt, fitted
    widening = self\lineExtent(ctxt, 0, 0).left - first.staffLeft
    if math.abs(widening) >= 0.5 and relayouts < 2
      self.dropCapRelayouts = relayouts + 1
      return true
    dropCap\measureAtSize(ctxt, size) if widening >= 0.5
    false

  -- Chant.ts:1634
  placeDropCap: (self, ctxt) ->
    dropCap = self.dropCap
    lines = self.lines
    return 0 if not dropCap or self\dropCapOnFirstLine(ctxt)
    dropCap\fitBoundsToLetter ctxt
    lastIndex = self\lastLineBesideDropCap!
    first = lines[1]
    last = lines[lastIndex + 1]
    lastY = last.bounds.y - first.bounds.y
    placement = dropCapPlacement ctxt
    y = 0
    if placement.position == "firsttop"
      y = self\staffTop ctxt
    elseif placement.position == "firstbaseline"
      y = first.lyricLineBaseline
    elseif placement.position == "lastbottom"
      y = lastY + last.notationBounds\bottom!
    else
      y = lastY + last.lyricLineBaseline
    if placement.anchor == "top"
      y += dropCap.origin.y
    elseif placement.anchor == "bottom"
      y -= dropCap.bounds.height - dropCap.origin.y
    dropCap.bounds.x = dropCap\placementX first.staffLeft
    dropCap.bounds.y = y
    top = y - dropCap.origin.y
    bottom = top + dropCap.bounds.height
    if self.annotation
      annotationTop = self\annotationTop ctxt, y, false
      self.annotation.bounds.y = annotationTop + self.annotation.origin.y
      top = math.min top, annotationTop
    above = first\reach(top, -math.huge).above
    below = last\reach(math.huge, bottom - lastY).below
    for i = 1, #lines
      lines[i].bounds.y += above + (if i - 1 > lastIndex then below else 0)
    above + below

  -- Chant.ts:1676
  layoutChantLines: (self, ctxt, width, finishedCallback) ->
    lastLines = self.lines
    self.lines = {}
    if ctxt.hyphenateWithinSyllables
      for notation in *self.notations
        for lyric in *notation.lyrics or {}
          lyric\revertHyphenSplit ctxt if lyric.intraSyllableSplit
    self.keptInAreas = nil
    ctxt\noticeFontChanges!
    self\startDropCapLayout ctxt
    if ctxt.mergeAnnotationWithTextLeft and self.annotation and not self.dropCap
      annotation = self.annotation
      annotationSpans = {}
      if annotation.annotations
        for a in *annotation.annotations
          annotationSpans[#annotationSpans + 1] = a.spans
      else
        annotationSpans[1] = annotation.spans
      self.overrideTextLeft = D.TextLeftRight.new ctxt, "", "textLeft"
      if ctxt.mapAnnotationSpansToTextLeft
        mapped = {}
        for spans in *annotationSpans
          mapped[#mapped + 1] = ctxt.mapAnnotationSpansToTextLeft spans
        annotationSpans = mapped
      merged = { unpack annotationSpans }
      merged[#merged + 1] = self.titles.textLeft and self.titles.textLeft.spans
      self.overrideTextLeft.spans = ctxt.mergeAnnotationWithTextLeft unpack(merged)
    else
      self.overrideTextLeft = nil
    y = if width > 0 then self.titles\layoutTitles(ctxt, width) else 0
    titlesY = y
    currIndex = 0
    ctxt.activeClef = self.startingClef
    ctxt.lastStartBrace = nil
    ctxt.openSlurs = nil
    ctxt.openLedgerLines = nil
    spaceBetweenSystems = ctxt.staffInterval * ctxt.spaceBetweenSystems
    -- État du contexte au début de chaque ligne construite, pour pouvoir
    -- refaire la fin du score lors de l'évitement de la veuve finale.
    self.lineStartStates = {}
    lineBreaker = nil
    if ctxt.lineBreaking == "optimal" and width > 0
      lineBreaker = need("exsurge.linebreaking").LineBreaker.new self, ctxt, width
    lineBreaker\plannedEnd 0, 0 if lineBreaker
    settings = self\lineLayoutSettings ctxt, width, js.truthy(lineBreaker)
    reusable = self\reusableLines ctxt, width, lastLines, settings, lineBreaker
    while true
      lineStart = lineStartState ctxt
      line = nil
      if #self.lines < reusable
        line = lastLines[#self.lines + 1]
        self\reuseLine ctxt, line
      else
        line = need("exsurge.chantline").ChantLine.new self
        startIndex = currIndex
        clef = ctxt.activeClef
        extent = self\lineExtent ctxt, #self.lines, width
        line.plannedEnd = lineBreaker\plannedEnd(#self.lines, currIndex) if lineBreaker
        line\buildFromChantNotationIndex ctxt, currIndex, width
        line\performLayout ctxt
        -- Astérisque impossible à loger sans écraser deux mots : le mot
        -- précédent ouvre le système suivant (une barre ne commence jamais un
        -- système) plutôt que de graver une ligne sous les minima. Une seule
        -- reprise suffit : la ligne raccourcie s'arrête avant le mot, donc
        -- l'astérisque n'est plus en sa fin. En optimal, le plannedEnd suivant
        -- est redemandé avec ce nouveau départ (plannedEnds est indexé par
        -- lineIndex:start), donc la fin de ligne est replanifiée.
        if line.reflowBefore and line.reflowBefore > startIndex + 1
          target = line.reflowBefore
          restoreLineStart ctxt, lineStart
          line = need("exsurge.chantline").ChantLine.new self
          line.plannedEnd = target - 1
          line\buildFromChantNotationIndex ctxt, startIndex, width
          line\performLayout ctxt
          line.reflowed = true
        self\recordLineLayout ctxt, line, startIndex, clef, extent if settings
      currIndex = line.notationsStartIndex + line.numNotationsOnLine
      line.elementIndex = #self.lines
      self.lines[#self.lines + 1] = line
      self.lineStartStates[#self.lines] = lineStart
      line.bounds.y = -line.notationBounds.y + y
      y += line.bounds.height + spaceBetweenSystems
      break if currIndex >= #self.notations
    -- Dernier système réduit à un reliquat : le ramener sur le précédent
    -- (compression) ou rééquilibrer la fin. Les lignes remplacées changent de
    -- hauteur : on replace les systèmes à partir du titre.
    if self\adjustFinalWidow ctxt, width
      y = titlesY
      for line in *self.lines
        line.bounds.y = -line.notationBounds.y + y
        y += line.bounds.height + spaceBetweenSystems
    self.linesLaidOutWith = settings
    if self\fitDropCap ctxt
      self\layoutChantLines ctxt, width, finishedCallback
      return
    y += self\placeDropCap ctxt
    firstLine = self.lines[1]
    self.bounds.x = 0
    self.bounds.y = 0
    widths = {}
    for line in *self.lines
      widths[#widths + 1] = line.bounds.width
    self.bounds.width = js.jsmax unpack(widths)
    self.bounds.height = y - spaceBetweenSystems
    self.pages = { self }
    self.firstPageEmpty = false
    ys = {}
    for line in *self.lines
      ys[#ys + 1] = line.bounds.y
    self.laidOutLines = { lines: self.lines, ys: ys }
    self\updateSelection self.selection if self.selection
    finishedCallback self if finishedCallback

  -- Reconstruit la fin du score depuis `start` ; la première ligne s'arrête à
  -- `plannedEnd` si fourni, et `oneLine` n'en reconstruit qu'une. `tolerance`
  -- remplace condensingTolerance pendant la construction (compression de la
  -- veuve).
  rebuildTail: (self, ctxt, width, start, plannedEnd, tolerance, oneLine) ->
    if ctxt.hyphenateWithinSyllables
      for i = start + 2, #self.notations
        notation = self.notations[i]
        for lyric in *notation.lyrics or {}
          lyric\revertHyphenSplit ctxt if lyric.intraSyllableSplit
    saved = ctxt.condensingTolerance
    if tolerance
      ctxt.condensingTolerance = tolerance
    first = true
    guard = 0
    while start < #self.notations and guard < 10000
      guard += 1
      line = need("exsurge.chantline").ChantLine.new self
      line.plannedEnd = plannedEnd if first and plannedEnd
      line\buildFromChantNotationIndex ctxt, start, width
      line\performLayout ctxt
      line.elementIndex = #self.lines
      self.lines[#self.lines + 1] = line
      start = line.notationsStartIndex + line.numNotationsOnLine
      first = false
      break if oneLine
    ctxt.condensingTolerance = saved

  -- Évite un dernier système réduit à un reliquat. 1) Compression : tout le
  -- reliquat tient sur le système précédent, espacement horizontal comprimé
  -- jusqu'à widowMaxCompression par espace. 2) Rééquilibrage : à défaut, la
  -- fin du système précédent est reportée sur le dernier pour qu'il ne soit
  -- plus un reliquat. Renvoie true si la découpe a changé.
  adjustFinalWidow: (self, ctxt, width) ->
    return false unless ctxt.avoidFinalWidow and width > 0 and width < math.huge and #self.lines >= 2
    return false unless isWidowLine ctxt, self, self.lines[#self.lines]
    prevIndex = #self.lines - 1
    prev = self.lines[prevIndex]
    -- Un saut de ligne explicite (z, Z) avant le reliquat est voulu : on ne
    -- défait pas la découpe de l'auteur.
    prevEnd = prev.notationsStartIndex + prev.numNotationsOnLine - 1
    boundary = self.notations[prevEnd + 1]
    return false if boundary and (js.isa(boundary, ChantLineBreak) or js.isa(boundary, Custos))
    state = self.lineStartStates[prevIndex]
    return false unless state and not state.open
    start = prev.notationsStartIndex
    naturalEnd = prev.notationsStartIndex + prev.numNotationsOnLine
    originalLines = self.lines
    kept = {}
    for i = 1, prevIndex - 1
      kept[i] = self.lines[i]
    endState = {
      activeClef: ctxt.activeClef
      currNotationIndex: ctxt.currNotationIndex
      lastStartBrace: ctxt.lastStartBrace
      openSlurs: ctxt.openSlurs
      openLedgerLines: ctxt.openLedgerLines
    }
    -- 1. Compression du système précédent pour absorber le reliquat.
    self.lines = { unpack kept }
    restoreLineStart ctxt, state
    self\rebuildTail ctxt, width, start, nil,
      math.max(ctxt.condensingTolerance, ctxt.widowMaxCompression or 0)
    lastLine = self.lines[#self.lines]
    if lastLine.notationsStartIndex + lastLine.numNotationsOnLine >= #self.notations and
        not isWidowLine(ctxt, self, lastLine)
      return true
    -- 2. Rééquilibrage : reporter des éléments du système précédent.
    maxMove = math.min 4, naturalEnd - start - 1
    for move = 1, maxMove
      k = naturalEnd - move
      break if k <= start
      -- Ne jamais ouvrir un système sur une barre : la règle du découpeur
      -- (une barre reste sur la ligne courante) prime sur le rééquilibrage.
      nxt = self.notations[k + 1]
      continue if nxt and nxt.isDivider
      self.lines = { unpack kept }
      restoreLineStart ctxt, state
      self\rebuildTail ctxt, width, start, k, nil
      if #self.lines == #kept + 2 and not isWidowLine(ctxt, self, self.lines[#self.lines])
        return true
      -- Un contenu plus large ne tiendra pas mieux : inutile d'insister.
      break if #self.lines > #kept + 2
    -- Échec : les tentatives ont déplacé les notations de la fin. On les remet
    -- en page, puis on reconstruit la fin avec les coupures d'origine
    -- (plannedEnd par ligne) pour rendre exactement la découpe historique.
    restoreLineStart ctxt, state
    for k = start, #self.notations - 1
      ctxt.currNotationIndex = k
      self.notations[k + 1]\performLayout ctxt
    restoreLineStart ctxt, state
    self.lines = { unpack kept }
    index = start
    for i = prevIndex, #originalLines
      line = originalLines[i]
      endIndex = line.notationsStartIndex + line.numNotationsOnLine
      planned = if endIndex < #self.notations then endIndex else nil
      self\rebuildTail ctxt, width, index, planned, nil, true
      rebuilt = self.lines[#self.lines]
      index = rebuilt.notationsStartIndex + rebuilt.numNotationsOnLine
      break if index >= #self.notations
    ctxt.activeClef = endState.activeClef
    ctxt.currNotationIndex = endState.currNotationIndex
    ctxt.lastStartBrace = endState.lastStartBrace
    ctxt.openSlurs = endState.openSlurs
    ctxt.openLedgerLines = endState.openLedgerLines
    false

  -- Chant.ts:1787
  lineLayoutSettings: (self, ctxt, width, planned) ->
    return nil if self.dropCap and not self\dropCapOnFirstLine(ctxt)
    table.concat {
      need("exsurge.linebreaking").layoutSettings self, ctxt
      "planned=" .. tostring(planned)
      "width=" .. js.numstr(width)
      "staffLineCount=" .. js.numstr(self.staffLineCount)
      "extendLastSystemStaffLines=" .. tostring(self.extendLastSystemStaffLines)
    }, ";"

  -- Chant.ts:1812
  reusableLines: (self, ctxt, width, lines, settings, lineBreaker) ->
    return 0 if not settings or settings != self.linesLaidOutWith
    notations = self.notations
    clef = self.startingClef
    startIndex = 0
    reusable = 0
    i = 0
    while i < #lines and startIndex < #notations
      line = lines[i + 1]
      inputs = self.lineLayoutInputs[line]
      readStart = need("exsurge.linebreaking").readFrom startIndex
      extent = self\lineExtent ctxt, i, width
      if not inputs or inputs.clef != clef or inputs.clefLayoutId != clef.layoutId or
          inputs.extent.left != extent.left or inputs.extent.right != extent.right or
          inputs.extent.textLeft != extent.textLeft or
          not need("exsurge.linebreaking").isReadUpToDate(notations, readStart, inputs)
        break
      bad = false
      for k = 1, #inputs.sourceIndices
        if notations[readStart + k].mapping.sourceIndex != inputs.sourceIndices[k]
          bad = true
          break
      break if bad
      if lineBreaker and (lineBreaker.plannedEnds[i .. ":" .. startIndex] != line.plannedEnd or
          readStart + #inputs.read > lineBreaker.touchedFrom)
        break
      first = inputs.first
      if first and (first.dropCap != self.dropCap or first.annotation != self.annotation or
          first.sizes != self\dropCapAndAnnotationSizes!)
        break
      clef = inputs.clefAfter
      startIndex = line.notationsStartIndex + line.numNotationsOnLine
      reusable = i + 1 unless inputs.leftOpen
      i += 1
    reusable

  -- Chant.ts:1865
  recordLineLayout: (self, ctxt, line, startIndex, clef, extent) ->
    notations = self.notations
    readStart = need("exsurge.linebreaking").readFrom startIndex
    read = {}
    readEnd = line\readEnd ctxt
    for i = readStart + 1, readEnd
      read[#read + 1] = notations[i]
    translationEnds = {}
    isOpen = (open) ->
      return false unless open
      next(open) != nil
    for notation in *read
      if notation.translationText and #notation.translationText > 0
        translationEnds[#translationEnds + 1] = notation
        translationEnds[#translationEnds + 1] = notation.translationText[1].endNeume
    inputs =
      read: read
      layoutIds: {}
      toEnd: readStart + #read == #notations
      translationEnds: translationEnds
      sourceIndices: {}
      clef: clef
      clefLayoutId: clef.layoutId
      clefAfter: ctxt.activeClef
      extent: extent
      leftOpen: js.truthy(ctxt.lastStartBrace) or isOpen(ctxt.openSlurs) or isOpen(ctxt.openLedgerLines)
    for notation in *read
      inputs.layoutIds[#inputs.layoutIds + 1] = notation.layoutId
      inputs.sourceIndices[#inputs.sourceIndices + 1] = notation.mapping.sourceIndex
    if line.isFirstLine
      dropCap = self.dropCap
      annotation = self.annotation
      inputs.first =
        dropCap: dropCap
        annotation: annotation
        sizes: self\dropCapAndAnnotationSizes!
        placed: {
          (if dropCap then dropCap.bounds.x else 0)
          (if dropCap then dropCap.bounds.y else 0)
          (if annotation then annotation.bounds.x else 0)
          (if annotation then annotation.bounds.y else 0)
        }
    self.lineLayoutInputs[line] = inputs

  -- Chant.ts:1910
  reuseLine: (self, ctxt, line) ->
    inputs = self.lineLayoutInputs[line]
    first = inputs.first
    ctxt.activeClef = inputs.clefAfter
    if first
      if self.dropCap
        self.dropCap.bounds.x = first.placed[1]
        self.dropCap.bounds.y = first.placed[2]
      if self.annotation
        self.annotation.bounds.x = first.placed[3]
        self.annotation.bounds.y = first.placed[4]

  -- Chant.ts:1927
  dropCapAndAnnotationSizes: (self) ->
    parts = {}
    for element in *{ self.dropCap, self.annotation }
      if element
        parts[#parts + 1] = table.concat {
          js.numstr(element.bounds.width), js.numstr(element.bounds.height)
          js.numstr(element.origin.x), js.numstr(element.origin.y), js.numstr(element.padding)
        }, ","
      else
        parts[#parts + 1] = ""
    -- L'échelle de l'annotation entre dans la clé de disposition/SVG même
    -- quand ses métriques coïncident.
    parts[#parts + 1] = js.numstr(self.annotationScale or 1)
    table.concat parts, ";"

  -- Chant.ts:1949
  paginate: (self, height, firstPageHeight) ->
    firstPageHeight = height if firstPageHeight == nil
    return unless height
    laidOut = self.laidOutLines
    if laidOut and laidOut.lines == self.lines
      for i = 1, #self.lines
        self.lines[i].bounds.y = laidOut.ys[i]
    self.pages = {}
    pageHeight = if firstPageHeight < math.huge then math.min(firstPageHeight, height) else height
    self.firstPageEmpty = pageHeight < height and self\copyLines(0, self\lastLineBesideDropCap! + 1).bounds.height > pageHeight
    pageHeight = height if self.firstPageEmpty
    pageHeightOffset = 0
    startLineIndex = 0
    for i = 1, #self.lines - 1
      line = self.lines[i + 1]
      bottom = line.bounds\bottom! - pageHeightOffset - line.origin.y
      if bottom > pageHeight and i > self\lastLineBesideDropCap!
        self.pages[#self.pages + 1] = self\copyLines startLineIndex, i
        startLineIndex = i
        pageHeightOffset = line.bounds.y - line.origin.y
        line.bounds.y = line.origin.y
        pageHeight = height
      else
        line.bounds.y -= pageHeightOffset
    self.pages[#self.pages + 1] = self\copyLines startLineIndex, #self.lines

  -- Chant.ts:1997
  getSvgProps: (self, ctxt, zoom) ->
    width = if type(zoom) == "number" then zoom * self.bounds.width elseif zoom then nil else self.bounds.width
    height = if zoom then nil else self.bounds.height
    A "xmlns", QuickSvg.ns, "xmlns:xlink", QuickSvg.xlink, "version", "1.1",
      "class", ctxt\getSvgClass! .. (if ctxt.editable then " EditableChantScore" else ""),
      "width", width, "height", height,
      "viewBox", table.concat({ js.numstr(0), js.numstr(0), js.numstr(self.bounds.width), js.numstr(self.bounds.height) }, " ")

  -- Chant.ts:2065
  createDefsFragment: (self, ctxt) ->
    fragment = {}
    for def in *ctxt.defOrder
      fragment[#fragment + 1] = ctxt.defs[def]
    fragment[#fragment + 1] = ctxt\createStyle!
    QuickSvg.createFragment "defs", A!, table.concat(fragment)

  -- Chant.ts:2074
  lineSvgProps: (self, ctxt, height) ->
    A "xmlns", QuickSvg.ns, "version", "1.1", "class", ctxt\getSvgClass!,
      "width", self.bounds.width, "height", height,
      "viewBox", table.concat({ js.numstr(0), js.numstr(0), js.numstr(self.bounds.width), js.numstr(height) }, " ")

  -- Chant.ts:2085
  createSvg: (self, ctxt) ->
    fragment = { self\createDefsFragment ctxt }
    fragment[#fragment + 1] = self.titles\createSvgFragment(ctxt) if self.titles
    settings = need("exsurge.linebreaking").layoutSettings self, ctxt
    for i = 1, #self.lines
      fragment[#fragment + 1] = self.lines[i]\createSvgFragment ctxt, 0, self\lineSvgKey(self.lines[i], settings)
    inner = QuickSvg.createFragment "g", A!, table.concat(fragment)
    QuickSvg.createFragment "svg", self\getSvgProps(ctxt), inner

  -- Chant.ts:2114
  lineSvgKey: (self, line, settings) ->
    return nil if line.insertionCursor
    score = line.score
    notations = score.notations
    endp = line.notationsStartIndex + line.numNotationsOnLine
    selected = (element) ->
      if element.selected or (element.model and element.model.selected) then 1 else 0
    describe = (notation) ->
      description = js.jsstring(notation.layoutId) .. ":" .. (if notation.mapping then js.jsstring(notation.mapping.sourceIndex) else "") .. ":"
      return description .. js.jsstring(selected(notation)) unless notation.notes
      for note in *notation.notes
        description = description .. js.jsstring selected(note)
      description
    key = settings .. "|" .. describe(line.startingClef)
    for i = line.notationsStartIndex, endp - 1
      key = key .. "," .. describe(notations[i + 1])
    key = key .. "|" .. describe(line.custos) if line.custos
    if line.isFirstLine
      placed = {}
      for element in *{ score.dropCap, score.annotation }
        placed[#placed + 1] = if element then (js.numstr(element.bounds.x) .. "," .. js.numstr(element.bounds.y)) else "nil"
      key = key .. "|" .. score\dropCapAndAnnotationSizes! .. "|" .. table.concat(placed, ",")
    key

  -- Chant.ts:2145
  dropCapTransformBesideLine: (self, i, top) ->
    first = self.lines[1]
    if self.dropCap and i > 0 and i <= self\lastLineBesideDropCap!
      "translate(" .. js.numstr(first.bounds.x) .. "," .. js.numstr(first.bounds.y - top) .. ")"
    else
      nil

  -- Chant.ts:2176
  createSvgForEachLine: (self, ctxt) ->
    fragment = {}
    fragmentDefs = self\createDefsFragment ctxt
    top = 0
    for i = 1, #self.lines
      lineFragment = fragmentDefs .. self.lines[i]\createSvgFragment(ctxt, top)
      dropCapTransform = self\dropCapTransformBesideLine i - 1, top
      if dropCapTransform
        lineFragment = lineFragment .. QuickSvg.createFragment("g", A("transform", dropCapTransform), self.dropCap\createSvgFragment(ctxt))
      height = self.lines[i].bounds.height + ctxt.staffInterval * 1.5
      lineFragment = QuickSvg.createFragment "g", A!, lineFragment
      props = self\lineSvgProps ctxt, height
      put props, "xmlns:xlink", QuickSvg.xlink
      lineFragment = QuickSvg.createFragment "svg", props, lineFragment
      fragment[#fragment + 1] = lineFragment
      top += height
    table.concat fragment

  -- Chant.ts:2005 (serialization stubs)
  serializeToJson: (self) ->
    data =
      type: "score"
      ["auto-coloring"]: true
      annotation: if self.annotation then "" else ""
    data

  unserializeFromJson: (self, data, ctxt) -> error "Gabc non porté"
}

-- Chant.ts:2234
ChantDocument = oop.extend nil, {
  init: (self) ->
    self.layout = {
      units: "mm"
      ["default-font"]: { ["font-family"]: "Crimson", ["font-size"]: 14 }
      page: { width: 8.5, height: 11, ["margin-left"]: 0, ["margin-top"]: 0, ["margin-right"]: 0, ["margin-bottom"]: 0 }
    }
    self.scores = {}
  copyLayout: (self, to_, from_) ->
    to_.layout =
      units: from_.layout.units
      ["default-font"]:
        ["font-family"]: from_.layout["default-font"]["font-family"]
        ["font-size"]: from_.layout["default-font"]["font-size"]
      page:
        width: from_.layout.page.width
        height: from_.layout.page.height
        ["margin-left"]: from_.layout.page["margin-left"]
        ["margin-top"]: from_.layout.page["margin-top"]
        ["margin-right"]: from_.layout.page["margin-right"]
        ["margin-bottom"]: from_.layout.page["margin-bottom"]
  serializeToJson: (self) ->
    data = { layout: self.layout, scores: {} }
    for score in *self.scores
      data.scores[#data.scores + 1] = score\serializeToJson!
    data
  unserializeFromJson: (self, data) ->
    self\copyLayout self, data
    self.scores = {}
    for item in *data.scores
      score = ChantScore.new!
      score\unserializeFromJson item
      self.scores[#self.scores + 1] = score
}

-- (what Drawing's Note-aware helpers need)
D.NoteShape = NoteShape
D.LiquescentType = LiquescentType
D.NoteShapeModifiers = NoteShapeModifiers

return {
  :LiquescentType, :NoteShape, :NoteShapeModifiers
  :Note, :Clef, :DiatonicClef, :DoClef, :FaClef, :TrebleClef, :ChiRhoClef
  :TextOnly, :ChantLineBreak, :ChantMapping, :ChantScore, :ChantDocument
  :clefType, :dropCapLineCount, :dropCapPlacement
}
