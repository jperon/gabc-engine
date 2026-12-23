-- Port of Exsurge.Chant.LineBreaking.ts (40a2f01).
--
-- TeX's line breaking, as Gregorio does it: the breaks of the whole score are
-- chosen together by demerits, with penalties where Gregorio puts them.  The
-- default "greedy" breaking (ChantLine.buildFromChantNotationIndex) is in
-- chantline.moon; this is the "optimal" mode (ctxt.lineBreaking == "optimal").

js = require "exsurge.js"
R = require "exsurge.regex"
bit = require "bit"
CT = require "exsurge.chantconst"
B = require "exsurge.barbreak"
{ :NoteShape } = CT
D = require "exsurge.drawing"
Glyphs = require "exsurge.glyphs"
C = require "exsurge.chant"
{ :ChantLineBreak, :TextOnly } = C
S = require "exsurge.signs"
{ :Custos } = S
CL = require "exsurge.chantline"
{ :ChantLine, :allowsCustosBefore, :copyBeginningLyrics, :goesBelowLyrics
  :isClass, :isClefLineBreak, :isHiddenAccidental, :isTextOnlyBeforeDivider, :resetNotation
  :startsTextOnlyLine, :startsWordWithLyrics, :breakableSpaceRegex
  :isUnbreakableBefore, :noteCounts, :splitCandidates, :hasVerseSign } = CL
{ :LyricArray } = D

-- LineBreaking.ts:58
penalties = {
  endOfWord: -100
  endOfSyllable: -50
  -- Césure à l'intérieur d'une syllabe GABC (option hyphenate_within_syllables) :
  -- pénalité dédiée, entre endOfSyllable et endOfElement dans getPenalty.
  intraSyllable: -75
  endOfElement: -50
  afterBar: -200
  clefChange: -200
}
-- Extension locale : préférence de coupure après une barre, graduée par
-- importance. ctxt.barBreakPreference = 0 garde la pénalité fixe -200
-- d'exsurge amont ; 1 (défaut) multiplie par le poids de la barre ; au-delà,
-- la préférence est renforcée (voir docs/agents/linebreaking.md). Les poids
-- sont partagés avec le découpeur glouton via exsurge/barbreak.moon.
barBreakWeights = B.weights
barBreakWeight = B.weight
barBreakPenalty = (ctxt, divider) ->
  base = penalties.afterBar
  preference = math.max 0, ctxt.barBreakPreference or 0
  return base if preference == 0
  base * (1 + preference * (barBreakWeight(divider) - 1))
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
-- LineBreaking.ts:129
lineEndSize = 8
endAt = 0
rightAt = 1
rightWithCustosAt = 2
reachAt = 3
shrinkAt = 4
stretchAt = 5
penaltyAt = 6
flagsAt = 7
custosKinds = { "never", "allowed", "always", "own" }
custosMask = 3
nextStartsWordFlag = 4
raggedFlag = 8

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

-- LineBreaking.ts:240
contextState = { currNotationIndex: true, textMetricsCacheSize: true, minLyricWordSpacingRatio: true }

-- LineBreaking.ts:240
layoutSettings = (score, ctxt) ->
  settings = { "useDropCap=" .. js.jsstring(score.useDropCap) }
  for key, value in pairs ctxt
    if type(value) != "table" and type(value) != "function" and not contextState[key]
      settings[#settings + 1] = key .. "=" .. js.jsstring(value)
  table.concat settings, ";"

-- LineBreaking.ts:334
-- the last layouts' trial lines and plans, by score (a WeakMap upstream)
trialLines = setmetatable {}, __mode: "k"

cloneStretch = (stretch) ->
  {
    prev: stretch.prev
    prevLyrics: { unpack stretch.prevLyrics }
    accidental: stretch.accidental
    sum: stretch.sum
    custos: stretch.custos
    sumWithoutCustos: stretch.sumWithoutCustos
  }

copyList = (list) -> { unpack list }

LineBreaker = {}
LineBreaker.__index = LineBreaker
LineBreaker.new = (score, ctxt, width) ->
  setmetatable {
    :score, :ctxt, :width
    areaLine: ChantLine.new score
    extraLines: 2
    plannedEnds: {}
    lineEnds: {}
    touchedFrom: math.huge
  }, LineBreaker

-- LineBreaking.ts:387
LineBreaker.plannedEnd = (self, lineIndex, start) ->
  key = lineIndex .. ":" .. start
  if self.plannedEnds[key] == nil and not (lineIndex == 0 and start == 0 and self\planAgain!)
    activeClef = self.ctxt.activeClef
    ok, err = pcall -> self\plan lineIndex, start
    self.ctxt.activeClef = activeClef
    error err unless ok
  self.plannedEnds[key]

-- LineBreaking.ts:401
LineBreaker.planAgain = (self) ->
  cache = self\getTrialLines!
  score = self.score
  notations = score.notations
  extent = self\getLineExtent 0, 0
  key = table.concat {
    js.numstr self.width
    js.numstr(extent.staffLeft) .. "," .. js.numstr(extent.paddingLeft) .. "," .. js.numstr(extent.staffRight)
    js.numstr score\linesBesideDropCap!
    js.numstr self.extraLines
  }, ";"
  translationEnds = {}
  for i, notation in ipairs notations
    endNeume = notation.translationText and notation.translationText[1] and notation.translationText[1].endNeume
    translationEnds[i] = endNeume
  same = (plan) ->
    return false unless plan.key == key
    return false unless plan.startingClef == score.startingClef
    return false unless #plan.notations == #notations
    for k = 1, #notations
      notation = notations[k]
      return false unless notation == plan.notations[k] and notation.layoutId == plan.layoutIds[k] and
        translationEnds[k] == plan.translationEnds[k]
    true
  plan = nil
  for candidate in *cache.plans
    if same candidate
      plan = candidate
      break
  if plan
    self.plannedEnds = plan.plannedEnds
    return true
  kept = {}
  for candidate in *cache.plans
    kept[#kept + 1] = candidate if candidate.key != key
  if #kept >= 1 then kept = { kept[#kept] }
  kept[#kept + 1] = {
    :key
    startingClef: score.startingClef
    notations: copyList notations
    layoutIds: [notation.layoutId for notation in *notations]
    :translationEnds
    plannedEnds: self.plannedEnds
  }
  cache.plans = kept
  false

-- LineBreaking.ts:458
LineBreaker.plan = (self, lineIndex, start) ->
  final = nil
  reached = nil
  for threshold in *{ pretolerance, tolerance, math.huge }
    result = self\findBreaks lineIndex, start, threshold
    best, bestLooser, farthest = result.best, result.bestLooser, result.farthest
    reached = farthest
    final = (bestLooser or best) if best
    break if bestLooser or (best and threshold >= tolerance)
  node = final or reached
  path = {}
  while node and node.previous
    table.insert path, 1, node
    node = node.previous
  previousEnd = start
  for node in *path
    self.plannedEnds[node.previous.line .. ":" .. previousEnd] = node.position
    previousEnd = node.position

-- LineBreaking.ts:490
LineBreaker.findBreaks = (self, lineIndex, start, threshold) ->
  notations = self.score.notations
  nodes = {}
  startNode = { position: start, line: lineIndex, fitness: decent, demerits: 0, previous: nil }
  nodes[start + 1] = { startNode }
  farthest = startNode
  besideDropCap = self.score\linesBesideDropCap!
  position = start
  while position < #notations
    here = nodes[position + 1]
    if here
      nodes[position + 1] = nil
      fewestLines = math.huge
      leastDemerits = {}
      fits = {}
      fitted = nil
      for node in *here
        if node.line >= besideDropCap
          fewestLines = math.min fewestLines, node.line
          least = leastDemerits[node.fitness]
          if not least or node.demerits < least.demerits
            leastDemerits[node.fitness] = node
      for node in *here
        if node.line >= besideDropCap and node.line > fewestLines + self.extraLines
          close = false
          for _, least in pairs leastDemerits
            if math.abs(node.line - least.line) <= self.extraLines
              close = true
              break
          continue unless close
        if node.position > farthest.position or
            (node.position == farthest.position and node.demerits < farthest.demerits)
          farthest = node
        lineEnds = self\getLineEnds node.line, position
        if lineEnds != fitted
          fitted = lineEnds
          fits = self\fitLineEnds position, lineEnds, threshold
        f = 1
        while f <= #fits
          endIndex = fits[f]
          fitness = fits[f + 1]
          demerits = fits[f + 2]
          demerits += adjDemerits if math.abs(fitness - node.fitness) > 1
          if endIndex == #notations and position > 0 and not self\startsWord(position)
            demerits += self.ctxt.finalHyphenDemerits
          demerits = node.demerits + demerits
          lineIndexThere = node.line + 1
          there = nodes[endIndex + 1]
          unless there
            there = {}
            nodes[endIndex + 1] = there
          k = 1
          while k <= #there and (there[k].line != lineIndexThere or there[k].fitness != fitness)
            k += 1
          if k > #there or demerits < there[k].demerits
            there[k] = { position: endIndex, line: lineIndexThere, :fitness, :demerits, previous: node }
          f += 3
    position += 1

  ends = nodes[#notations + 1] or {}
  best = nil
  bestLooser = nil
  for node in *ends
    best = node if not best or node.demerits < best.demerits
  for node in *ends
    if node.line - best.line == looseness and (not bestLooser or node.demerits < bestLooser.demerits)
      bestLooser = node
  { :best, :bestLooser, :farthest }

-- LineBreaking.ts:566
LineBreaker.fit = (self, ends, k, hasCustos, threshold) ->
  flags = ends[k + flagsAt]
  badness = nil
  fitness = nil
  space = self.width - ends[k + (if hasCustos then rightWithCustosAt else rightAt)]
  space = 0 if math.abs(space) < 0.5
  if space >= 0
    stretch = ends[k + stretchAt]
    if hasCustos and bit.band(flags, nextStartsWordFlag) != 0
      stretch += wordStretch * self.ctxt.staffInterval
    if bit.band(flags, raggedFlag) != 0 or space == 0
      badness = 0
    elseif stretch <= 0
      badness = infiniteBadness
    else
      badness = math.min infiniteBadness, 100 * (space / stretch) ^ 3
    if threshold == math.huge and badness >= infiniteBadness
      loosest = infinitelyLoose * math.max(stretch, wordStretch * self.ctxt.staffInterval)
      badness = infiniteBadness * math.max(1, space / loosest)
    fitness = if badness > 99 then veryLoose elseif badness > 12 then loose else decent
  else
    shrink = ends[k + shrinkAt]
    return nil if -space > shrink
    badness = 100 * (-space / shrink) ^ 3
    fitness = if badness > 12 then tight else decent
  return nil if badness > threshold
  { :badness, :fitness }

-- LineBreaking.ts:620
LineBreaker.fitLineEnds = (self, start, ends, threshold) ->
  fits = {}
  k = 1
  while k <= #ends and not (ends[k + reachAt] > self.width)
    endIndex = start + ends[k + endAt]
    penalty = ends[k + penaltyAt]
    if penalty > -infinitePenalty
      blocked = self\isBlockedAt endIndex
      if blocked == true
        k += lineEndSize
        continue
      penalty += overlongAreaPenalty if blocked == "overlongArea"
    fit = self\fit ends, k, self\hasCustos(bit.band(ends[k + flagsAt], custosMask), endIndex), threshold
    unless fit
      k += lineEndSize
      continue
    demerits = linePenalty + fit.badness
    demerits = if demerits >= 10000 and threshold < math.huge then 100000000 else demerits * demerits
    if penalty > 0
      demerits += penalty * penalty
    elseif penalty > -infinitePenalty
      demerits -= penalty * penalty
    fits[#fits + 1] = endIndex
    fits[#fits + 1] = fit.fitness
    fits[#fits + 1] = demerits
    k += lineEndSize
  fits

-- LineBreaking.ts:641
LineBreaker.getLineExtent = (self, lineIndex, start) ->
  score = self.score
  lineIndex = 0 if start == 0
  extent = score\lineExtent self.ctxt, lineIndex, self.width
  paddingLeft = if lineIndex == 0 and score.dropCap
    score.dropCap\paddingLeftFor extent.left
  else
    0
  { staffLeft: extent.left, :paddingLeft, staffRight: extent.right }

-- LineBreaking.ts:653
LineBreaker.getLineEnds = (self, lineIndex, start) ->
  extent = self\getLineExtent lineIndex, start
  k = 1
  while k <= #self.lineEnds
    other = self.lineEnds[k].extent
    break if other.staffLeft == extent.staffLeft and other.paddingLeft == extent.paddingLeft and
      other.staffRight == extent.staffRight
    k += 1
  if k > #self.lineEnds
    self.lineEnds[#self.lineEnds + 1] = { :extent, ends: {} }
  ends = self.lineEnds[k].ends
  unless ends[start + 1]
    ends[start + 1] = self\getTrialLine(start, extent).ends
  ends[start + 1]

-- LineBreaking.ts:675
LineBreaker.getTrialLine = (self, start, extent) ->
  cache = self\getTrialLines!
  notation = self.score.notations[start + 1]
  lines = cache.lines[notation] or {}
  for k = #lines, 1, -1
    line = lines[k]
    if line.staffLeft == extent.staffLeft and line.paddingLeft == extent.paddingLeft and
        line.narrowest <= self.width and self.width <= line.widest and self\isUpToDate(line, start)
      return line
  laidOut = self\layOutLineFrom start, extent
  kept = {}
  for line in *lines
    if line.staffLeft != extent.staffLeft or line.paddingLeft != extent.paddingLeft or
        line.narrowest < laidOut.narrowest or line.widest > laidOut.widest
      kept[#kept + 1] = line
  if #kept > 3
    trimmed = {}
    for i = #kept - 2, #kept
      trimmed[#trimmed + 1] = kept[i]
    kept = trimmed
  kept[#kept + 1] = laidOut
  cache.lines[notation] = kept
  laidOut

-- LineBreaking.ts:702
LineBreaker.isUpToDate = (self, line, start) ->
  return false unless isReadUpToDate(self.score.notations, readFrom(start), line)
  clef = self\clefAt start
  clef == line.clef and clef.layoutId == line.clefLayoutId

-- LineBreaking.ts:711
LineBreaker.getTrialLines = (self) ->
  unless self.trialLines
    settings = self\getSettings!
    notations = self.score.notations
    self.trialLines = trialLines[self.score]
    unless self.trialLines and self.trialLines.settings == settings
      self.trialLines = { :settings, lines: {}, plans: {} }
      trialLines[self.score] = self.trialLines
    for notation in pairs self.trialLines.lines
      index = notation.notationIndex
      if index == nil or notations[index + 1] != notation
        self.trialLines.lines[notation] = nil
  self.trialLines

-- LineBreaking.ts:725
LineBreaker.getSettings = (self) -> layoutSettings self.score, self.ctxt

-- Étapes nommées de LineBreaker.layOutLineFrom : ouverture de la ligne, clé de
-- départ, suivi des traductions et encre atteinte.

-- Ligne neuve bornée à l'étendue demandée.
beginLine = (self, start, extent) ->
  line = ChantLine.new self.score
  line.notationsStartIndex = start
  line.staffLeft = extent.staffLeft
  line.paddingLeft = extent.paddingLeft
  line.staffRight = extent.staffRight
  line.extraTextOnlyIndex = nil
  line.extraTextOnlyLyricIndex = 0
  line

-- Clé de départ de la ligne (clone posé à gauche), notation courante et index
-- de la première notation à poser ; les paroles de début viennent de la
-- notation précédente.
placeStartingClef = (self, ctxt, line, start) ->
  notations = self.score.notations
  beginningLyrics = if start > 0 then copyBeginningLyrics(ctxt, notations[start]) else nil
  i = start
  clef = self\clefAt start
  ctxt.activeClef = clef
  startsWithClefChange = clef == notations[i + 1]
  if startsWithClefChange
    i += 1 if isClefLineBreak notations, i
    i += 1
    line.notationsStartIndex = i
  line.startingClef = ctxt.activeClef\clone!
  line.startingClef\performLayout ctxt
  if ctxt.clefVisibility != "visible" and not startsWithClefChange
    line.startingClef\hide ctxt
  line.startingClef.bounds.x = line.staffLeft
  curr = line.startingClef
  LyricArray.setNotation beginningLyrics, curr if beginningLyrics
  LyricArray.mergeIn line.lastLyrics, curr.lyrics if curr\hasLyrics!
  i, curr, clef

-- Traduction en cours : la fin d'une traduction la clôt, son début l'ouvre, et
-- chaque traduction rencontrée note ses deux bornes. Rend le début courant.
trackTranslation = (curr, translationStart, translationEnds) ->
  if translationStart and curr == translationStart.translationText[1].endNeume
    translationStart = nil
  elseif curr.translationText and #curr.translationText > 0 and curr.translationText[1].endNeume
    translationStart = curr
  if curr.translationText and #curr.translationText > 0
    translationEnds[#translationEnds + 1] = curr
    translationEnds[#translationEnds + 1] = curr.translationText[1].endNeume
  translationStart

-- Encre atteinte par la ligne : bord droit de la notation (paroles comprises)
-- moins l'espace condensable. Rend l'encre et si elle dépasse la portée.
updateReach = (line, curr, condensableSpaces, reach) ->
  right = curr.bounds\right!
  if curr\hasLyrics!
    right = math.max right, LyricArray.getRight(curr.lyrics, false, true)
  reach = math.max reach, right - condensableSpaces.sum
  reach, reach > line.staffRight

-- LineBreaking.ts:735
LineBreaker.layOutLineFrom = (self, start, extent) ->
  self.touchedFrom = math.min self.touchedFrom, start - 1
  ctxt = self.ctxt
  score = self.score
  notations = score.notations
  ends = {}
  line = beginLine self, start, extent
  i, curr, clef = placeStartingClef self, ctxt, line, start
  condensableSpaces = { sum: 0 }
  stretch = { prev: nil, prevLyrics: {}, accidental: nil, sum: 0, custos: nil, sumWithoutCustos: 0 }
  prevNeume = curr
  translationStart = nil
  reach = -math.huge
  laidOut = start - 1
  widest = math.huge
  fitted = false
  -- Un saut de ligne avant toute note ne crée pas de système (Gregorio
  -- refuse un saut de ligne sur la première syllabe).
  hasNotesOnLine = false
  translationEnds = {}
  addLineEnd = (endIndex, penalty, ragged) ->
    self\addLineEnd ends, start, line, endIndex, condensableSpaces.sum, reach, stretch, penalty, ragged
  beforeTextOnly = nil
  beforeTextOnlyRun = nil

  while i < #notations
    unless isHiddenAccidental(curr) or isClass(curr, TextOnly)
      prevNeume = curr
    curr = notations[i + 1]
    below = line.extraTextOnlyIndex != nil

    if line.numNotationsOnLine > 0
      if isClefLineBreak notations, i
        line.clefLineBreak = notations[i + 2]
        addLineEnd i, -infinitePenalty, not line.clefLineBreak.justify
        break
      unless below and isClass(curr, TextOnly)
        penalty = self\getPenalty i, translationStart
        addLineEnd i, penalty, false if penalty < infinitePenalty
      if below and not isClass(curr, TextOnly) and not isClass(curr, ChantLineBreak) and
          not isClass(curr, Custos) and curr\hasLyrics!
        break

    resetNotation ctxt, curr
    hasNotesOnLine = true if curr.isNeume and curr.notes and #curr.notes > 0
    line\repeatVerseNumbers ctxt, i

    if curr.isAccidental and curr.soft
      curr\setHidden ctxt, not line\isSoftAccidentalVisible(i)
    elseif curr.isNeume
      line\spaceNeumeBeforeSoftAccidental ctxt, i

    if isClass(curr, TextOnly) and not below and ctxt.useExtraTextOnly
      beforeTextOnly = {
        index: i
        condensable: #condensableSpaces
        condensableSum: condensableSpaces.sum
        stretch: cloneStretch(stretch)
        lastLyrics: copyList(line.lastLyrics)
        :reach
        numNotationsOnLine: line.numNotationsOnLine
        :translationStart
        translationEnds: #translationEnds
      }
      if not beforeTextOnlyRun or not notations[beforeTextOnlyRun.index + 1]\hasLyrics!
        beforeTextOnlyRun = beforeTextOnly
    elseif not isClass(curr, TextOnly)
      beforeTextOnlyRun = nil

    goesBelow = not below and goesBelowLyrics(ctxt, notations, i, line.notationsStartIndex)
    fits = true
    if isHiddenAccidental curr
      curr.bounds.x = prevNeume.bounds\right! + prevNeume.calculatedTrailingSpace
    else
      fits = line\positionNotationElement ctxt, line.lastLyrics, prevNeume, curr,
        (if goesBelow then line.staffRight else math.huge),
        (if below then { sum: 0 } else condensableSpaces)
    if isClass(curr, TextOnly) and (#curr.lyrics == 1 or goesBelow)
      fitted = true
    laidOut = i

    if goesBelow and not fits
      fromRun = ctxt.startExtraTextOnlyFromFirst and beforeTextOnlyRun.index != line.notationsStartIndex
      restart = if fromRun then beforeTextOnlyRun else beforeTextOnly
      for j = #condensableSpaces, restart.condensable + 1, -1
        condensableSpaces[j] = nil
      condensableSpaces.sum = restart.condensableSum
      stretch = cloneStretch restart.stretch
      reach = restart.reach
      line.numNotationsOnLine = restart.numNotationsOnLine
      translationStart = restart.translationStart
      for j = #translationEnds, restart.translationEnds + 1, -1
        translationEnds[j] = nil
      line.extraTextOnlyIndex = restart.index
      line.extraTextOnlyLyricIndex = LyricArray.indexOfLyric curr.lyrics
      lyricsBefore = restart.lastLyrics
      unless fromRun
        lyricsBefore = {}
        k = restart.index - 1
        while k >= line.notationsStartIndex
          if notations[k + 1]\hasLyrics!
            lyricsBefore = copyList notations[k + 1].lyrics
            break
          k -= 1
      line.lastLyricsBeforeTextOnly = lyricsBefore
      line.lastLyrics = {}
      i = restart.index - 1
      i += 1
      continue

    LyricArray.mergeIn line.lastLyrics, curr.lyrics if curr\hasLyrics!

    translationStart = trackTranslation curr, translationStart, translationEnds

    line.numNotationsOnLine += 1
    self\addToStretch line, stretch, i unless below
    ctxt.activeClef = curr if curr.isClef

    if isClass(curr, ChantLineBreak) and hasNotesOnLine
      addLineEnd i + 1, -infinitePenalty, not curr.justify
      break

    if isClass(curr, Custos)
      line.custos = curr
    elseif curr.isNeume
      line.custos = nil

    if below and isClass(curr, TextOnly)
      i += 1
      continue
    reach, reachOverflow = updateReach line, curr, condensableSpaces, reach
    if reachOverflow
      widest = line.staffRight
      break
    i += 1

  if i == #notations
    addLineEnd #notations, -infinitePenalty, true

  fromIndex = readFrom start
  to = readTo laidOut, #notations
  read = {}
  for k = fromIndex + 1, to
    read[#read + 1] = notations[k]
  layoutIds = {}
  for notation in *read
    layoutIds[#layoutIds + 1] = notation.layoutId
  {
    staffLeft: extent.staffLeft
    paddingLeft: extent.paddingLeft
    :clef
    clefLayoutId: clef.layoutId
    :read
    :layoutIds
    toEnd: to == #notations
    :translationEnds
    widest: (if fitted then extent.staffRight else widest)
    narrowest: (if fitted then extent.staffRight else 0)
    ends: copyList ends
  }

-- LineBreaking.ts:827
LineBreaker.addToStretch = (self, line, stretch, index) ->
  notation = self.score.notations[index + 1]
  curr = notation
  if stretch.accidental
    curr = stretch.accidental
    stretch.accidental = nil
  elseif notation.isAccidental
    stretch.accidental = notation
    return
  prev = stretch.prev
  stretch.prev = notation
  return unless prev
  LyricArray.mergeIn stretch.prevLyrics, prev.lyrics
  return unless line\canJustifyBefore prev, curr, notation, index, stretch.prevLyrics
  amount = self\getStretchBefore curr
  if not notation\hasLyrics! and isClass(notation, Custos)
    stretch.custos = notation
    stretch.sumWithoutCustos = stretch.sum
  else
    stretch.sumWithoutCustos += amount
  stretch.sum += amount

-- LineBreaking.ts:855
LineBreaker.getStretchBefore = (self, notation) ->
  notations = self.score.notations
  index = notation.notationIndex or js.arr_indexof(notations, notation)
  nextToBar = notation.isDivider or (index > 0 and notations[index].isDivider)
  (if nextToBar then barStretch else wordStretch) * self.ctxt.staffInterval

-- LineBreaking.ts:861
LineBreaker.clefAt = (self, index) ->
  notation = self.score.notations[index + 1]
  if notation.isClef then notation else self\clefBefore index

-- LineBreaking.ts:867
LineBreaker.clefBefore = (self, index) ->
  unless self.clefs
    clef = self.score.startingClef
    self.clefs = {}
    for notation in *self.score.notations
      before = clef
      clef = notation if notation.isClef
      self.clefs[#self.clefs + 1] = before
  self.clefs[index + 1]

-- LineBreaking.ts:888
LineBreaker.getPenalty = (self, index, translationStart) ->
  notations = self.score.notations
  prev = notations[index]
  next = notations[index + 1]
  firstNote = next.notes and next.notes[1]
  if next.isDivider or isClass(next, Custos) or isClass(next, ChantLineBreak) or
      prev.firstWithNoWidth or translationStart or
      (firstNote and (firstNote.shape == NoteShape.Quilisma or firstNote.shape == NoteShape.Inclinatum)) or
      (prev.keepWithNext and not prev.allowLineBreakBeforeNext)
    return infinitePenalty
  return penalties.clefChange if next.isClef
  if prev.isDivider
    -- Un signe de verset suit la barre : pas de préférence de coupure entre
    -- eux (le ℣ se colle à la barre, GR 1961), la coupure reste possible
    -- mais au prix ordinaire d'une fin d'élément.
    return penalties.endOfElement if hasVerseSign self.ctxt, next
    return barBreakPenalty self.ctxt, prev
  if next.firstOfParentheses
    return if self\startsWord index then penalties.endOfWord else penalties.endOfSyllable
  lastNote = prev.notes and prev.notes[#prev.notes]
  if not prev.allowLineBreakBeforeNext or not lastNote or not R.test(breakableSpaceRegex, lastNote.sourceGabc)
    return infinitePenalty
  if self.ctxt.hyphenateWithinSyllables and next and next\hasLyrics!
    if splitCandidates self.ctxt, self.score, next, index
      return penalties.intraSyllable
  penalties.endOfElement

-- LineBreaking.ts:936
LineBreaker.isBlocked = (self, index) ->
  notations = self.score.notations
  prev = notations[index]
  next = notations[index + 1]
  if isTextOnlyBeforeDivider(notations, index) or startsTextOnlyLine(self.ctxt, notations, index) or
      self\leavesTooLittleForLastLine index
    return true
  inArea = self.areaLine\keepsInArea index - 1
  if inArea and not self\isOverlongArea(self\areaStart index - 1)
    return true
  return true if isUnbreakableBefore self.ctxt, self.score, index
  return "overlongArea" if inArea
  false

-- LineBreaking.ts:979
LineBreaker.areaStart = (self, index) ->
  while index > 0 and self.areaLine\keepsInArea(index - 1)
    index -= 1
  index

-- LineBreaking.ts:991
LineBreaker.isOverlongArea = (self, start) ->
  self.overlongAreas = {} unless self.overlongAreas
  overlong = self.overlongAreas[start]
  if overlong == nil
    last = start
    while self.areaLine\keepsInArea last
      last += 1
    lineIndex = if start == 0 then 0 else math.max(1, self.score\linesBesideDropCap!)
    ends = self\getLineEnds lineIndex, start
    overlong = true
    k = 1
    while k <= #ends and not (ends[k + reachAt] > self.width)
      if start + ends[k + endAt] > last
        overlong = false
        break
      k += lineEndSize
    self.overlongAreas[start] = overlong
  overlong

-- LineBreaking.ts:1019
LineBreaker.startsWord = (self, index) ->
  notations = self.score.notations
  prev = notations[index]
  next = notations[index + 1]
  if next.mapping and prev.mapping
    return next.mapping != prev.mapping
  startsWordWithLyrics next

-- LineBreaking.ts:1029
LineBreaker.leavesTooLittleForLastLine = (self, index) ->
  ctxt = self.ctxt
  return false unless js.truthy(ctxt.minSyllablesLastLine) and js.truthy(ctxt.minNotesLastLine)
  counts = self\getNoteCounts!
  counts.syllablesFrom[index + 1] < ctxt.minSyllablesLastLine and
    counts.notesFrom[index + 1] < ctxt.minNotesLastLine

-- LineBreaking.ts:1043
LineBreaker.getNoteCounts = (self) -> noteCounts self.score

-- LineBreaking.ts:1082
LineBreaker.addLineEnd = (self, ends, start, line, endIndex, shrink, reach, stretchable, penalty, ragged) ->
  ctxt = self.ctxt
  notations = self.score.notations
  last = notations[endIndex]
  if line.extraTextOnlyIndex != nil and isClass(last, TextOnly)
    last = notations[line.extraTextOnlyIndex]
  neumeRight = last.bounds\right! + last.calculatedTrailingSpace
  lastLyrics = line.lastLyricsBeforeTextOnly or line.lastLyrics
  lyricRight = if #lastLyrics > 0 then LyricArray.getRight(lastLyrics, true, true) else 0
  custos = "never"
  if line.custos
    custos = "own"
    neumeRight += line.custos.bounds.width + line.custos.leadingSpace
    if line.custos\hasLyrics!
      lyricRight = LyricArray.getRight(line.custos.lyrics, false, true)
  elseif endIndex < #notations
    custos = line\eolCustos ctxt
  right = math.max lyricRight, neumeRight
  next = notations[endIndex + 1]
  nextStartsWord = next and startsWordWithLyrics(next)
  rightWithCustos = if custos == "own"
    right
  else
    math.max lyricRight, neumeRight + Glyphs.CustosLong.bounds.width * ctxt.glyphScaling
  flags = bit.bor js.arr_indexof(custosKinds, custos),
    (if nextStartsWord then nextStartsWordFlag else 0),
    (if ragged then raggedFlag else 0)
  ends[#ends + 1] = endIndex - start
  ends[#ends + 1] = right
  ends[#ends + 1] = rightWithCustos
  ends[#ends + 1] = reach
  ends[#ends + 1] = shrink
  ends[#ends + 1] = self\getStretch line, stretchable
  ends[#ends + 1] = penalty
  ends[#ends + 1] = flags

-- LineBreaking.ts:1133
LineBreaker.getStretch = (self, line, stretchable) ->
  if stretchable.accidental
    stretch = 0
    line\findNeumesToJustify {}
    for notation in *line.toJustify
      stretch += self\getStretchBefore notation if notation
    return stretch
  if stretchable.custos and stretchable.custos == line.custos
    stretchable.sumWithoutCustos
  else
    stretchable.sum

-- LineBreaking.ts:1151
LineBreaker.getAfter = (self) ->
  self.after = { blocked: {}, custos: {} } unless self.after
  self.after

-- LineBreaking.ts:1158
LineBreaker.isBlockedAt = (self, endIndex) ->
  after = self\getAfter!
  value = after.blocked[endIndex]
  unless value
    blocked = self\isBlocked endIndex
    value = if blocked == true then 2 elseif blocked == "overlongArea" then 3 else 1
    after.blocked[endIndex] = value
  if value == 1 then false elseif value == 2 then true else "overlongArea"

-- LineBreaking.ts:1172
LineBreaker.hasCustos = (self, custos, endIndex) ->
  kind = custosKinds[custos + 1]
  return kind == "own" if kind == "own" or kind == "never"
  after = self\getAfter!
  notations = self.score.notations
  unless after.custos[endIndex]
    neume = false
    k = endIndex
    while k < #notations and not neume
      neume = notations[k + 1].isNeume and true or false
      k += 1
    after.custos[endIndex] = if not neume
      1
    elseif allowsCustosBefore(notations, endIndex)
      3
    else
      2
  if kind == "always" then after.custos[endIndex] > 1 else after.custos[endIndex] == 3

return {
  :penalties, :infinitePenalty, :overlongAreaPenalty, :pretolerance, :tolerance
  :looseness, :linePenalty, :adjDemerits, :infiniteBadness, :infinitelyLoose
  :veryLoose, :loose, :decent, :tight, :wordStretch, :barStretch
  :barBreakWeights, :barBreakPenalty
  :unbreakableSyllableNotes, :unbreakableInitialNotes, :unbreakableFinalNotes
  :readFrom, :readTo, :isReadUpToDate, :layoutSettings, :LineBreaker
}
