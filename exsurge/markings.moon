-- Port of Exsurge.Chant.Markings.ts (40a2f01).

js = require "exsurge.js"
R = require "exsurge.regex"
oop = require "exsurge.oop"
D = require "exsurge.drawing"
{ :ChantLayoutElement, :GlyphCode, :GlyphVisualizer, :InclinatumGlyphTurn, :MarkingPositionHint, :QuickSvg, :SvgShape, :A, :put } = D
ledger = require "exsurge.ledgerlines"
{ :isOnOrBeyond, :LedgerLineSpecificity } = ledger

-- Markings.ts:42
isInclinatumGlyph = (glyphCode) -> InclinatumGlyphTurn[glyphCode] != nil

-- Markings.ts:46
Accent = oop.extend GlyphVisualizer, {
  init: (self, ctxt, note, glyphCode) ->
    glyphCode = GlyphCode.AcuteAccent if glyphCode == nil
    GlyphVisualizer.init self, ctxt, glyphCode
    self.note = note
    self.positionHint = MarkingPositionHint.Above
  performLayout: (self, ctxt) ->
    self.bounds.x = self.note.bounds.x + self.bounds.width / 2
    self\setStaffPosition ctxt, math.max(self.note.staffPosition + 1, 2 * ctxt.staffLineCount)
}

-- Markings.ts:69
MusicaFicta = oop.extend Accent, {
  init: (self, ctxt, note, glyphCode) ->
    Accent.init self, ctxt, note, glyphCode
    self.scale = 0.75
    self\setGlyph ctxt, glyphCode
  performLayout: (self, ctxt) ->
    self.bounds.x = self.note.bounds.x + (self.note.bounds.width - self.bounds.width) / 2
    self.bounds.y = ctxt\calculateHeightFromStaffPosition(
      math.max(self.note.staffPosition + 1, 2 * ctxt.staffLineCount)) - self.bounds.height
}

-- Markings.ts:87
HorizontalEpisemaAlignment = { Default: 0, Left: 1, Center: 2, Right: 3 }

-- Markings.ts:121
episemaTuningShifts = { m: 0.057, ol: -0.285, oh: 0.257, ul: -0.252, uh: 0.32 }

-- Markings.ts:670
ledgerLinePosition = (ctxt, isAbove) -> if isAbove then ctxt.staffLineCount * 2 + 1 else -1

-- Markings.ts:128
HorizontalEpisema = oop.extend SvgShape, {
  svgTag: "rect"
  init: (self, note) ->
    ChantLayoutElement.init self
    self.note = note
    self.positionHint = MarkingPositionHint.Default
    self.terminating = false
    self.alignment = HorizontalEpisemaAlignment.Default

  -- Markings.ts:147
  performLayout: (self, ctxt) ->
    y = 0
    step = 0
    minDistanceAway = ctxt.staffInterval * 0.25
    glyphCode = self.note.glyphVisualizer.glyphCode
    hasLedgerLineAt = (s) ->
      math.abs(s) == ctxt.staffLineCount + 1 and self\supposesLedgerLine(ctxt, s < 0)
    punctumInclinatumShorten = false
    if isInclinatumGlyph glyphCode
      notes = self.note.neume.notes
      index = js.arr_indexof notes, self.note
      prevNote = notes[index]
      if prevNote and isInclinatumGlyph(prevNote.glyphVisualizer.glyphCode) and
          prevNote.staffPosition - self.note.staffPosition == 1
        punctumInclinatumShorten = true
    staffLineCountParity = js.jsmod(ctxt.staffLineCount, 2) or 0
    staffLineCountNonParity = js.jsmod staffLineCountParity + 1, 2
    if self.positionHint == MarkingPositionHint.Below
      y = self.note.bounds\bottom! + minDistanceAway
      y += ctxt.staffLineCount * ctxt.staffInterval
      y += ctxt.staffInterval / 2 if glyphCode == GlyphCode.None
      step = math.ceil y / ctxt.staffInterval
      if math.abs(js.jsmod(step, 2)) == staffLineCountParity
        step = (step + 3 / 4 + (y - minDistanceAway) / ctxt.staffInterval) / 2
      else
        step = (math.ceil((1.5 * y) / ctxt.staffInterval - 0.5) * 2 + staffLineCountNonParity) / 3
        if math.abs(js.jsmod(step, 2)) == staffLineCountNonParity
          if math.abs(step) < ctxt.staffLineCount or hasLedgerLineAt(step)
            step += 2 / 3
          else
            step += 1 / 3
    else
      y = self.note.bounds.y - minDistanceAway
      y += ctxt.staffLineCount * ctxt.staffInterval
      step = math.floor y / ctxt.staffInterval
      if math.abs(js.jsmod(step, 2)) == staffLineCountParity
        step = (step - 3 / 4 + (y + minDistanceAway) / ctxt.staffInterval) / 2
      else
        step = (math.floor((1.5 * y) / ctxt.staffInterval - 0.5) * 2 + staffLineCountNonParity) / 3
        if math.abs(js.jsmod(step, 2)) == staffLineCountNonParity
          if math.abs(step) < ctxt.staffLineCount or hasLedgerLineAt(step)
            step -= 2 / 3
          else
            step -= 1 / 3
    y = (step - ctxt.staffLineCount) * ctxt.staffInterval
    width = self.note.bounds.width
    x = self.note.bounds.x
    if js.truthy self.note.glyphVisualizer.porrectusNoteDiff
      width = ctxt.glyphPunctumWidth * ctxt.glyphScaling
    elseif glyphCode == GlyphCode.None
      width = ctxt.glyphPunctumWidth * ctxt.glyphScaling
      x -= width
    elseif punctumInclinatumShorten
      width *= 2 / 3
      x += 0.5 * width
    elseif glyphCode == GlyphCode.PunctumInclinatumLiquescent or glyphCode == GlyphCode.PunctumInclinatumLiquescentCavum
      width *= 2 / 3
      x += 0.25 * width
    if self.alignment == HorizontalEpisemaAlignment.Left
      width *= 0.8
    elseif self.alignment == HorizontalEpisemaAlignment.Center
      x += width * 0.1
      width *= 0.8
    elseif self.alignment == HorizontalEpisemaAlignment.Right
      x += width * 0.2
      width *= 0.8
    y = self\tunedY ctxt, y
    self.bounds.x = x
    self.bounds.y = y - ctxt.episemaLineWeight / 2
    self.bounds.width = width
    self.bounds.height = ctxt.episemaLineWeight
    self.layoutBounds = self.bounds\clone!
    self.origin.x = 0
    self.origin.y = 0

  -- Markings.ts:287
  supposesLedgerLine: (self, ctxt, isAbove) ->
    return true unless ctxt.ledgerLineHeuristic
    side = if isAbove then "above" else "below"
    state = self.note.ledgerLineState and self.note.ledgerLineState[side]
    return false unless state
    return state.line if state.line or state.specificity != LedgerLineSpecificity.Supposed
    ledgerLine = ledgerLinePosition ctxt, isAbove
    hint = if isAbove then MarkingPositionHint.Above else MarkingPositionHint.Below
    notes = self.note.neume.notes
    isUpper = (i) ->
      i > 0 and notes[i + 1].glyphVisualizer != nil and
        notes[i + 1].glyphVisualizer.align == "right" and
        notes[i + 1].staffPosition > notes[i].staffPosition
    isLower = (i) -> i < #notes - 1 and isUpper i + 1
    hasEpisema = (i) ->
      for episema in *notes[i + 1].episemata
        return true if (if js.truthy(episema.positionHint) then episema.positionHint else MarkingPositionHint.Above) == hint
      false
    isRunOver = (i) -> hasEpisema(i) or (if isAbove then isLower(i) else isUpper(i))
    first = js.arr_indexof notes, self.note
    last = first
    return false if first < 0 or not hasEpisema(first)
    while first > 0 and isRunOver first - 1
      first -= 1
    while last < #notes - 1 and isRunOver last + 1
      last += 1
    while not hasEpisema first
      first += 1
    while not hasEpisema last
      last -= 1
    for i = first, last
      return true if isOnOrBeyond notes[i + 1].staffPosition, ledgerLine, isAbove
    items = {}
    notations = ctxt.notations or {}
    neume = self.note.neume
    index = if notations[neume.notationIndex + 1] == neume then neume.notationIndex else js.arr_indexof(notations, neume)
    start = index
    endp = index + 1
    while start > 0 and not notations[start + 1].firstOfParentheses
      start -= 1
    while endp < #notations and not notations[endp + 1].firstOfParentheses
      endp += 1
    for i = start + 1, endp
      notation = notations[i]
      if notation.isAccidental
        items[#items + 1] = notation
      elseif notation.isNeume
        for note in *notation.notes
          items[#items + 1] = note
    hasLine = (item) -> js.truthy(item) and js.truthy(item.ledgerLineState) and item.ledgerLineState[side].line
    before = js.arr_indexof(items, notes[first + 1]) - 1
    after = js.arr_indexof(items, notes[last + 1]) + 1
    hasLine(items[before + 1]) or
      (isUpper(first) and hasLine(items[before])) or
      hasLine(items[after + 1]) or
      (isLower(last) and hasLine(items[after + 2]))

  -- Markings.ts:346
  tunedY: (self, ctxt, y) ->
    isAbove = self.positionHint != MarkingPositionHint.Below
    tuning = self.note.episemaTuning and self.note.episemaTuning[if isAbove then "above" else "below"]
    return y unless tuning
    if tuning.position
      staffPosition = if isAbove then math.floor(self.note.staffPosition) + 1 else math.ceil(self.note.staffPosition) - 1
      isOnLine = math.abs(js.jsmod(staffPosition, 2)) == 1 and
        ((staffPosition > 0 and staffPosition < 2 * ctxt.staffLineCount) or
         (staffPosition == ledgerLinePosition(ctxt, isAbove) and self\supposesLedgerLine(ctxt, isAbove)))
      if isOnLine
        staffPosition += if isAbove then 1 else -1
      position = tuning.position
      if position == "l" or position == "h"
        position = (if isAbove then "o" else "u") .. position
      y = ctxt\calculateHeightFromStaffPosition staffPosition + episemaTuningShifts[position]
    y -= tuning.nudge * ctxt.staffInterval if tuning.nudge
    y

  getSvgProps: (self, ctxt) ->
    A "x", self.bounds.x, "y", self.bounds.y, "width", self.bounds.width, "height", self.bounds.height,
      "fill", ctxt.neumeLineColor, "class", "horizontalEpisema"
}

-- Markings.ts:401
Ictus = oop.extend GlyphVisualizer, {
  init: (self, ctxt, note) ->
    GlyphVisualizer.init self, ctxt, GlyphCode.VerticalEpisemaAbove
    self.note = note
    self.positionHint = MarkingPositionHint.Default
  performLayout: (self, ctxt) ->
    glyphCode = self.note.glyphVisualizer.glyphCode
    positionHint = if js.truthy(self.positionHint) then self.positionHint else MarkingPositionHint.Below
    staffPosition = self.note.staffPosition + (if positionHint == MarkingPositionHint.Above then 1 else -1)
    collisionWithEpisema = #self.note.episemata > 0 and
      (if js.truthy(self.note.episemata[1].positionHint) then self.note.episemata[1].positionHint else MarkingPositionHint.Above) == positionHint
    horizontalOffset = 0
    verticalOffset = 1
    shortOffset = -0.2
    extraOffset = 0
    onLedgerLine = false
    if self.note.neume.ledgerLines
      for ll in *self.note.neume.ledgerLines
        onLedgerLine = true if ll.staffPosition == staffPosition
    collisionWithStaffLine = js.jsmod(staffPosition, 2) != 0 and
      (math.abs(ctxt\convertStaffPositionToSymmetric(staffPosition)) < ctxt.staffLineCount or onLedgerLine)
    if js.truthy self.note.glyphVisualizer.porrectusNoteDiff
      horizontalOffset = (ctxt.glyphPunctumWidth * ctxt.glyphScaling) / 2
    elseif glyphCode == GlyphCode.None
      horizontalOffset = -(ctxt.glyphPunctumWidth * ctxt.glyphScaling) / 2
    else
      horizontalOffset = self.note.bounds.width / 2
      if isInclinatumGlyph(glyphCode) and not collisionWithStaffLine and not collisionWithEpisema
        extraOffset = 0.3
      elseif positionHint == MarkingPositionHint.Below and
          (glyphCode == GlyphCode.StrophaLiquescent or glyphCode == GlyphCode.StrophaLiquescentCavum)
        extraOffset = 0.2
    if self.positionHint == MarkingPositionHint.Above
      glyphCode = GlyphCode.VerticalEpisemaAbove
      verticalOffset *= -1
    else
      glyphCode = GlyphCode.VerticalEpisemaBelow
    extraOffset = 0.4 if collisionWithEpisema
    verticalOffset *= ctxt.staffInterval * (extraOffset + (if collisionWithStaffLine then 0.3 else shortOffset))
    self\setGlyph ctxt, glyphCode
    self\setStaffPosition ctxt, staffPosition
    self.bounds.x = self.note.bounds.x + horizontalOffset - self.origin.x
    self.bounds.y += verticalOffset
}

-- Markings.ts:479
Mora = oop.extend GlyphVisualizer, {
  init: (self, ctxt, note) ->
    GlyphVisualizer.init self, ctxt, GlyphCode.Mora
    self.note = note
    self.positionHint = MarkingPositionHint.Default
    self.horizontalOffset = ctxt.staffInterval / 2 + self.origin.x
  performLayout: (self, ctxt) ->
    self\setGlyph ctxt, self.glyphCode
    self.horizontalOffset = ctxt.staffInterval / 2 + self.origin.x
    staffPosition = self.note.staffPosition
    self\setStaffPosition ctxt, staffPosition
    verticalOffset = 0
    noteIndex = js.arr_indexof self.note.neume.notes, self.note
    nextNote = nil
    if noteIndex >= 0
      noteIndex += 1
      if #self.note.neume.notes > noteIndex
        nextNote = self.note.neume.notes[noteIndex + 1]
        if nextNote.morae and #nextNote.morae > 0 and #self.note.neume.notes == noteIndex + 1
          self.horizontalOffset += nextNote.bounds\right! - self.note.bounds\right!
        elseif nextNote.bounds\right! > self.note.bounds\right!
          self.horizontalOffset = (nextNote.bounds\right! - self.note.bounds\right! - self.bounds\right!) / 2
        else
          nextNote = nil
      elseif #self.note.neume.notes == noteIndex
        if self.note.neume.trailingSpace == 0
          notations = self.note.neume.score.notations
          notationIndex = if notations[ctxt.currNotationIndex + 1] == self.note.neume
            ctxt.currNotationIndex
          else
            js.arr_indexof notations, self.note.neume
          if notationIndex >= 0
            nextNotation = notations[notationIndex + 2]
            if nextNotation and nextNotation.notes
              nextNote = nextNotation.notes[1]
        -- Le point se kerne dans un espace de queue ordinaire, jamais dans un
        -- espace neumatique étiqueté : la coupure se mesure après son encre.
        elseif self.note.shape != D.NoteShape.Inclinatum and
            not (type(self.note.neume.trailingSpace) == "table" and self.note.neume.trailingSpace.isNeumeSpace)
          self.note.neume.calculatedTrailingSpace += self.origin.x
    if self.positionHint == MarkingPositionHint.Above
      if js.jsmod(staffPosition, 2) == 0
        verticalOffset -= ctxt.staffInterval * 1.75
      else
        verticalOffset -= ctxt.staffInterval * 0.75
    elseif self.positionHint == MarkingPositionHint.Below
      if js.jsmod(staffPosition, 2) == 0
        verticalOffset += ctxt.staffInterval * 1.75
      else
        verticalOffset += ctxt.staffInterval * 0.75
    else
      if js.jsmod(staffPosition, 2) == 0
        if nextNote and nextNote.staffPosition == staffPosition - 1
          verticalOffset -= ctxt.staffInterval * 0.25
      else
        verticalOffset -= ctxt.staffInterval * 0.75
    self.bounds.x = self.horizontalOffset + self.note.bounds\right!
    self.bounds.y += verticalOffset
}

-- Markings.ts:579
NoteBracket = oop.extend SvgShape, {
  svgTag: "path"
  init: (self, ctxt, isRight, lowStaffPosition, highStaffPosition) ->
    ChantLayoutElement.init self
    self.isRight = isRight
    self.lineWeight = ctxt.neumeLineWeight
    low = js.jsround lowStaffPosition
    high = js.jsround highStaffPosition
    isOnLine = (sp) -> math.abs(js.jsmod(sp, 2)) == 1
    isBelowStaff = (sp) -> sp <= 0
    isAboveStaff = (sp) -> sp >= 2 * ctxt.staffLineCount
    top = 1.556
    if not isBelowStaff(low) and not isOnLine(low)
      top = 2.056 if not isAboveStaff(high) and not isOnLine(high)
    elseif isAboveStaff(high) or isOnLine(high)
      top = 1.056
    lowIsOnStaffLine = isOnLine(low) and not isBelowStaff(low) and not isAboveStaff(low)
    shift = if lowIsOnStaffLine or isBelowStaff(low) then 0.209 else -0.279
    y0 = ctxt\calculateHeightFromStaffPosition high + top + shift
    y1 = ctxt\calculateHeightFromStaffPosition low - 1.444 + shift
    self.bounds.x = 0
    self.bounds.y = y0
    self.bounds.width = (83 / 157.5) * ctxt.staffInterval
    self.bounds.height = y1 - y0
    self.origin.x = 0
    self.origin.y = 0
  getPoints: (self) ->
    x, y, width, height = self.bounds.x, self.bounds.y, self.bounds.width, self.bounds.height
    w = self.lineWeight
    pts = {
      { 0, 0 }, { width, 0 }, { width, w }, { w, w }
      { w, height - w }, { width, height - w }, { width, height }, { 0, height }
    }
    out = {}
    for p in *pts
      out[#out + 1] = { x + (if self.isRight then width - p[1] else p[1]), y + p[2] }
    out
  getSvgProps: (self, ctxt) ->
    parts = {}
    for p in *self\getPoints!
      parts[#parts + 1] = js.tofixed(p[1], 2) .. " " .. js.tofixed(p[2], 2)
    A "d", "M " .. table.concat(parts, " L ") .. " Z", "fill", ctxt.neumeLineColor, "class", "bracket"
}

-- Markings.ts:767
cubicTurningPoints = (p0, p1, p2, p3) ->
  a = -p0 + 3 * p1 - 3 * p2 + p3
  b = 2 * (p0 - 2 * p1 + p2)
  c = p1 - p0
  roots = {}
  if math.abs(a) < 1e-9
    roots = if math.abs(b) < 1e-9 then {} else { -c / b }
  else
    discriminant = b * b - 4 * a * c
    return {} if discriminant < 0
    root = math.sqrt discriminant
    roots = { (-b - root) / (2 * a), (-b + root) / (2 * a) }
  out = {}
  for t in *roots
    out[#out + 1] = t if t > 0 and t < 1
  out

-- Markings.ts:786
slurPointOnNote = (ctxt, note, mark) ->
  shift = (if mark.shift == 0 then 0 elseif mark.shift == 1 then 1 else 0.5)
  x = note.neume.bounds.x + note.bounds\right! - shift * ctxt.staffInterval
  y = ctxt\calculateHeightFromStaffPosition note.staffPosition + (if mark.isAbove then 0.904 else -1.375)
  { :x, :y }

-- Markings.ts:736
Slur = oop.extend SvgShape, {
  svgTag: "path"
  init: (self, ctxt, x0, y0, x1, y1, isAbove) ->
    ChantLayoutElement.init self
    self.isAbove = isAbove
    self.start = { x: x0, y: y0 }
    self.end = { x: x1, y: y1 }
    { c1, c2 } = self\getControlPoints(ctxt, true)
    ts = { 0, 1 }
    for t in *cubicTurningPoints(x0, c1.x, c2.x, x1)
      ts[#ts + 1] = t
    for t in *cubicTurningPoints(y0, c1.y, c2.y, y1)
      ts[#ts + 1] = t
    xs = {}
    ys = {}
    for t in *ts
      p = self\pointOnOuterCurve ctxt, t
      xs[#xs + 1] = p.x
      ys[#ys + 1] = p.y
    pen = self\getPenWidth(ctxt) / 2
    self.bounds.x = js.jsmin unpack(xs)
    self.bounds.y = js.jsmin(unpack(ys)) - pen
    self.bounds.width = js.jsmax(unpack(xs)) - self.bounds.x
    self.bounds.height = js.jsmax(unpack(ys)) + pen - self.bounds.y
  getControlPoints: (self, ctxt, outer) ->
    length = js.jshypot self.end.x - self.start.x, self.end.y - self.start.y
    length = 1 if length == 0
    ux = (self.end.x - self.start.x) / length
    uy = (self.end.y - self.start.y) / length
    direction = if self.isAbove then 1 else -1
    nx = uy * direction
    ny = -ux * direction
    offset = (if outer then 0.22 else 0.2) * (1000 / 157.5) * ctxt.staffInterval
    out = {}
    for t in *{ 0.3, 0.7 }
      out[#out + 1] = {
        x: self.start.x + t * length * ux + offset * nx
        y: self.start.y + t * length * uy + offset * ny
      }
    out
  pointOnOuterCurve: (self, ctxt, t) ->
    { c1, c2 } = self\getControlPoints ctxt, true
    bezier = (p0, p1, p2, p3) ->
      (1 - t) ^ 3 * p0 + 3 * (1 - t) ^ 2 * t * p1 + 3 * (1 - t) * t ^ 2 * p2 + t ^ 3 * p3
    {
      x: bezier self.start.x, c1.x, c2.x, self.end.x
      y: bezier self.start.y, c1.y, c2.y, self.end.y
    }
  getPenWidth: (self, ctxt) -> 0.074 * ctxt.staffInterval
  getSvgProps: (self, ctxt) ->
    { c1, c2 } = self\getControlPoints ctxt, false
    { d1, d2 } = self\getControlPoints ctxt, true
    point = (p) -> js.tofixed(p.x, 2) .. " " .. js.tofixed(p.y, 2)
    first = {}
    for p in *{ c1, c2, self.end }
      first[#first + 1] = point p
    second = {}
    for p in *{ d2, d1, self.start }
      second[#second + 1] = point p
    A "d", "M " .. point(self.start) .. " C " .. table.concat(first, " ") ..
      " C " .. table.concat(second, " ") .. " Z",
      "fill", ctxt.neumeLineColor, "stroke", ctxt.neumeLineColor,
      "stroke-width", self\getPenWidth(ctxt), "stroke-linejoin", "round", "class", "slur"
}
Slur.cubicTurningPoints = cubicTurningPoints
Slur.pointOnNote = slurPointOnNote

-- Markings.ts:868
BraceShape = { RoundBrace: 0, CurlyBrace: 1, AccentedCurlyBrace: 2 }
-- Markings.ts:876
BraceAttachment = { Left: 0, Right: 1 }

-- Markings.ts:885
BracePoint = oop.extend ChantLayoutElement, {
  init: (self, note, isAbove, shape, attachment) ->
    ChantLayoutElement.init self
    self.note = note
    self.isAbove = isAbove
    self.shape = shape
    self.attachment = attachment
  getAttachmentX: (self, note) ->
    note = self.note if note == nil
    if self.attachment == BraceAttachment.Left
      return ((if note.neume then note.neume.bounds.x else 0)) + note.bounds.x
    else
      return ((if note.neume then note.neume.bounds.x else 0)) + note.bounds\right!
}

return {
  :Accent, :MusicaFicta, :HorizontalEpisemaAlignment, :HorizontalEpisema
  :Ictus, :Mora, :NoteBracket, :Slur, :BracePoint, :BraceShape, :BraceAttachment
  :ledgerLinePosition, :cubicTurningPoints, :isInclinatumGlyph
}
