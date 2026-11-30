-- Port of ledgerLines.ts (40a2f01): Gregorio's ledger lines and stem queues.

js = require "exsurge.js"
bit = require "bit"

-- ledgerLines.ts:21
LedgerLineSpecificity = {
  Supposed: 0
  Explicit: 1
  Drawn: 2
  ExplicitlyDrawn: 3
}

-- ledgerLines.ts:59
ledgerLineOverhang = 1.0157
-- ledgerLines.ts:64
custosLedgerLineOverhang = 0.6347

-- ledgerLines.ts:67
drawsLedgerLine = (state) ->
  js.truthy(state) and state.line and bit.band(state.specificity, LedgerLineSpecificity.Drawn) != 0

-- ledgerLines.ts:72
hasDrawnLedgerLine = (item, isAbove) ->
  js.truthy(item.ledgerLineState) and drawsLedgerLine(item.ledgerLineState[if isAbove then "above" else "below"])

-- ledgerLines.ts:80
isOnOrBeyond = (staffPosition, ledgerLine, isAbove) ->
  if isAbove then staffPosition >= ledgerLine - 0.9 else staffPosition <= ledgerLine + 0.9

-- ledgerLines.ts:83
isBeyond = (staffPosition, ledgerLine, isAbove) ->
  if isAbove then staffPosition > ledgerLine + 0.9 else staffPosition < ledgerLine - 0.9

-- ledgerLines.ts:88
setLedgerLine = (state, specificity, line) ->
  if specificity > state.specificity
    state.line = line
    state.specificity = specificity

-- ledgerLines.ts:101
extendsLedgerLine = (item, nxt, ledgerLine, isAbove) ->
  return true if nxt.staffPosition < item.staffPosition
  if isAbove
    isBeyond(nxt.staffPosition, ledgerLine, true) and not isOnOrBeyond(item.staffPosition, ledgerLine, true)
  else
    not isOnOrBeyond(nxt.staffPosition, ledgerLine, false) and isBeyond(item.staffPosition, ledgerLine, false)

-- ledgerLines.ts:111
runLedgerLines = (items, ledgerLine, isAbove) ->
  side = if isAbove then "above" else "below"
  extend = (item, nxt) ->
    extended = extendsLedgerLine item, nxt, ledgerLine, isAbove
    if extended
      item.ledgerLineState[side] = { line: true, specificity: LedgerLineSpecificity.Drawn }
    extended
  stack = {}
  running = false
  previous = nil
  for item in *items
    state = item.ledgerLineState[side]
    if bit.band(state.specificity, LedgerLineSpecificity.Drawn) != 0
      if state.line
        after = item
        while true
          before = table.remove stack
          break unless before and extend(before, after)
          after = before
        running = true
      else
        running = false
      stack = {}
    elseif running
      if not extend item, previous
        stack[#stack + 1] = item
        running = false
    else
      stack[#stack + 1] = item
    previous = item

-- ledgerLines.ts:235
sideCode = (side) ->
  bit.bor(if side.line then 1 else 0, bit.lshift(side.specificity, 1))

-- ledgerLines.ts:230
stateCode = (state) ->
  return -1 unless state
  bit.bor(sideCode(state.above), bit.lshift(sideCode(state.below), 8))

-- ledgerLines.ts:150
determineLedgerLines = (ctxt, notations) ->
  above = ctxt.staffLineCount * 2 + 1
  below = -1
  open = { above: false, below: false }
  elements = {}
  allItems = {}
  owners = {}
  previousStates = {}

  for notation in *notations
    if not notation.continuesElement or notation.firstOfParentheses or
        not (notation.isNeume or notation.isAccidental) or #elements == 0
      elements[#elements + 1] = {}
    items = nil
    if notation.isAccidental
      items = { notation }
    elseif notation.isNeume
      items = notation.notes or {}
    else
      items = {}

    for i = 1, #items
      item = items[i]
      if i > 1 and item.startsElement
        elements[#elements + 1] = {}
      allItems[#allItems + 1] = item
      owners[#owners + 1] = notation
      previousStates[#previousStates + 1] = stateCode item.ledgerLineState
      note = if notation.isNeume then item else nil
      lines = (note and note.customLedgerLines) or {}
      for line in *lines
        if line.before and line.kind != "fixed"
          open[if line.isAbove then "above" else "below"] = line.kind == "start"

      state = item.ledgerLineState
      unless state
        state = {
          above: { line: false, specificity: LedgerLineSpecificity.Supposed }
          below: { line: false, specificity: LedgerLineSpecificity.Supposed }
        }
      state.above.line = false
      state.below.line = false
      state.above.specificity = LedgerLineSpecificity.Supposed
      state.below.specificity = LedgerLineSpecificity.Supposed
      if isOnOrBeyond item.staffPosition, above, true
        setLedgerLine state.above, LedgerLineSpecificity.Drawn, true
      elseif open.above
        setLedgerLine state.above, LedgerLineSpecificity.Explicit, true
      if isOnOrBeyond item.staffPosition, below, false
        setLedgerLine state.below, LedgerLineSpecificity.Drawn, true
      elseif open.below
        setLedgerLine state.below, LedgerLineSpecificity.Explicit, true
      if note
        if note.highLedgerLine != nil
          setLedgerLine state.above, LedgerLineSpecificity.Explicit, note.highLedgerLine
        if note.lowLedgerLine != nil
          setLedgerLine state.below, LedgerLineSpecificity.Explicit, note.lowLedgerLine
        if note.ledgerLineAbove != nil
          setLedgerLine state.above, LedgerLineSpecificity.ExplicitlyDrawn, note.ledgerLineAbove
        if note.ledgerLineBelow != nil
          setLedgerLine state.below, LedgerLineSpecificity.ExplicitlyDrawn, note.ledgerLineBelow
      item.ledgerLineState = state
      elements[#elements][#elements[#elements] + 1] = item

      for line in *lines
        if not line.before and line.kind != "fixed"
          open[if line.isAbove then "above" else "below"] = line.kind == "start"

  for items in *elements
    runLedgerLines items, above, true
    runLedgerLines items, below, false

  for i = 1, #allItems
    if stateCode(allItems[i].ledgerLineState) != previousStates[i]
      owners[i].needsLayout = true

-- ledgerLines.ts:241
StemQueue = {
  OnSpaceBelowBottomLine: 0
  OnSpaceAboveBottomLine: 1
  OnBottomLine: 2
  OnLineAboveBottomLine: 3
}

-- ledgerLines.ts:254
stemQueue = (note, queueNote, adjustment) ->
  queueNote = note if queueNote == nil
  adjustment = 0 if adjustment == nil
  position = note.staffPosition + adjustment + 2
  return nil if position != js.jsround(position)
  lowLedgerLine = js.truthy(queueNote.ledgerLineState) and queueNote.ledgerLineState.below.line
  switch position
    when 0 then StemQueue.OnSpaceBelowBottomLine
    when 1 then StemQueue.OnBottomLine
    when 2 then if lowLedgerLine then StemQueue.OnSpaceAboveBottomLine else StemQueue.OnSpaceBelowBottomLine
    when 3 then if lowLedgerLine then StemQueue.OnLineAboveBottomLine else StemQueue.OnBottomLine
    else if js.jsmod(position, 2) != 0 then StemQueue.OnLineAboveBottomLine else StemQueue.OnSpaceAboveBottomLine

return {
  :LedgerLineSpecificity, :ledgerLineOverhang, :custosLedgerLineOverhang
  :drawsLedgerLine, :hasDrawnLedgerLine, :isOnOrBeyond, :determineLedgerLines
  :stateCode, :StemQueue, :stemQueue
}
