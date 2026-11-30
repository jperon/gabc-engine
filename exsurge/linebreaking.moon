-- Port of Exsurge.Chant.LineBreaking.ts (40a2f01).
--
-- The TeX-style optimal line breaker is not ported yet: the default
-- "greedy" breaking (ChantLine.buildFromChantNotationIndex) is.  Setting
-- ctxt.lineBreaking to "optimal" raises.

js = require "exsurge.js"

-- LineBreaking.ts:58
penalties = {
  endOfWord: -100
  endOfSyllable: -50
  endOfElement: -50
  afterBar: -200
  clefChange: -200
}
-- LineBreaking.ts:66
infinitePenalty = 10000
-- LineBreaking.ts:77
overlongAreaPenalty = 5000
-- LineBreaking.ts:82
pretolerance = 100
tolerance = 9000
looseness = -1
linePenalty = 10
adjDemerits = 10000
infiniteBadness = 10000
infinitelyLoose = js.jscbrt infiniteBadness / 100
veryLoose = 0
loose = 1
decent = 2
tight = 3
wordStretch = 0.05 / 0.287
barStretch = 0.22787 / 0.287
unbreakableSyllableNotes = 10
unbreakableInitialNotes = 4
unbreakableFinalNotes = 4

-- LineBreaking.ts:192
readFrom = (start) -> math.max 0, start - 1

-- LineBreaking.ts:193
readTo = (last, notationCount) -> math.min notationCount, last + 3

-- LineBreaking.ts:221
isReadUpToDate = (notations, startIndex, line) ->
  read = line.read
  if line.toEnd != (startIndex + #read == #notations) or startIndex + #read > #notations
    return false
  for k = 1, #read
    notation = notations[startIndex + k]
    if notation != read[k] or notation.layoutId != line.layoutIds[k]
      return false
  ends = line.translationEnds
  k = 1
  while k <= #ends
    if ends[k].translationText[1].endNeume != ends[k + 1]
      return false
    k += 2
  true

-- LineBreaking.ts:317
contextState = { currNotationIndex: true, textMetricsCacheSize: true, minLyricWordSpacingRatio: true }

-- LineBreaking.ts:240
layoutSettings = (score, ctxt) ->
  settings = { "useDropCap=" .. js.jsstring(score.useDropCap) }
  for key, value in pairs ctxt
    if type(value) != "table" and type(value) != "function" and not contextState[key]
      settings[#settings + 1] = key .. "=" .. js.jsstring(value)
  table.concat settings, ";"

-- LineBreaking.ts:334
LineBreaker = {}
LineBreaker.__index = LineBreaker
LineBreaker.new = (score, ctxt, width) ->
  setmetatable { score: score, ctxt: ctxt, width: width, extraLines: 2, plannedEnds: {}, touchedFrom: math.huge }, LineBreaker

-- LineBreaking.ts:387
LineBreaker.plannedEnd = (self, lineIndex, start) ->
  error "mise en page optimale non portée"

LineBreaker.plannedEnds = (self) -> self.plannedEnds

return {
  :penalties, :infinitePenalty, :overlongAreaPenalty, :pretolerance, :tolerance
  :looseness, :linePenalty, :adjDemerits, :infiniteBadness, :infinitelyLoose
  :veryLoose, :loose, :decent, :tight, :wordStretch, :barStretch
  :unbreakableSyllableNotes, :unbreakableInitialNotes, :unbreakableFinalNotes
  :readFrom, :readTo, :isReadUpToDate, :layoutSettings, :LineBreaker
}
