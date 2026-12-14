-- Port of Exsurge.Chant.Signs.ts (40a2f01).

js = require "exsurge.js"
oop = require "exsurge.oop"
core = require "exsurge.core"
{ :Rect, :Step } = core
D = require "exsurge.drawing"
{ :ChantNotationElement, :DividerLineVisualizer, :GlyphCode, :GlyphVisualizer, :RoundBraceVisualizer } = D

-- Signs.ts:44
addInParentheses = (ctxt, notation, sign, drawnOffset) ->
  drawnOffset = 0 if drawnOffset == nil
  middle = sign.bounds.y + sign.bounds.height / 2
  height = math.max sign.bounds.height, ctxt.staffInterval * 1.5
  gap = ctxt.staffInterval / 8
  make = (glyphCode) ->
    parenthesis = GlyphVisualizer.new ctxt, glyphCode
    parenthesis.scale = height / (parenthesis.glyph.bounds.height * ctxt.glyphScaling)
    parenthesis\setGlyph ctxt, glyphCode
    parenthesis.bounds.y = middle - parenthesis.bounds.height / 2
    parenthesis
  open = make GlyphCode.OpenParenthesis
  close = make GlyphCode.CloseParenthesis
  open.bounds.x = sign.bounds.x + drawnOffset
  sign.bounds.x = open.bounds\right! + gap - drawnOffset
  close.bounds.x = sign.bounds\right! + drawnOffset + gap
  notation\addVisualizer open
  notation\addVisualizer sign
  notation\addVisualizer close
  { x1: open.bounds.x, x2: close.bounds\right! }

-- Signs.ts:72
addHighBar = (ctxt, divider, sign, drawnOffset) ->
  drawnOffset = 0 if drawnOffset == nil
  extent = { x1: sign.bounds.x + drawnOffset, x2: sign.bounds\right! + drawnOffset }
  if divider.parenthesized
    extent = addInParentheses ctxt, divider, sign, drawnOffset
  else
    divider\addVisualizer sign
  divider.ledgerLineExtent = extent if divider.high

-- Signs.ts:82
Custos = oop.extend ChantNotationElement, {
  className: "Custos"
  init: (self, auto) ->
    auto = false if auto == nil
    ChantNotationElement.init self
    self.auto = auto
    self.staffPosition = 2
  performLayout: (self, ctxt) ->
    ChantNotationElement.performLayout self, ctxt
    if self.auto
      -- Hauteur de la première note du système suivant, en tenant compte
      -- d'un changement de clé placé avant elle (le custos d'un système
      -- peut précéder la clé du système suivant).
      error "findNextNeume() called without a valid currNotationIndex set" if ctxt.currNotationIndex == nil
      neume = nil
      clef = ctxt.activeClef
      i = ctxt.currNotationIndex + 1
      while i < #ctxt.notations
        notation = ctxt.notations[i + 1]
        if notation.isClef
          clef = notation
        elseif notation.isNeume and not notation.hasNoWidth
          neume = notation
          break
        i += 1
      if neume
        self.staffPosition = getmetatable(self).automaticStaffPosition clef, neume.notes[1].pitch, ctxt.staffLineCount
      else
        self.staffPosition = 2
    glyph = GlyphVisualizer.new ctxt, getmetatable(self).getGlyphCode(self.staffPosition, ctxt.staffLineCount)
    glyph\setStaffPosition ctxt, self.staffPosition
    self\addVisualizer glyph
    self\finishLayout ctxt
  resetDependencies: (self) ->
    self.needsLayout = true if self.auto
}

Custos.automaticStaffPosition = (clef, pitch, staffLineCount) ->
  staffPosition = clef\pitchToStaffPosition pitch
  while staffPosition < -2
    staffPosition += 7
  while staffPosition > 2 * staffLineCount + 2
    staffPosition -= 7
  staffPosition

Custos.getGlyphCode = (staffPosition, staffLineCount) ->
  staffLineCount = 4 if staffLineCount == nil
  if staffPosition <= staffLineCount * 2 - 2
    if math.abs(js.jsmod(staffPosition, 2)) == 1 then GlyphCode.CustosLong else GlyphCode.CustosShort
  else
    if math.abs(js.jsmod(staffPosition, 2)) == 1 then GlyphCode.CustosDescLong else GlyphCode.CustosDescShort

-- Espaces de barre : dimensions bar@... de GregorioTeX (gsp-default.tex),
-- déclarées dans exsurge/dimensions.moon. Le même skip est placé avant et
-- après le glyphe par \gre@writebar ; les variantes @short servent quand les
-- notes qui entourent la barre sont strictement plus basses que g.
shortBarNames = {
  ["bar@virgula"]: true
  ["bar@virgulaparen"]: true
  ["bar@minimis"]: true
  ["bar@minima"]: true
  ["bar@minimaparen"]: true
}

neighborPitches = (divider) ->
  score = divider.score
  index = divider.notationIndex
  return {} unless score and index != nil
  notations = score.notations
  before = nil
  after = nil
  k = index
  while k >= 1
    notation = notations[k]
    if notation.notes and #notation.notes > 0
      before = notation.notes[#notation.notes].pitch
      break
    k -= 1
  k = index + 2
  while k <= #notations
    notation = notations[k]
    if notation.notes and #notation.notes > 0
      after = notation.notes[1].pitch
      break
    k += 1
  { :before, :after }

isShortBar = (divider) ->
  { :before, :after } = neighborPitches divider
  before and after and before.step < Step.So and after.step < Step.So

isFinalBar = (divider) ->
  score = divider.score
  index = divider.notationIndex
  return false unless score and index != nil
  k = index + 2
  while k <= #score.notations
    notation = score.notations[k]
    return false if (notation.isNeume and notation.notes and #notation.notes > 0) or notation.isClef
    k += 1
  true

barSpaceName = (divider) ->
  name = divider.spaceName or "bar@minor"
  if divider.parenthesized
    if name == "bar@virgula" then name = "bar@virgulaparen"
    elseif name == "bar@minima" then name = "bar@minimaparen"
  if name == "bar@finalis" and isFinalBar divider
    name = "bar@finalfinalis"
  if shortBarNames[name] and isShortBar divider
    name = name .. "@short"
  name

-- Espace d'une barre, dans l'unité de portée du contexte.
barSpace = (ctxt, divider) ->
  dimensions = ctxt.dimensions or {}
  ctxt.staffInterval * (dimensions[barSpaceName divider] or 0)

-- Signs.ts:168
Divider = oop.extend ChantNotationElement, {
  className: "Divider"
  init: (self, withCarryover, high) ->
    ChantNotationElement.init self
    withCarryover = false if withCarryover == nil
    high = false if high == nil
    self.isDivider = true
    self.hasCarryover = withCarryover or false
    self.hasVerticalEpisema = false
    self.high = high
    self.resetsAccidentals = true
  performLayout: (self, ctxt) ->
    ChantNotationElement.performLayout self, ctxt
    -- Espace de barre après le glyphe (le même est ajouté avant en
    -- positionnant la notation dans chantline.moon).
    self.calculatedTrailingSpace += barSpace ctxt, self if self.spaceName
    self.ledgerLineExtent = nil
    if self.hasCarryover
      top = ctxt.staffLineCount * 2 + (if self.high then 2 else 0)
      y = ctxt\calculateHeightFromStaffPosition top
      self\addVisualizer RoundBraceVisualizer.new(ctxt, -ctxt.staffInterval * 1.5, ctxt.staffInterval * 1.5, y, true)
  finishLayout: (self, ctxt) ->
    if self.hasVerticalEpisema
      episema = GlyphVisualizer.new ctxt, GlyphCode.VerticalEpisemaBelow
      episema\setStaffPosition ctxt, 0
      episema.bounds.x = self.origin.x - episema.origin.x
      episema.bounds.y -= ctxt.staffInterval * 0.2
      self\addVisualizer episema
    ChantNotationElement.finishLayout self, ctxt
}

-- Signs.ts:226
QuarterBar = oop.extend Divider, {
  className: "QuarterBar"
  spaceName: "bar@minima"
  performLayout: (self, ctxt) ->
    Divider.performLayout self, ctxt
    top = ctxt.staffLineCount * 2 + (if self.high then 2 else 0)
    addHighBar ctxt, self, DividerLineVisualizer.new(ctxt, top - 2, top, self)
    self.origin.x = self.bounds.width / 2
    self\finishLayout ctxt
}

-- Signs.ts:240
DivisioMinimis = oop.extend Divider, {
  className: "DivisioMinimis"
  spaceName: "bar@minimis"
  performLayout: (self, ctxt) ->
    Divider.performLayout self, ctxt
    line = ctxt.staffLineCount * 2 - 1 + (if self.high then 2 else 0)
    addHighBar ctxt, self, DividerLineVisualizer.new(ctxt, line + 0.5, line + 1.5, self)
    self.origin.x = self.bounds.width / 2
    self\finishLayout ctxt
}

-- Signs.ts:255
HalfBar = oop.extend Divider, {
  className: "HalfBar"
  spaceName: "bar@minor"
  performLayout: (self, ctxt) ->
    Divider.performLayout self, ctxt
    offset = if ctxt.staffLineCount == 2 then 1.5 else 2
    self\addVisualizer DividerLineVisualizer.new(ctxt, offset, ctxt.staffLineCount * 2 - offset, self)
    self.origin.x = self.bounds.width / 2
    self\finishLayout ctxt
}

-- Signs.ts:271
FullBar = oop.extend Divider, {
  className: "FullBar"
  spaceName: "bar@maior"
  init: (self, withCarryover, dotted) ->
    withCarryover = false if withCarryover == nil
    dotted = false if dotted == nil
    Divider.init self, withCarryover
    self.dotted = dotted
  performLayout: (self, ctxt) ->
    Divider.performLayout self, ctxt
    top = ctxt.staffLineCount * 2 - 1
    if self.dotted
      center = 0.75
      while center < top + 0.5
        self\addVisualizer DividerLineVisualizer.new(ctxt, center - 0.125, center + 0.125, self)
        center += 0.5
    else
      self\addVisualizer DividerLineVisualizer.new(ctxt, 1, top, self)
    self.origin.x = self.bounds.width / 2
    self\finishLayout ctxt
}

-- Signs.ts:303
InsertionCursor = oop.extend Divider, {
  className: "InsertionCursor"
  performLayout: (self, ctxt) ->
    Divider.performLayout self, ctxt
    self.cssClass = "InsertionCursor"
    self\addVisualizer DividerLineVisualizer.new(ctxt, 0, ctxt.staffLineCount * 2)
    self.origin.x = self.bounds.width / 2
    self.bounds.width = 0
    self.bounds.height = 0
    self\finishLayout ctxt
}

-- Signs.ts:321
DominicanBar = oop.extend Divider, {
  className: "DominicanBar"
  spaceName: "bar@dominican"
  init: (self, staffPosition) ->
    Divider.init self
    parity = js.jsmod staffPosition + 1, 2
    self.staffPosition = staffPosition - 2 * parity
  performLayout: (self, ctxt) ->
    Divider.performLayout self, ctxt
    self\addVisualizer DividerLineVisualizer.new(ctxt, self.staffPosition, self.staffPosition + 3, self)
    self.origin.x = self.bounds.width / 2
    self\finishLayout ctxt
}

-- Signs.ts:351
DoubleBar = oop.extend Divider, {
  className: "DoubleBar"
  spaceName: "bar@finalis"
  performLayout: (self, ctxt) ->
    Divider.performLayout self, ctxt
    top = ctxt.staffLineCount * 2 - 1
    line0 = DividerLineVisualizer.new ctxt, 1, top, self
    line0.bounds.x = 0
    self\addVisualizer line0
    line1 = DividerLineVisualizer.new ctxt, 1, top, self
    line1.bounds.x = ctxt.intraNeumeSpacing * 2 - line1.bounds.width
    self\addVisualizer line1
    self.origin.x = self.bounds.width / 2
    self\finishLayout ctxt
}

-- Signs.ts:370
AccidentalType = { Flat: -1, Natural: 0, Sharp: 1 }

-- Signs.ts:380
Accidental = oop.extend ChantNotationElement, {
  className: "Accidental"
  init: (self, staffPosition, accidentalType, soft) ->
    ChantNotationElement.init self
    soft = false if soft == nil
    self.isAccidental = true
    self.keepWithNext = true
    self.staffPosition = staffPosition
    self.accidentalType = accidentalType
    self.soft = soft
    self.hidden = false
  performLayout: (self, ctxt) ->
    ChantNotationElement.performLayout self, ctxt
    if self.hidden
      self.calculatedTrailingSpace = 0
      self.bounds = Rect.new 0, ctxt\calculateHeightFromStaffPosition(self.staffPosition), 0, 0
    elseif self.parenthesized
      addInParentheses ctxt, self, self\createGlyphVisualizer ctxt
    else
      self\addVisualizer self\createGlyphVisualizer ctxt
    self\finishLayout ctxt
  setHidden: (self, ctxt, hidden) ->
    return if self.hidden == hidden
    self.hidden = hidden
    self\performLayout ctxt
  createGlyphVisualizer: (self, ctxt) ->
    glyphCode = GlyphCode.Flat
    switch self.accidentalType
      when AccidentalType.Natural then glyphCode = GlyphCode.Natural
      when AccidentalType.Sharp then glyphCode = GlyphCode.Sharp
      else glyphCode = GlyphCode.Flat
    glyph = GlyphVisualizer.new ctxt, glyphCode
    glyph\setStaffPosition ctxt, self.staffPosition
    glyph
  adjustStep: (self, step) ->
    switch self.accidentalType
      when AccidentalType.Flat
        return Step.Te if step == Step.Ti
        return Step.Me if step == Step.Mi
      when AccidentalType.Sharp
        return Step.Du if step == Step.Do
        return Step.Fu if step == Step.Fa
      when AccidentalType.Natural
        return Step.Ti if step == Step.Te
        return Step.Mi if step == Step.Me
        return Step.Do if step == Step.Du
        return Step.Fa if step == Step.Fu
    step
  applyToPitch: (self, pitch) ->
    return if self.pitch.octave != pitch.octave
    pitch.step = self\adjustStep pitch.step
}

-- Signs.ts:491
Virgula = oop.extend Divider, {
  className: "Virgula"
  spaceName: "bar@virgula"
  init: (self, withCarryover, high) ->
    withCarryover = false if withCarryover == nil
    high = false if high == nil
    Divider.init self, withCarryover, high
    self.resetsAccidentals = false
    self.staffPosition = if high then 9 else 7
  performLayout: (self, ctxt) ->
    Divider.performLayout self, ctxt
    self.staffPosition = ctxt.staffLineCount * 2 + 1 if self.high
    glyph = GlyphVisualizer.new ctxt, GlyphCode.Virgula
    glyph\setStaffPosition ctxt, self.staffPosition
    addHighBar ctxt, self, glyph, -glyph.bounds.width / 2
    self.origin.x = self.bounds.width / 2
    self\finishLayout ctxt
}

return {
  :Custos, :Divider, :QuarterBar, :DivisioMinimis, :HalfBar, :FullBar
  :InsertionCursor, :DominicanBar, :DoubleBar, :Accidental, :AccidentalType, :Virgula
  :barSpace, :barSpaceName
}
