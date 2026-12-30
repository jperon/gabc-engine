-- Port of Exsurge.Chant.ChantLine.ts (40a2f01).

js = require "exsurge.js"
R = require "exsurge.regex"
oop = require "exsurge.oop"
bit = require "bit"
core = require "exsurge.core"
{ :Point, :Rect } = core
CT = require "exsurge.chantconst"
{ :NoteShape } = CT
D = require "exsurge.drawing"
{ :ChantLayoutElement, :CurlyBraceVisualizer, :GlyphCode, :joinFragments, :Lyric, :LyricArray
  :LyricType, :MarkingPositionHint, :RoundBraceVisualizer, :QuickSvg, :A, :put } = D
C = require "exsurge.chant"
{ :ChantLineBreak, :Note, :TextOnly } = C
M = require "exsurge.markings"
{ :BraceAttachment, :BracePoint, :BraceShape, :HorizontalEpisemaAlignment, :Slur, :ledgerLinePosition } = M
S = require "exsurge.signs"
{ :AccidentalType, :Custos, :DoubleBar, :FullBar } = S
B = require "exsurge.barbreak"
ledger = require "exsurge.ledgerlines"
{ :hasDrawnLedgerLine } = ledger
Glyphs = require "exsurge.glyphs"

isClass = (obj, cls) -> type(obj) == "table" and getmetatable(obj) == cls
half = (n) -> math.floor n / 2
-- Une notation porte-t-elle une note ? Un système sans aucune note (rubrique,
-- syllabes à notes vides, barres sans note) se grave en texte seul : pas de
-- portée, pas de clé, pas de custos automatique de fin de système. Voir
-- docs/agents/linebreaking.md.
-- Un custos compte comme une note : une notation explicite a(k+) est créée
-- comme Custos par le parseur (gabc.moon, atome « pitch+ »), son glyphe est
-- posé à une position de portée (signs.moon, Custos.performLayout) et sa
-- parole est gravée dans le même fragment. Sans ce classement, une ligne
-- de custos seuls tombait dans le chemin texte seul, qui ne dessine ni
-- portée ni clé et sautait le custos avec sa parole. Le custos automatique
-- de fin de système, lui, ne vit pas dans score.notations : il est tenu
-- par la ligne et annulé sur une ligne sans notes (buildFromChantNotationIndex),
-- donc ce classement ne le ressuscite pas sur une rubrique.
hasNote = (notation) ->
  (notation.isNeume and notation.notes and #notation.notes > 0) or
    isClass(notation, Custos)
rangeHasNotes = (notations, start, count) ->
  for i = start, start + count - 1
    return true if hasNote notations[i + 1]
  false
-- Profondeur sous la ligne de base que la police garantit, en fraction de
-- l'em : le descender du fichier, quand l'hôte le fournit sur l'objet de
-- police. La boîte mesurée ne suffit pas (l'hôte garde des métriques
-- verticales fixes pour l'espacement des paroles), et la frontière de
-- système posée sur elle coupe les jambages de Q, g, q et la virgule.
fontDescender = (ctxt, textStyle) ->
  return 0 unless textStyle and textStyle.font and ctxt.getFontForProperties
  font = ctxt\getFontForProperties {}, textStyle.font
  descender = font and font.descender
  if descender and descender > 0 then descender else 0
-- Extension locale, désactivée par défaut : une barre de division garde au
-- moins l'espace de son type (bar@... de GregorioTeX, voir
-- exsurge/dimensions.moon) après la notation précédente, y compris sous
-- compression de justification. `ctxt.minimumDividerSpace` l'active ; sans
-- lui, l'espace de barre ajouté reste entièrement compressible.
minimumDividerSpace = (ctxt, notation) ->
  return 0 unless ctxt.minimumDividerSpace
  S.barSpace ctxt, notation

-- Préférence de coupure après une barre dans le découpeur glouton : quand une
-- barre d'au moins une minor (poids >= 2) vient d'être posée et qu'il reste
-- moins de barBreakPreference × k × (poids − 1) de la largeur de portée, la
-- ligne se termine après la barre au lieu d'entamer le mot suivant. k = 0.1 :
-- à 1, minor ~ 10 %, maior ~ 20 %, finalis ~ 30 % ; à 0, jamais (comportement
-- historique exact). Voir docs/agents/linebreaking.md.
barBreakGreedyFactor = 0.1

-- ChantLine.ts:61
isHiddenAccidental = (notation) ->
  notation.isAccidental and notation.hidden and not notation\hasLyrics!

-- ChantLine.ts:68
startsWordWithLyrics = (notation) ->
  notation\hasLyrics! and
    (notation.lyrics[1].lyricType == LyricType.BeginningSyllable or
     notation.lyrics[1].lyricType == LyricType.SingleSyllable)

-- Début du mot qui contient la notation `index` (1-based dans
-- score.notations) : remonte les syllabes moyennes ou finales à travers les
-- notations sans paroles jusqu'à la syllabe initiale ou seule. nil quand le
-- mot a commencé sur un système précédent.
wordStartIndex = (score, index, lineStart) ->
  for k = index, lineStart + 1, -1
    notation = score.notations[k]
    if notation and startsWordWithLyrics notation
      return k
  nil

-- Préfixe rubriciel (℣., ℟., …) ou numéro de verset : le texte dessiné
-- avant la voyelle déborde à gauche de la note. Le premier span d'un signe
-- spécial porte la police des caractères spéciaux ; un signe seul (« * »,
-- « + ») n'a pas de texte après lui et n'est pas un préfixe.
hasLyricPrefix = (ctxt, lyric) ->
  return true if lyric\shownVerseNumber!
  spans = lyric.spans
  return false unless spans and #spans > 1
  props = spans[1]\mergedProperties!
  for pair in *ctxt.specialCharProperties
    if pair[1] == "font-family"
      for prop in *props
        return true if prop[1] == "font-family" and prop[2] == pair[2]
  false

-- Premier span d'un signe de verset (℣. / ℟.), ou nil. Le signe est reconnu
-- au caractère (littéral GABC) ou, quand le parseur l'a réduit à « V. »/« R. »,
-- à sa police de caractère spécial. Sert au recul du signe sous la barre.
verseSignSpan = (ctxt, lyric) ->
  spans = lyric.spans
  return nil unless spans and #spans > 0
  span = spans[1]
  text = span.text
  return nil unless text and text != ""
  first = js.charat16 text, 0
  return span if first == "℣" or first == "℟"
  return nil unless first == "V" or first == "R"
  props = span\mergedProperties!
  for pair in *ctxt.specialCharProperties
    if pair[1] == "font-family"
      for prop in *props
        return span if prop[1] == "font-family" and prop[2] == pair[2]
  nil

-- La première parole de `notation` commence-t-elle par un signe de verset
-- (℣./℟.) ? Le signe se colle à la barre qui le précède (GR 1961) : une
-- coupure de ligne entre les deux n'est jamais préférée.
hasVerseSign = (ctxt, notation) ->
  return false unless notation and notation\hasLyrics!
  verseSignSpan(ctxt, notation.lyrics[1]) != nil

-- ChantLine.ts:78
isClefLineBreak = (notations, index) ->
  js.truthy(notations[index + 1].isClef) and not notations[index + 1]\hasLyrics! and
    index + 1 < #notations - 1 and isClass(notations[index + 2], ChantLineBreak) and
    not notations[index + 2]\hasLyrics!

-- ChantLine.ts:89
isTextOnlyBeforeDivider = (notations, index) ->
  return false unless isClass notations[index + 1], TextOnly
  k = index + 1
  while k < #notations
    return true if notations[k + 1].isDivider
    return false unless isClass notations[k + 1], TextOnly
    k += 1
  false

-- Extension locale (hors exsurge amont, gregorio#1504) : une coupure de ligne
-- est-elle interdite entre notations[index] et notations[index + 1] ?
-- Un espace explicite du GABC se termine par « / », un blanc ou « /[n] ».
breakableSpaceRegex = R.compile [==[(?:\/|\s|\/\[-?(?:\d+\.?\d*|\.\d+)\])$]==], ""

-- Dernier espace neumatique de la source GABC, ou nil : blanc, /, //, /[n].
trailingSpace = (source) ->
  return nil unless source and source != ""
  m = source\match "(/%[%-?[%d%.]+%])$"
  return m if m
  source\match "([/ ]+)$"

-- Un espace précédé de « ! » est une colle (en GABC, « ! » devant un espace le
-- rend insécable) : ce n'est pas un point de coupure. `allowBreak` vient du
-- parseur (allowLineBreakBeforeNext) : /0, /! et /[n<=0] ne coupent pas non
-- plus.
isExplicitBreak = (source, allowBreak) ->
  space = trailingSpace source
  return false unless space and allowBreak
  before = #source - #space
  not (before > 0 and source\sub(before, before) == "!")

-- Frontière implicite (sans espace écrit) entre deux notes de même hauteur :
-- c'est la réserve d'unisson de la distropha. Étant à l'intérieur d'un neume,
-- celle-ci échappe à la justification ; à une frontière de notations, elle
-- doit donc survivre à la compression de ligne.
isImplicitUnisonBetween = (prev, next) ->
  return false unless prev and next
  lastNote = prev.notes and prev.notes[#prev.notes]
  firstNote = next.notes and next.notes[1]
  return false unless lastNote and firstNote
  return false unless lastNote.staffPosition == firstNote.staffPosition
  not isExplicitBreak(lastNote.sourceGabc or "", prev.allowLineBreakBeforeNext != false)

-- Minimum d'un écart entre deux notations. Toute frontière neumatique
-- (espace explicite « / », « // », blanc de mélisme, ou frontière implicite
-- entre deux éléments) garde au moins l'espace interneumatique ordinaire
-- (intraNeumeSpacing) : une coupure ne se comprime jamais sous la séparation
-- visuelle de deux neumes accolés de la même syllabe. Un « /0 » plus étroit
-- que cela garde sa largeur propre (on ne l'élargit pas). Le blanc vaut une
-- note entière : il garde la moitié de son excédent sur « / », pour ne jamais
-- finir à la largeur d'un « / ». La réserve d'unisson (frontière implicite
-- entre deux notes de même hauteur, même métrique que la distropha) vaut
-- aussi intraNeumeSpacing. nil quand l'écart peut se refermer entièrement.
minimumSpaceBetween = (ctxt, prev, curr) ->
  minimum = 0
  space = prev and prev.trailingSpace
  if space and type(space) == "table" and space.isNeumeSpace
    width = space(ctxt)
    floor = if space.code == " "
      math.min width, (width + ctxt.intraNeumeSpacing) / 2
    else
      math.min width, ctxt.intraNeumeSpacing
    minimum = math.max minimum, floor
  if isImplicitUnisonBetween prev, curr
    minimum = math.max minimum, ctxt.intraNeumeSpacing
  minimum > 0 and minimum or nil

-- Comptes de notes par syllabe (les groupes entre parenthèses du GABC) :
-- notesInSyllable[k] = total de la syllabe de la notation k,
-- notesBeforeInSyllable[k] = notes avant k dans cette syllabe,
-- syllablesFrom / notesFrom = reste du score depuis k (dernière ligne).
-- Porté de LineBreaking.ts:1043 pour être partagé par les deux découpeurs.
noteCounts = (score) ->
  unless score.noteCounts
    notations = score.notations
    n = #notations
    counts = {
      notesInSyllable: {}
      notesBeforeInSyllable: {}
      syllablesFrom: {}
      notesFrom: {}
    }
    for k = 0, n
      counts.syllablesFrom[k + 1] = 0
      counts.notesFrom[k + 1] = 0
    syllableStart = 0
    notes = 0
    endSyllable = (ending) ->
      for k = syllableStart, ending - 1
        counts.notesInSyllable[k + 1] = notes
    for k = 0, n - 1
      notation = notations[k + 1]
      if notation.firstOfParentheses and k > 0
        endSyllable k
        syllableStart = k
        notes = 0
      counts.notesBeforeInSyllable[k + 1] = notes
      notes += #notation.notes if notation.isNeume and notation.notes
    endSyllable n
    for k = n - 1, 0, -1
      notation = notations[k + 1]
      counts.syllablesFrom[k + 1] = counts.syllablesFrom[k + 2] + (if notation\hasLyrics! then 1 else 0)
      counts.notesFrom[k + 1] = counts.notesFrom[k + 2] + #(notation.notes or {})
    score.noteCounts = counts
  score.noteCounts

-- Signe de répétition (« ij. », « iij. » ; « ii. », « iii. » dans
-- l'orthographe de 1962) : il porte sur ce qui précède, donc ne commence
-- jamais une ligne.
ijRegex = R.compile [==[^(?:(?:i\.?)+j\.?|i{2,3}\.$)]==], ""
startsWithRepeatSign = (notation) ->
  notation\hasLyrics! and R.test ijRegex, notation.lyrics[1].text

isUnbreakableBefore = (ctxt, score, index) ->
  notations = score.notations
  prev = notations[index]
  next = notations[index + 1]
  return false unless prev and next
  return true if startsWithRepeatSign next
  -- \gresetunbreakablesyllablenotes : une syllabe courte reste entière et,
  -- sinon, les N premières et N dernières notes restent ensemble. Mêmes
  -- exclusions que le port amont (clé suivante, barre précédente, début de
  -- la syllabe suivante) ; une barre suivante est une coupure à elle seule.
  unless next.isClef or next.isDivider or prev.isDivider or next.firstOfParentheses
    counts = noteCounts score
    notes = counts.notesInSyllable[index + 1]
    before = counts.notesBeforeInSyllable[index + 1]
    if notes < ctxt.unbreakableSyllableNotes or
        before < ctxt.unbreakableInitialNotes or
        notes - before < ctxt.unbreakableFinalNotes
      return true
  -- Unisson (pressus) : deux notes consécutives de même hauteur dans une même
  -- syllabe ne se coupent pas. Un espace neumatique explicite (/, //, blanc,
  -- /[n>0]) reste un point de coupure permis, sauf précédé de « ! » ( !/ ,
  -- !// ). L'ictus ne change pas la hauteur : hgg'f reste insécable. Les
  -- strophæ suivent la même règle : sécables seulement avec un espace.
  return false if ctxt.unisonBreakBehavior == "breakable"
  lastNote = prev.notes and prev.notes[#prev.notes]
  firstNote = next.notes and next.notes[1]
  return false unless lastNote and firstNote
  return false unless prev.mapping and prev.mapping == next.mapping
  return false unless lastNote.staffPosition == firstNote.staffPosition
  explicitSpace = isExplicitBreak lastNote.sourceGabc or "",
    prev.allowLineBreakBeforeNext != false
  not explicitSpace

-- Candidats de césure intra-syllabe pour la notation à l'index 0-based donné :
-- renvoie la lyric et ses offsets latins (avant la voyelle centrée), ou nil si
-- l'option est inactive, la syllabe exclue (directive, élision, `|`, tiret
-- forcé, lettrine) ou le neume mélismatique (> 1 note).
splitCandidates = (ctxt, score, notation, index) ->
  return nil unless ctxt.hyphenateWithinSyllables and notation and notation\hasLyrics!
  return nil if notation.isDivider or notation.isClef or isClass(notation, Custos) or
    isClass(notation, ChantLineBreak)
  return nil if #notation.lyrics > 1
  lyric = notation.lyrics[1]
  return nil unless lyric and lyric.originalText
  idx = index or notation.notationIndex
  idx = js.arr_indexof score.notations, notation if idx == nil
  notes = nil
  if idx != nil
    counts = noteCounts score
    notes = counts.notesInSyllable[idx + 1]
  notes = #(notation.notes or {}) if notes == nil
  return nil if notes and notes > 1
  candidates = lyric\intraSyllableCandidates!
  return nil if #candidates == 0
  { :lyric, :candidates }

-- ChantLine.ts:106
goesBelowLyrics = (ctxt, notations, index, startIndex) ->
  lyrics = notations[index + 1].lyrics
  return false if not ctxt.useExtraTextOnly or not isClass(notations[index + 1], TextOnly) or
    not LyricArray.hasOnlyOneLyric lyrics
  k = index - 1
  while k >= startIndex and isClass(notations[k + 1], TextOnly) and not notations[k + 1]\hasLyrics!
    k -= 1
  return true if k >= startIndex and isClass notations[k + 1], TextOnly
  lyricIndex = LyricArray.indexOfLyric lyrics
  return true if js.length16(lyrics[lyricIndex + 1].text) > 1
  nxt = notations[index + 2]
  nextLyric = if nxt and isClass(nxt, TextOnly) then nxt.lyrics[lyricIndex + 1] else nil
  js.truthy(nextLyric) and js.length16(nextLyric.text) > 0

-- ChantLine.ts:126
startsTextOnlyLine = (ctxt, notations, index) ->
  first = index
  while first < #notations and isClass(notations[first + 1], TextOnly) and not notations[first + 1]\hasLyrics!
    first += 1
  return false if first == #notations or not goesBelowLyrics(ctxt, notations, first, 0)
  k = first + 1
  while k < #notations and not isClass(notations[k + 1], ChantLineBreak)
    if not isClass(notations[k + 1], TextOnly) and not isClass(notations[k + 1], Custos)
      return false
    k += 1
  true

-- ChantLine.ts:143
allowsCustosBefore = (notations, index) ->
  return false if index < #notations and isClass(notations[index + 1], Custos)
  k = index
  while k < #notations
    nxt = notations[k + 1]
    if nxt.isClef or isClass(nxt, ChantLineBreak)
      k += 1
      continue
    -- Une syllabe sans note (rubrique) s'écrit en texte seul : un custos à la
    -- fin du système précédent pointerait à travers le texte.
    return false if isClass(nxt, TextOnly) and nxt\hasLyrics!
    return false if nxt.euouae and nxt.euouae.start
    -- Pas de custos après une barre finale (double barre).
    return false if isClass(nxt, DoubleBar)
    break
  k = index
  while k < #notations
    if notations[k + 1].isNeume
      return not notations[k + 1].notes[1].noCustosBefore
    k += 1
  false

ijStarRegex = R.compile [==[^(?:[*†]|i+j\.?|i{2,3}\.)$]==], ""

-- ChantLine.ts:161
copyBeginningLyrics = (ctxt, notation) ->
  return nil unless isClass notation, DoubleBar
  bar = notation
  return nil if not bar\hasLyrics! or (#bar.lyrics == 1 and startsWithRepeatSign(bar))
  lyrics = {}
  for lyric in *bar.lyrics
    newLyric = Lyric.new ctxt, lyric.originalText, lyric.lyricType, lyric.notation, lyric.notations,
      lyric.sourceIndex, lyric.openStyles
    newLyric.elidesToNext = lyric.elidesToNext
    newLyric.verseNumber = lyric.verseNumber\copy(ctxt, lyric.verseNumber.sourceIndex) if lyric.verseNumber
    newLyric.endsVerseNumbers = lyric.endsVerseNumbers
    lyrics[#lyrics + 1] = newLyric
  LyricArray.alignVerseNumbers ctxt, lyrics
  minX = 1.7976931348623157e308
  for l in *lyrics
    minX = math.min minX, l\leftOffset!
  for l in *lyrics
    l.bounds.x -= minX
  lyrics

-- ChantLine.ts:196
resetNotation = (ctxt, notation) ->
  if notation.layoutTrailingSpace != nil
    notation.calculatedTrailingSpace = notation.layoutTrailingSpace
  if notation.alText
    for text in *notation.alText
      text.bounds.y = 0
  if notation.translationText
    for text in *notation.translationText
      text.bounds.y = 0
  return unless notation\hasLyrics!
  moved = false
  for lyric in *notation.lyrics
    if lyric.repeatedVerseNumber
      lyric.repeatedVerseNumber = nil
      moved = true
    if lyric.needsLayout
      lyric\recalculateMetrics ctxt
      lyric.needsLayout = false
      moved = true
    else
      lyric\resetConnector!
    lyric.bounds.y = 0
    lyric.lineWidth = nil if lyric.lineWidth != nil
  notation\alignLyrics ctxt if moved

-- ChantLine.ts:222
hasBackspace = (ctxt, notation) ->
  value = if js.is_callable(notation.trailingSpace) then notation.trailingSpace(ctxt) else notation.trailingSpace
  value < 0

-- ChantLine.ts:230
nabcRight = (line, index, stop) ->
  stop = index if stop == nil
  notations = line.score.notations
  right = -math.huge
  i = index
  while i >= line.notationsStartIndex
    for nabc in *(notations[i + 1].nabcNeumes or {})
      right = math.max right, notations[i + 1].bounds.x + nabc.bounds\right! if nabc
    break if i <= stop and notations[i + 1].firstOfParentheses
    i -= 1
  right

-- ChantLine.ts:251
layoutNabcLines = (ctxt, line, notations) ->
  voices = { {}, {} }
  for notation in *notations
    for nabcIndex = 1, #(notation.nabcNeumes or {})
      nabc = notation.nabcNeumes[nabcIndex]
      if nabc
        voices[nabc.voice + 1][#voices[nabc.voice + 1] + 1] = { notation, nabc }
  return if #voices[1] == 0 and #voices[2] == 0
  interval = ctxt.staffInterval
  high = -math.huge
  low = math.huge
  for notation in *notations
    for note in *(notation.notes or {})
      high = math.max high, note.staffPosition
      low = math.min low, note.staffPosition
  topLine = 2 * line.score.staffLineCount - 1
  bounds = line.notationBounds
  most = (nabcs, measure) ->
    m = 0
    for pair in *nabcs
      m = math.max m, measure(pair[2]) * pair[2].unit
    m
  if #voices[1] > 0
    baseline = -topLine * interval - D.NabcDimensions.aboveLinesRaise * interval -
      math.max(0, high - topLine - D.NabcDimensions.aboveThreshold) * interval -
      math.max(0, most(voices[1], (nabc) -> nabc.layout.depth) - math.max(0, (D.NabcDimensions.aboveLinesHeight - 1) * interval))
    for pair in *voices[1]
      pair[2]\setBaseline baseline
    height = D.NabcDimensions.aboveLinesHeight * interval + most(voices[1], (nabc) -> nabc.layout.raised)
    bounds\union Rect.new(0, baseline - height, 0, height)
  if #voices[2] > 0
    baseline = -interval + D.NabcDimensions.belowLinesHeight * interval +
      math.max(0, 1 - low - D.NabcDimensions.belowThreshold) * interval +
      math.max(0, most(voices[2], (nabc) -> nabc.layout.height) - math.max(0, (D.NabcDimensions.belowLinesHeight - 0.5) * interval))
    for pair in *voices[2]
      pair[2]\setBaseline baseline
    bounds\union Rect.new(0, baseline, 0, most(voices[2], (nabc) -> nabc.layout.lowered))
  for pair in *voices[1]
    notation, nabc = pair[1], pair[2]
    bounds\union Rect.new(notation.bounds.x + nabc.bounds.x, nabc.bounds.y, nabc.bounds.width, nabc.bounds.height)
  for pair in *voices[2]
    notation, nabc = pair[1], pair[2]
    bounds\union Rect.new(notation.bounds.x + nabc.bounds.x, nabc.bounds.y, nabc.bounds.width, nabc.bounds.height)

-- ChantLine.ts:332
shrinkConnector = (ctxt, lyric, lyricLines, width) ->
  lyric\setConnectorWidth math.max(width, (if lyricLines > 1 then ctxt.intraNeumeSpacing else ctxt.minLyricWordSpacing))

-- ChantLine.ts:336
sumCondensable = (spaces) ->
  sum = 0
  for space in *spaces
    sum += space.condensable
  sum

-- Étapes nommées de ChantLine.buildFromChantNotationIndex : mêmes ordres
-- d'effets, mêmes arrondis et mêmes branches que le corps d'origine.

-- Rupture forcée après `curr` quand la notation suivante déborderait à droite.
computeForceBreak = (self, curr, prevNeume, i, rightNotationBoundary) ->
  lastNotationIndex = #self.score.notations - 1
  planned = self.plannedEnd != nil and i < self.plannedEnd
  forceBreak = not planned and not curr.isDivider and not isClass(curr, ChantLineBreak) and
    not isClass(curr, Custos) and
    not (isClass(curr, TextOnly) and curr\hasLyrics! and R.test(ijStarRegex, curr.lyrics[1].text)) and
    lastNotationIndex - i > 1 and not prevNeume.keepWithNext and
    prevNeume.bounds\right! >= rightNotationBoundary
  forceBreak or self.plannedEnd == i or
    (self.extraTextOnlyIndex != nil and not isClass(curr, TextOnly) and
     not isClass(curr, ChantLineBreak) and not isClass(curr, Custos) and curr\hasLyrics!)

-- Coupure préférée après une barre d'au moins une mineure quand il reste moins
-- de barBreakPreference × k × (poids − 1) de portée : mêmes fins de ligne
-- qu'une coupure ordinaire (justification recalculée, neumes recensés).
preferBreakAfterDivider = (self, ctxt, curr, i, prevLyrics) ->
  notations = self.score.notations
  lastNotationIndex = #notations - 1
  weight = B.weight curr
  preference = math.max 0, ctxt.barBreakPreference or 0
  threshold = preference * barBreakGreedyFactor * (weight - 1) *
    (self.staffRight - self.staffLeft)
  nextNotation = notations[i + 2]
  remaining = self\getWhitespaceOnRight ctxt
  if weight >= 2 and threshold > 0 and remaining > 0 and remaining < threshold and
      i < lastNotationIndex and nextNotation and
      not isClass(nextNotation, Custos) and not isClass(nextNotation, ChantLineBreak) and
      not nextNotation.isDivider and not hasVerseSign(ctxt, nextNotation) and
      (nextNotation.isNeume or nextNotation.isAccidental or
        (isClass(nextNotation, TextOnly) and nextNotation\hasLyrics!))
    self\findNeumesToJustify prevLyrics
    true
  else
    false

-- Repose le custos et la barre qui le précède après une coupure, et rend les
-- paroles de la notation qui commence la ligne (l'appelant les réutilise).
placeCustosBeforeDivider = (self, ctxt, j, condensableSpaces) ->
  notations = self.score.notations
  prevOnLine = if j - 2 >= self.notationsStartIndex then notations[j - 1] else self.startingClef
  prevLyrics = {}
  k = j - 2
  while k >= self.notationsStartIndex
    if notations[k + 1]\hasLyrics!
      LyricArray.mergeIn prevLyrics, notations[k + 1].lyrics
      break
    k -= 1
  if k < self.notationsStartIndex and self.startingClef\hasLyrics!
    LyricArray.mergeIn prevLyrics, self.startingClef.lyrics
  condensableSpaces.sum -= table.remove(condensableSpaces).condensable
  condensableSpaces.sum -= table.remove(condensableSpaces).condensable
  self\positionNotationElement ctxt, prevLyrics, prevOnLine, notations[j + 1], self.staffRight, condensableSpaces
  self.custos = notations[j]
  self.custos.bounds.x = self.staffRight - self.custos.bounds.width - self.custos.leadingSpace
  prevLyrics

-- Fixe hasNotes, la dernière notation réelle de la ligne et la justification,
-- puis rend si la ligne est la dernière du morceau.
settleLineJustification = (self, ctxt, width, prevLyrics) ->
  notations = self.score.notations
  self.hasNotes = rangeHasNotes notations, self.notationsStartIndex, self.numNotationsOnLine
  lastIndex = self.notationsStartIndex + self.numNotationsOnLine - 1
  last = notations[lastIndex + 1] or {}
  while lastIndex > 0 and (isClass(last, ChantLineBreak) or isClass(last, Custos) or isClass(last, TextOnly))
    lastIndex -= 1
    last = notations[lastIndex + 1]
  isLastLine = self.notationsStartIndex + self.numNotationsOnLine == #notations
  if (self.justify and self.extraTextOnlyIndex != nil) or (width > 0 and isLastLine)
    self\findNeumesToJustify prevLyrics unless self.toJustify
    -- Même règle que ci-dessus : la moyenne se calcule sur les seuls
    -- points inter-mots, l'option n'ouvre pas la dernière ligne.
    self.justify = (not isLastLine or last.isDivider) and
      self\getWhitespaceOnRight(ctxt) / (self\countInterWordPoints! or 1) <= ctxt.staffInterval * ctxt.maxExtraSpaceInStaffIntervals
  -- Ligne étirée au-delà du plafond : quand aucune coupure antérieure ne
  -- reste sous le plafond, garder la coupure mais laisser la ligne moins
  -- remplie (écarts naturels, blanc au bord droit) plutôt que de l'étirer.
  if ctxt.greedyStretchLimit and self.justify and width > 0 and not isLastLine
    points = #(self.toJustify or {})
    extraSpace = self\getWhitespaceOnRight ctxt
    cap = ctxt.staffInterval * ctxt.maxExtraSpaceInStaffIntervals
    if points > 0 and extraSpace > 0 and extraSpace / points > cap + 1e-9
      self.justify = false
  isLastLine

-- Custos automatique de fin de ligne, puis oubli du custos sur une ligne sans
-- note (rubrique).
placeEndOfLineCustos = (self, ctxt) ->
  notations = self.score.notations
  if not self.custos and self.hasNotes and self\wantsEolCustos(ctxt)
    k = self.notationsStartIndex + self.numNotationsOnLine
    while k < #notations
      notation = notations[k + 1]
      if notation.isNeume
        self.custos = Custos.new true
        ctxt.currNotationIndex = k - 1
        self.custos\performLayout ctxt
        -- Toujours au bord droit du système, que la ligne soit justifiée ou
        -- non : collé à la dernière notation (barre comprise) ou calculé sur
        -- un prevNeume resté hors ligne, il était mal placé.
        self.custos.bounds.x = self.staffRight - self.custos.bounds.width - self.custos.leadingSpace
        break
      k += 1
  self.custos = nil unless self.hasNotes

-- Césure intra-syllabe en fin de ligne : le préfixe latin reste sur la ligne,
-- la notation et le suffixe passent au système suivant.
tryIntraSyllableHyphenation = (self, ctxt) ->
  notations = self.score.notations
  return unless ctxt.hyphenateWithinSyllables and self.extraTextOnlyIndex == nil
  nextIndex = self.notationsStartIndex + self.numNotationsOnLine
  nextNotation = notations[nextIndex + 1]
  lastPlaced = notations[nextIndex]
  return if lastPlaced and isClass(lastPlaced, ChantLineBreak)
  candidate = nextNotation and splitCandidates ctxt, self.score, nextNotation, nextIndex
  return unless candidate
  lyric = candidate.lyric
  candidates = candidate.candidates
  available = self\getWhitespaceOnRight ctxt
  minGap = ctxt.minLyricWordSpacing or 0
  prefer = true
  if ctxt.justifyBetweenSyllables
    points = if self.toJustify then self\countInterWordPoints! else 0
    if points <= 0
      count = 0
      for i = self.notationsStartIndex, self.notationsStartIndex + self.numNotationsOnLine - 1
        n = notations[i + 1]
        count += 1 if n and n\hasLyrics!
      points = math.max 0, count - 1
    cap = ctxt.staffInterval * ctxt.maxExtraSpaceInStaffIntervals
    prefer = available / math.max(1, points) >= cap - 1e-9
  if prefer and available > 0
    selected = nil
    for k = #candidates, 1, -1
      off = candidates[k]
      width = lyric\measureSubstring(ctxt, off) + ctxt.hyphenWidth
      if width <= available + 1e-9
        selected = off
        break
    if selected != nil
      prefix = lyric\applyHyphenSplit ctxt, selected
      prefix.bounds.x = self.staffRight - prefix.bounds.width
      self.hyphenPrefixes[#self.hyphenPrefixes + 1] = prefix
      self.hyphenPrefixReserve = math.min prefix.bounds.width + minGap, available
      self.intraSyllableSplit = {
        notation: nextNotation
        lyric: lyric
        offset: selected
        prefix: prefix
      }

-- Connecteurs de fin de ligne : le tiret de la dernière parole reste dans la
-- largeur, rétréci si le bord droit le serre.
fitLineEndConnectors = (self, ctxt, width) ->
  whitespace = nil
  rightEdge = self.staffRight
  if width > 0
    whitespace = self\getWhitespaceOnRight!
    rightEdge -= whitespace if whitespace < 0
  k = 1
  while self.lastLyrics and self.lastLyrics[k]
    lyric = self.lastLyrics[k]
    if lyric\allowsConnector!
      lyric\setNeedsConnector true, 0
      if width > 0 and ctxt.minLyricWordSpacing < ctxt.hyphenWidth
        whitespace = rightEdge - lyric\getRight!
        if whitespace < 0
          shrinkConnector ctxt, lyric, #self.lastLyrics, ctxt.hyphenWidth + whitespace
    k += 1

-- Dernières retouches d'une ligne coupée : justification, connecteurs,
-- altérations cachées, barres, bord droit, signes de verset, puis bord droit
-- ramené à la dernière notation sur une dernière ligne non étendue.
adjustLineAfterBreak = (self, ctxt, width, isLastLine, condensableSpaces) ->
  notations = self.score.notations
  if width <= 0
    lastNotation = notations[self.notationsStartIndex + self.numNotationsOnLine]
    self.staffRight = lastNotation.bounds\right! if lastNotation
    self.justify = false
  self\justifyElements ctxt, self.justify, condensableSpaces
  self\adjustConnectors ctxt
  self\alignHiddenAccidentals!
  self\centerDividers ctxt
  self\keepWithinStaffRight ctxt
  self\clearRepeatSign ctxt
  self\retreatVerseSigns ctxt
  if width > 0 and isLastLine and self.score.extendLastSystemStaffLines != true
    lastNotation = notations[self.notationsStartIndex + self.numNotationsOnLine]
    self.staffRight = lastNotation.bounds\right! if lastNotation

-- Étapes nommées de ChantLine.performLayout : bornes de la portée, métriques
-- des paroles, ligne de base, placement des textes et extension des bornes.
-- Mêmes ordres d'effets et mêmes arrondis que le corps d'origine.

-- Bornes de la portée (ou boîte vide pour un système sans note) et bas de la
-- portée seule, plancher de la ligne de paroles quand rien ne descend plus bas.
initializeNotationBounds = (self, ctxt) ->
  staffSpaces = self.score.staffLineCount - 1
  staffLineCount = self.score.staffLineCount
  if self.hasNotes
    self.notationBounds = Rect.new self.staffLeft,
      -(ctxt.staffLineWeight / 2 + staffLineCount * 2 - 1 + ctxt.minSpaceAboveStaff) * ctxt.staffInterval,
      self.staffRight - self.staffLeft,
      (ctxt.staffLineWeight + staffSpaces * 2 + ctxt.minSpaceAboveStaff) * ctxt.staffInterval
  else
    self.notationBounds = Rect.new self.staffLeft, 0, self.staffRight - self.staffLeft, 0
  staffBottom = self.notationBounds\bottom!
  self.notationBounds\union self.startingClef.bounds if self.hasNotes
  staffBottom

-- Hauteurs de lignes de paroles, textes alternatifs et traductions, puis rang
-- de chaque ligne de paroles. Rend la hauteur des `alt` et l'origine maximale
-- des paroles.
measureLyricMetrics = (self, ctxt, lastNeumeIndex) ->
  notations = self.score.notations
  self.lyricLineHeight = ctxt.textStyles.lyric.size * (ctxt.textStyles.lyric.lineHeight or 1.1)
  self.lyricLineBaseline = 0
  self.numLyricLines = 0
  self.altLineHeight = 0
  self.altLineBaseline = 0
  self.numAltLines = 0
  self.translationLineHeight = ctxt.textStyles.translation.size * (ctxt.textStyles.translation.lineHeight or 1.1)
  self.translationLineBaseline = 0
  self.numTranslationLines = 0
  aboveLinesLineHeight = ctxt.textStyles.al.size * (ctxt.textStyles.al.lineHeight or 1.1)
  usedLyricLines = {}
  maxLyricOrigin = 0
  for i = self.notationsStartIndex, lastNeumeIndex - 1
    notation = notations[i + 1]
    if notation.bounds.height != 0 or notation.bounds.width != 0
      self.notationBounds\union notation.bounds
    for j = 1, #notation.lyrics
      lyric = notation.lyrics[j]
      if not lyric.text and not lyric.verseNumber and not lyric.verseNumberInEffect
        continue
      usedLyricLines[j] = true
      maxLyricOrigin = math.max maxLyricOrigin, lyric.origin.y
    if notation.alText and self.numAltLines < #notation.alText
      if notation.alText[1].bounds.height > self.altLineHeight
        self.altLineHeight = notation.alText[1].bounds.height
      self.altLineBaseline = math.max self.altLineBaseline, notation.alText[1].origin.y
      self.numAltLines = math.max self.numAltLines, #notation.alText
    if notation.translationText and notation.translationText[1] and notation.translationText[1].text
      self.translationLineBaseline = math.max self.translationLineBaseline, notation.translationText[1].origin.y
      self.numTranslationLines = math.max self.numTranslationLines, #notation.translationText
  self.lyricRows = {}
  for j = 1, #usedLyricLines
    self.lyricRows[j] = self.numLyricLines
    self.numLyricLines += 1 if usedLyricLines[j]
  aboveLinesLineHeight, maxLyricOrigin

-- Custos, accolades, liaisons et nabc entrent dans les bornes de notation.
layoutAuxiliaryBounds = (self, ctxt, lastNeumeIndex) ->
  notations = self.score.notations
  self.notationBounds\union self.custos.bounds if self.custos
  for brace in *self.braces
    self.notationBounds\union brace.bounds
  for slur in *self.slurs
    self.notationBounds\union slur.bounds
  nabcNotations = {}
  for i = self.notationsStartIndex, lastNeumeIndex - 1
    nabcNotations[#nabcNotations + 1] = notations[i + 1]
  layoutNabcLines ctxt, self, nabcNotations

-- Ligne de base des paroles : chaque texte ne dégage que l'encre qui le
-- surplombe, avec la marge habituelle sous la portée ; la ligne de base reste
-- commune à tout le système. Rend le décalage des bornes de notation.
computeLyricBaseline = (self, ctxt, staffBottom, maxLyricOrigin, lastNeumeIndex) ->
  notations = self.score.notations
  -- Encre de notation susceptible de heurter un texte de paroles : une
  -- note de mélisme que ne surplombe aucune syllabe ne descend pas la
  -- ligne, seules comptent les encres qui tombent sous la largeur d'un
  -- texte.
  inkSpans = {}
  addInkSpan = (x0, x1, bottom) ->
    return if x1 - x0 <= 0
    inkSpans[#inkSpans + 1] = { x0: x0, x1: x1, bottom: bottom }
  if self.hasNotes
    clefBounds = self.startingClef.bounds
    addInkSpan clefBounds.x, clefBounds.x + clefBounds.width,
      clefBounds.y + clefBounds.height
  for i = self.notationsStartIndex, lastNeumeIndex - 1
    notation = notations[i + 1]
    bounds = notation.bounds
    addInkSpan bounds.x, bounds.x + bounds.width, bounds.y + bounds.height
    for nabc in *(notation.nabcNeumes or {})
      nabcBounds = nabc and nabc.bounds
      if nabcBounds
        addInkSpan notation.bounds.x + nabcBounds.x,
          notation.bounds.x + nabcBounds.x + nabcBounds.width,
          nabcBounds.y + nabcBounds.height
  if self.custos
    addInkSpan self.custos.bounds.x, self.custos.bounds.x + self.custos.bounds.width,
      self.custos.bounds.y + self.custos.bounds.height
  for brace in *self.braces
    addInkSpan brace.bounds.x, brace.bounds.x + brace.bounds.width,
      brace.bounds.y + brace.bounds.height
  for slur in *self.slurs
    addInkSpan slur.bounds.x, slur.bounds.x + slur.bounds.width,
      slur.bounds.y + slur.bounds.height
  lowestInkUnder = (x0, x1) ->
    lowest = staffBottom
    for span in *inkSpans
      if span.x0 < x1 and x0 < span.x1 and span.bottom > lowest
        lowest = span.bottom
    lowest
  margin = ctxt.minSpaceBelowStaff * ctxt.staffInterval
  optimized = maxLyricOrigin + (staffBottom + margin)
  for i = self.notationsStartIndex, lastNeumeIndex - 1
    notation = notations[i + 1]
    for j = 1, #notation.lyrics
      lyric = notation.lyrics[j]
      continue unless lyric.text or lyric.verseNumber or lyric.verseNumberInEffect
      x0 = notation.bounds.x + lyric\leftOffset!
      x1 = notation.bounds.x + lyric.bounds.x + lyric.bounds.width
      rowOffset = self\lyricRow(j - 1) * self.lyricLineHeight
      optimized = math.max optimized,
        lyric.origin.y + (lowestInkUnder(x0, x1) + margin - rowOffset)
  if self.startingClef\hasLyrics!
    for j = 1, #self.startingClef.lyrics
      lyric = self.startingClef.lyrics[j]
      continue unless lyric.text or lyric.verseNumber or lyric.verseNumberInEffect
      x0 = self.startingClef.bounds.x + lyric\leftOffset!
      x1 = self.startingClef.bounds.x + lyric.bounds.x + lyric.bounds.width
      rowOffset = self\lyricRow(j - 1) * self.lyricLineHeight
      optimized = math.max optimized,
        lyric.origin.y + (lowestInkUnder(x0, x1) + margin - rowOffset)
  for prefix in *self.hyphenPrefixes
    optimized = math.max optimized,
      prefix.origin.y + (lowestInkUnder(prefix.bounds.x,
        prefix.bounds.x + prefix.bounds.width) + margin)
  if self.numTranslationLines > 0
    maxTranslationOrigin = self.translationLineBaseline
    for i = self.notationsStartIndex, lastNeumeIndex - 1
      notation = notations[i + 1]
      continue unless notation.translationText
      rowOffset = self\lyricRow(#notation.lyrics) * self.lyricLineHeight
      for text in *notation.translationText
        continue unless text and text.bounds and text.origin
        x0 = notation.bounds.x + text.bounds.x
        optimized = math.max optimized,
          (maxLyricOrigin - maxTranslationOrigin + text.origin.y) +
            (lowestInkUnder(x0, x0 + text.bounds.width) + margin - rowOffset)
        rowOffset += self.translationLineHeight
  oldBaseline = maxLyricOrigin + (self.notationBounds\bottom! + margin)
  -- Le calcul par texte retrouve l'ancienne valeur à un arrondi près :
  -- garder alors l'ancienne, pour que les systèmes sans note grave restent
  -- identiques à l'octet.
  notationBoundsOffset = self.notationBounds\bottom! + margin
  if optimized < oldBaseline - 1e-7
    self.lyricLineBaseline = optimized
    notationBoundsOffset = optimized - maxLyricOrigin
  else
    self.lyricLineBaseline = oldBaseline
  self.translationLineBaseline += notationBoundsOffset
  self.altLineBaseline += self.notationBounds.y - self.altLineHeight - ctxt.staffInterval * 0.5
  notationBoundsOffset

-- Position verticale des paroles, traductions, textes `alt`, préfixes de tiret,
-- lignes de texte seul et paroles de la clé de départ.
placeLyricAndTextLines = (self, ctxt, lastNeumeIndex, aboveLinesLineHeight) ->
  notations = self.score.notations
  lastIndex = self.notationsStartIndex + self.numNotationsOnLine
  for i = self.notationsStartIndex, lastNeumeIndex - 1
    notation = notations[i + 1]
    for j = 1, #notation.lyrics
      notation.lyrics[j].bounds.y = self\lyricRow(j - 1) * self.lyricLineHeight + self.lyricLineBaseline
    offset = self\lyricRow(#notation.lyrics) * self.lyricLineHeight
    if notation.translationText
      for j = 1, #notation.translationText
        notation.translationText[j].bounds.y = offset + self.translationLineBaseline
        offset += self.translationLineHeight
    if notation.alText
      offset = 0
      for j = 1, #notation.alText
        notation.alText[j].bounds.y = offset + self.altLineBaseline
        offset -= aboveLinesLineHeight
  for prefix in *self.hyphenPrefixes or {}
    prefix.bounds.y = self.lyricLineBaseline
    self.notationBounds\union prefix.bounds
  self.extraTextOnlyHeight = 0
  if ctxt.useExtraTextOnly
    extraTextOnlyLyricIndex = self.extraTextOnlyLyricIndex
    if self.extraTextOnlyIndex == nil
      lastNotation = notations[lastNeumeIndex] or {}
      lastNotation = notations[lastNeumeIndex - 1] or {} if isClass(lastNotation, ChantLineBreak)
      if isClass(lastNotation, TextOnly) and #lastNotation.lyrics == 1 and
          lastNotation.lyrics[1].bounds.height > self.lyricLineHeight
        self.extraTextOnlyHeight = self.lyricLineHeight
    else
      xOffset = 0
      lyricLines = self.numLyricLines
      for i = self.notationsStartIndex, self.extraTextOnlyIndex - 1
        for j = 1, #notations[i + 1].lyrics
          lyric = notations[i + 1].lyrics[j]
          if lyric.text
            lyricLines = math.max lyricLines, self\lyricRow(j - 1) + lyric.numLines
      offset = (lyricLines - 1) * self.lyricLineHeight
      offset += self.numTranslationLines * self.translationLineHeight
      extraLines = lyricLines - self.numLyricLines
      for i = self.extraTextOnlyIndex, lastIndex - 1
        notation = notations[i + 1]
        lyric = notation.lyrics[extraTextOnlyLyricIndex + 1]
        continue unless lyric
        if lyric.lineWidth
          -- Le texte n'a pas tenu sur la ligne : il occupe sa propre ligne
          -- de paroles, au fer à gauche du système (le GR imprime ces
          -- rubriques depuis la marge). Viser le bord droit débordait du
          -- système pour une rubrique longue.
          xOffset = self.staffLeft - (notation.bounds.x + lyric.bounds.x)
          offset += self.lyricLineHeight
          extraLines += 1
        extraLines += lyric.numLines - 1
        lyric.bounds.y = offset + self.lyricLineBaseline
        notation.bounds.x += xOffset
        offset += (lyric.numLines - 1) * self.lyricLineHeight
      self.extraTextOnlyHeight = self.lyricLineHeight * extraLines
  if self.startingClef\hasLyrics!
    for j = 1, #self.startingClef.lyrics
      self.startingClef.lyrics[j].bounds.y = self\lyricRow(j - 1) * self.lyricLineHeight + self.lyricLineBaseline

-- Première ligne : annotation au-dessus de la portée et lettrine, ancrées sur
-- la ligne de base des paroles.
placeDropCapAndAnnotation = (self, ctxt) ->
  staffLineCount = self.score.staffLineCount
  dropCap = if self.score\dropCapOnFirstLine(ctxt) then self.score.dropCap else nil
  if self.score.annotation != nil
    self.score.annotation.bounds.x = self.staffLeft / 2
    self.score.annotation.bounds.y = -ctxt.staffInterval * (staffLineCount * 2 - 1)
    if dropCap != nil
      self.score.annotation.bounds.y = self.score\annotationTop ctxt, self.lyricLineBaseline, true
      if self.score.annotation.bounds.y < self.notationBounds.y
        self.notationBounds.height += self.notationBounds.y - self.score.annotation.bounds.y
        self.notationBounds.y = self.score.annotation.bounds.y
    self.score.annotation.bounds.y += self.score.annotation.origin.y
  if dropCap != nil
    dropCap.bounds.x = dropCap\placementX self.staffLeft
    dropCap.bounds.y = self.lyricLineBaseline - dropCap.origin.y
    self.notationBounds\union dropCap.bounds
    dropCap.bounds.y = self.lyricLineBaseline

-- Les textes (paroles, traductions, alt) et les protrusions étendent les bornes
-- de notation vers le bas et la droite.
extendBoundsForTextLines = (self, ctxt, notationBoundsOffset, aboveLinesLineHeight, lastNeumeIndex) ->
  notations = self.score.notations
  lastIndex = self.notationsStartIndex + self.numNotationsOnLine
  if self.numLyricLines > 0
    textHeight = self.lyricLineHeight * self.numLyricLines + self.extraTextOnlyHeight +
      self.translationLineHeight * self.numTranslationLines
    textBottom = notationBoundsOffset + textHeight
    -- La boîte de ligne (taille × 1,1) peut laisser moins de place sous la
    -- ligne de base que les jambages de la police (Q, g, q, virgule),
    -- surtout quand une parole vide ou haute relève la ligne de base. La
    -- frontière de système passe alors dans les jambages, et la tranche
    -- suivante les redessine en tête de page. On réserve la profondeur du
    -- descender de la police sous la dernière ligne de paroles.
    lyricDescender = fontDescender(ctxt, ctxt.textStyles.lyric) * ctxt.textStyles.lyric.size
    translationDescender = fontDescender(ctxt, ctxt.textStyles.translation) *
      ctxt.textStyles.translation.size
    if lyricDescender > 0 or translationDescender > 0
      for i = self.notationsStartIndex, lastIndex - 1
        for lyric in *notations[i + 1].lyrics
          if lyric and lyric.bounds
            textBottom = math.max textBottom, lyric.bounds.y + lyricDescender
        if i < lastNeumeIndex and notations[i + 1].translationText
          for text in *notations[i + 1].translationText
            if text and text.bounds
              textBottom = math.max textBottom, text.bounds.y + translationDescender
    lyricAndTextRect = Rect.new 0, notationBoundsOffset, 0, textBottom - notationBoundsOffset
    self.notationBounds\union lyricAndTextRect
  if self.numAltLines > 0
    altLineTextRect = Rect.new 0,
      self.notationBounds.y - self.altLineHeight - 0.5 * ctxt.staffInterval - aboveLinesLineHeight * (self.numAltLines - 1),
      0, aboveLinesLineHeight * self.numAltLines
    self.notationBounds\union altLineTextRect
  if self.hasNotes
    self.notationBounds\union Rect.new(0, -ctxt.staffInterval, 0,
      (ctxt.staffLineWeight / 2 + ctxt.minSpaceBelowStaff) * ctxt.staffInterval)
  for i = self.notationsStartIndex, lastIndex - 1
    for lyric in *notations[i + 1].lyrics
      if lyric and js.truthy(lyric.protrusionWidth)
        self.notationBounds\union Rect.new(lyric\getRight!, self.notationBounds.y, 0, 0)

-- ChantLine.ts:344
ChantLine = oop.extend ChantLayoutElement, {
  init: (self, score) ->
    ChantLayoutElement.init self
    self.score = score
    self.notationsStartIndex = 0
    self.numNotationsOnLine = 0
    self.notationBounds = nil
    self.staffLeft = 0
    self.staffRight = 0
    self.textLeft = 0
    self.isFirstLine = false
    self.startingClef = nil
    self.custos = nil
    self.clefLineBreak = nil
    self.justify = true
    self.ledgerLines = {}
    self.braces = {}
    self.slurs = {}
    self.nextLine = nil
    self.previousLine = nil
    self.lyricLineHeight = 0
    self.lyricLineBaseline = 0
    self.numLyricLines = 0
    self.spaceAfterNotations = 0
    self.spaceBetweenTextTracks = 0
    self.lastLyrics = {}
    self.lyricRows = {}
    self.extraTextOnlyIndex = nil
    self.extraTextOnlyLyricIndex = 0
    self.hyphenPrefixes = {}
    self.hyphenPrefixReserve = 0
    self.intraSyllableSplit = nil

  staffSpaces: (self) -> self.score.staffLineCount - 1

  -- ChantLine.ts:476
  performLayout: (self, ctxt) ->
    notations = self.score.notations
    -- Un système sans aucune note (rubrique) se grave en texte seul : ni
    -- portée, ni clé, ni custos, et sa hauteur réservée est celle du texte.
    self.hasNotes = rangeHasNotes notations, self.notationsStartIndex, self.numNotationsOnLine
    staffBottom = initializeNotationBounds self, ctxt
    lastNeumeIndex = if self.extraTextOnlyIndex == nil then self.notationsStartIndex + self.numNotationsOnLine else self.extraTextOnlyIndex
    aboveLinesLineHeight, maxLyricOrigin = measureLyricMetrics self, ctxt, lastNeumeIndex
    layoutAuxiliaryBounds self, ctxt, lastNeumeIndex
    notationBoundsOffset = computeLyricBaseline self, ctxt, staffBottom, maxLyricOrigin, lastNeumeIndex
    placeLyricAndTextLines self, ctxt, lastNeumeIndex, aboveLinesLineHeight
    if self.isFirstLine
      placeDropCapAndAnnotation self, ctxt
    extendBoundsForTextLines self, ctxt, notationBoundsOffset, aboveLinesLineHeight, lastNeumeIndex
    totalHeight = self.notationBounds.height
    self.bounds.x = 0
    self.bounds.y = self.notationBounds.y
    self.bounds.width = self.notationBounds\right!
    self.bounds.height = totalHeight
    self.origin = Point.new self.staffLeft, -self.notationBounds.y

  -- ChantLine.ts:749
  reach: (self, top, bottom) ->
    bounds = self.notationBounds
    above = math.max 0, bounds.y - top
    below = math.max 0, bottom - bounds\bottom!
    bounds\union Rect.new(bounds.x, bounds.y - above, 0, bounds.height + above + below)
    self.bounds.height = bounds.height
    self.origin.y = -bounds.y
    { :above, :below }

  -- ChantLine.ts:991
  createSvgFragment: (self, ctxt, top, cacheKey) ->
    top = 0 if top == nil
    cache = self.svgFragmentCache
    inner = nil
    if cacheKey != nil and cache and cache.key == cacheKey
      inner = cache.inner
    else
      inner = self\createInnerSvgFragment ctxt
    self.svgFragmentCache = { key: cacheKey, inner: inner } if cacheKey != nil
    QuickSvg.createFragment "g",
      A("class", "chantLine", "transform", "translate(" .. js.numstr(self.bounds.x) .. "," .. js.numstr(self.bounds.y - top) .. ")",
        "element-index", self.elementIndex),
      inner

  -- ChantLine.ts:1000
  createInnerSvgFragment: (self, ctxt) ->
    inner = {}
    x1 = self.staffLeft
    x2 = self.staffRight
    staffSpaces = self.score.staffLineCount - 1
    -- Système sans notes (rubrique) : ni portée, ni clé, ni custos, ni aucun
    -- autre glyphe de notation ; seules les paroles sont gravées.
    if self.hasNotes
      if ctxt.editable
        inner[#inner + 1] = QuickSvg.createFragment "rect",
          A("x", x1, "y", ctxt.staffInterval * (self.score.staffLineCount * -2 + 1),
            "width", x2 - x1, "height", ctxt.staffInterval * 2 * staffSpaces, "fill", "none")
      staffLines = {}
      i = self.score.staffLineCount * -2 + 1
      while i < 0
        staffLines[#staffLines + 1] = QuickSvg.createFragment "line",
          A("x1", x1, "y1", ctxt.staffInterval * i, "x2", x2, "y2", ctxt.staffInterval * i,
            "stroke", ctxt.staffLineColor, "stroke-width", ctxt.staffLineWeight, "class", "staffLine")
        i += 2
      inner[#inner + 1] = QuickSvg.createFragment "g", A("class", "staffLines"), table.concat(staffLines)
      cursor = self\layoutInsertionCursor ctxt
      inner[#inner + 1] = cursor\createSvgFragment(ctxt) if cursor
      for ledgerLine in *self.ledgerLines
        y = ctxt\calculateHeightFromStaffPosition ledgerLine.staffPosition
        inner[#inner + 1] = QuickSvg.createFragment "line",
          A("x1", ledgerLine.x1, "y1", y, "x2", ledgerLine.x2, "y2", y,
            "stroke", ctxt.staffLineColor, "stroke-width", ctxt.staffLineWeight, "class", "ledgerLine")
      for brace in *self.braces
        inner[#inner + 1] = brace\createSvgFragment ctxt
      for slur in *self.slurs
        inner[#inner + 1] = slur\createSvgFragment ctxt
    if self.isFirstLine
      inner[#inner + 1] = self.score.dropCap\createSvgFragment(ctxt) if self.score.dropCap != nil
      if self.score.annotation != nil and (not ctxt.mergeAnnotationWithTextLeft or self.score.dropCap)
        if self.score.annotation.annotations
          for annotation in *self.score.annotation.annotations
            inner[#inner + 1] = annotation\createSvgFragment ctxt
        else
          inner[#inner + 1] = self.score.annotation\createSvgFragment ctxt
    inner[#inner + 1] = self.startingClef\createSvgFragment ctxt if self.hasNotes
    notations = self.score.notations
    lastIndex = self.notationsStartIndex + self.numNotationsOnLine
    for i = self.notationsStartIndex, lastIndex - 1
      notation = notations[i + 1]
      -- Aucun saut pour les custos : hasNote compte tout custos de la
      -- plage, donc un système sans notes n'en contient pas ; le dernier
      -- custos de la ligne, tenu par self.custos, est gravé après la boucle.
      if notation != self.custos
        inner[#inner + 1] = notation\createSvgFragment ctxt
    for prefix in *self.hyphenPrefixes or {}
      inner[#inner + 1] = prefix\createSvgFragment ctxt
    inner[#inner + 1] = self.custos\createSvgFragment(ctxt) if self.custos
    table.concat inner

  -- ChantLine.ts:760
  layoutInsertionCursor: (self, ctxt) ->
    if self.insertionCursor
      self.insertionCursor\performLayout ctxt
      element = self.score.insertionElement
      trailing = if element.trailingSpace and element.calculatedTrailingSpace then element.calculatedTrailingSpace else 0
      self.insertionCursor.bounds.x = element.bounds\right! + trailing / 2 - self.insertionCursor.origin.x
    self.insertionCursor

  -- ChantLine.ts:1004
  buildFromChantNotationIndex: (self, ctxt, newElementStart, width, lineIndex) ->
    lineIndex = if lineIndex == nil then (if newElementStart != 0 then #self.score.lines else 0) else lineIndex
    notations = self.score.notations
    beginningLyrics = nil
    prev = nil
    prevNeume = nil
    prevLyrics = {}
    condensableSpaces = { sum: 0 }
    -- Option retenue pour les décisions de justification prises sans contexte
    -- (findNeumesToJustify, canJustifyBefore) : écarts entre syllabes.
    self.justifyBetweenSyllables = ctxt.justifyBetweenSyllables
    self.hyphenPrefixes = {}
    self.hyphenPrefixReserve = 0
    self.intraSyllableSplit = nil
    self.notationsStartIndex = newElementStart
    self.numNotationsOnLine = 0
    self.clefLineBreak = nil
    self.svgFragmentCache = nil
    self.paddingLeft = 0
    self.extraTextOnlyIndex = nil
    self.extraTextOnlyLyricIndex = 0
    extent = self.score\lineExtent ctxt, lineIndex, width
    self.staffLeft = extent.left
    self.staffRight = extent.right
    self.textLeft = extent.textLeft
    self.isFirstLine = lineIndex == 0
    if self.isFirstLine
      if self.score.dropCap
        self.paddingLeft = (self.staffLeft - self.score.dropCap.bounds.width) / 2
    else
      prev = notations[newElementStart]
      beginningLyrics = copyBeginningLyrics ctxt, prev
      if beginningLyrics
        for lyric in *prev.lyrics
          lyric.bounds.y = 9007199254740991
    startsWithClefChange = js.truthy(#notations > 0 and notations[newElementStart + 1].isClef)
    if startsWithClefChange
      ctxt.activeClef = notations[newElementStart + 1]
      notations[newElementStart + 1].line = self
      newElementStart += 1
      self.notationsStartIndex += 1
      previousLine = lineIndex > 0 and self.score.lines and self.score.lines[lineIndex]
      if previousLine and previousLine.clefLineBreak and previousLine.clefLineBreak == notations[newElementStart + 1]
        notations[newElementStart + 1].line = self
        newElementStart += 1
        self.notationsStartIndex += 1
    self.startingClef = ctxt.activeClef\clone!
    -- Espace après la clé de début de ligne : spaceafterlineclef (Gregorio),
    -- et non l'espace inter-syllabique ordinaire de DefaultTrailingSpace.
    self.startingClef.trailingSpace = (c) -> c.staffInterval * c.dimensions.spaceafterlineclef
    self.startingClef\performLayout ctxt
    self.startingClef\hide ctxt if ctxt.clefVisibility != "visible" and not startsWithClefChange
    self.startingClef.bounds.x = self.staffLeft
    curr = self.startingClef
    LyricArray.setNotation beginningLyrics, curr if beginningLyrics
    rightNotationBoundary = self.staffRight - Glyphs.CustosLong.bounds.width * ctxt.glyphScaling
    lastTranslationTextWithEndNeume = nil
    lastNotationIndex = #notations - 1
    LyricArray.mergeIn self.lastLyrics, curr.lyrics if curr\hasLyrics!
    if ctxt.lastStartBrace and not ctxt.lastStartBrace.note
      ctxt.lastStartBrace.note = self.startingClef
    lastLyricsBeforeTextOnly = nil
    textOnlyStartIndex = nil
    -- (hoisted as a var upstream: it isn't reset on each notation)
    firstOnLine = nil
    -- Dernière barre replacée en fin de ligne par le garde-fou ci-dessous :
    -- une seule tentative par barre, sinon la boucle ne progresse pas.
    retriedDivider = nil
    self.furthestLaidOut = newElementStart
    -- Un saut de ligne avant toute note ne crée pas de système : Gregorio
    -- refuse un saut de ligne sur la première syllabe (gabc-score-determination.c,
    -- gabc_check_score_integrity) ; une portée vide ne serait qu'une clé.
    hasNotesOnLine = false
    i = newElementStart
    while i <= lastNotationIndex
      unless isHiddenAccidental curr
        prev = curr
        prevNeume = curr unless isClass curr, TextOnly
      curr = notations[i + 1]
      if i > self.furthestLaidOut
        self.furthestLaidOut = i
      if width > 0 and self.numNotationsOnLine > 0 and isClefLineBreak(notations, i)
        self.clefLineBreak = notations[i + 2]
        self.justify = self.clefLineBreak.justify or self.extraTextOnlyIndex != nil or self\getWhitespaceOnRight(ctxt) < 0
        self\findNeumesToJustify prevLyrics if self.justify
        break
      resetNotation ctxt, curr
      hasNotesOnLine = true if curr.isNeume and curr.notes and #curr.notes > 0
      self\repeatVerseNumbers ctxt, i
      if curr.isAccidental and curr.soft
        curr\setHidden ctxt, not self\isSoftAccidentalVisible(i)
      elseif curr.isNeume
        self\spaceNeumeBeforeSoftAccidental ctxt, i
      actualRightBoundary = nil
      if i == lastNotationIndex or isClass(curr, Custos) or
          (isClass(prev, Custos) and curr.isDivider) or
          (isClass(curr, ChantLineBreak) and isClass(prevNeume, Custos)) or
          (isClass(curr, TextOnly) and isClass(prevNeume, Custos))
        actualRightBoundary = self.staffRight
      elseif i == lastNotationIndex - 1
        actualRightBoundary = math.max rightNotationBoundary, self.staffRight - notations[lastNotationIndex + 1].bounds.width
      else
        actualRightBoundary = rightNotationBoundary
      planned = self.plannedEnd != nil and i < self.plannedEnd
      if planned
        actualRightBoundary = if self.extraTextOnlyIndex == nil and goesBelowLyrics(ctxt, notations, i, self.notationsStartIndex)
          self.staffRight
        else
          math.huge
      forceBreak = computeForceBreak self, curr, prevNeume, i, rightNotationBoundary
      if isClass(curr, TextOnly) and prev == prevNeume
        lastLyricsBeforeTextOnly = {}
        for lyric in *self.lastLyrics
          lastLyricsBeforeTextOnly[#lastLyricsBeforeTextOnly + 1] = lyric
        textOnlyStartIndex = i
      if isClass(curr, TextOnly) and notations[(textOnlyStartIndex or -1) + 1] and
          not notations[(textOnlyStartIndex or -1) + 1]\hasLyrics!
        textOnlyStartIndex = i
      fitsOnLine = false
      if isHiddenAccidental(curr) and self.plannedEnd != i
        curr.bounds.x = prevNeume.bounds\right! + prevNeume.calculatedTrailingSpace
        fitsOnLine = true
      else
        spaces = if self.extraTextOnlyIndex then { sum: 0 } else condensableSpaces
        fitsOnLine = not forceBreak and self\positionNotationElement(ctxt, self.lastLyrics, prevNeume, curr, actualRightBoundary, spaces)
      if not forceBreak and fitsOnLine == false and isClass(curr, ChantLineBreak) and self.extraTextOnlyIndex != nil
        fitsOnLine = true
      -- Une barre de division ne commence jamais un système : Gregorio pose un
      -- \GreNoBreak (pénalité 10001) avant la barre et la pénalité favorable
      -- (-200) seulement après (gregoriotex-syllable.tex:1385-1390 et
      -- 1477-1478, gregoriotex-spaces.tex:34, gregoriotex-gsp-default.tex:31
      -- et 38). Si elle ne tient pas, elle déborde sur la ligne courante
      -- plutôt que d'ouvrir une portée vide ; l'espace avant elle est ramené
      -- au minimum « // » quand l'extension l'active.
      if not forceBreak and fitsOnLine == false and curr.isDivider and self.numNotationsOnLine > 0
        if ctxt.minimumDividerSpace
          minX = prev.bounds\right! + minimumDividerSpace(ctxt, curr)
          curr.bounds.x = minX if curr.bounds.x > minX
        fitsOnLine = true
      candidateForExtraTextOnlyLine = ctxt.useExtraTextOnly and isClass(curr, TextOnly) and
        LyricArray.hasOnlyOneLyric(curr.lyrics) and (fitsOnLine == false or self.extraTextOnlyIndex != nil)
      extraTextOnlyLyricIndex = nil
      if candidateForExtraTextOnlyLine and self.extraTextOnlyIndex == nil
        extraTextOnlyLyricIndex = LyricArray.indexOfLyric curr.lyrics
        if textOnlyStartIndex == i
          currentLyric = notations[i + 1].lyrics[extraTextOnlyLyricIndex + 1].text
          if js.length16(currentLyric) <= 1
            nextNotation = notations[i + 2]
            candidateForExtraTextOnlyLine = nextNotation and isClass(nextNotation, TextOnly) and
              nextNotation.lyrics[extraTextOnlyLyricIndex + 1] and
              js.length16(nextNotation.lyrics[extraTextOnlyLyricIndex + 1].text) > 0
      if planned and not forceBreak and fitsOnLine == false and not candidateForExtraTextOnlyLine
        fitsOnLine = self\positionNotationElement ctxt, self.lastLyrics, prevNeume, curr, math.huge, condensableSpaces
      if candidateForExtraTextOnlyLine
        extraTextOnlyLyricIndex = self.extraTextOnlyLyricIndex
        if self.extraTextOnlyIndex == nil and #notations[(textOnlyStartIndex or -1) + 1].lyrics > 0
          if textOnlyStartIndex == self.notationsStartIndex or not ctxt.startExtraTextOnlyFromFirst
            textOnlyStartIndex = i
            lastNotationWithLyrics = nil
            k = i - 1
            while k >= self.notationsStartIndex
              if notations[k + 1]\hasLyrics!
                lastNotationWithLyrics = notations[k + 1]
                break
              k -= 1
            lastLyricsBeforeTextOnly = {}
          if lastNotationWithLyrics
            for lyric in *lastNotationWithLyrics.lyrics
              lastLyricsBeforeTextOnly[#lastLyricsBeforeTextOnly + 1] = lyric
          self.extraTextOnlyIndex = textOnlyStartIndex
          extraTextOnlyLyricIndex = LyricArray.indexOfLyric curr.lyrics
          self.extraTextOnlyLyricIndex = extraTextOnlyLyricIndex
          self.lastLyricsBeforeTextOnly = lastLyricsBeforeTextOnly
          self.lastLyrics = {}
          i = textOnlyStartIndex
          self.numNotationsOnLine = textOnlyStartIndex - self.notationsStartIndex
          continue
        curr.lyrics[extraTextOnlyLyricIndex + 1].lineWidth = nil
        if not fitsOnLine or i == self.extraTextOnlyIndex
          curr.bounds.x = self.textLeft + curr.lyrics[extraTextOnlyLyricIndex + 1].origin.x
          lastLyricRight = if ctxt.startExtraTextOnlyFromFirst
            LyricArray.getRight(self.lastLyrics) + (ctxt.minLyricWordSpacing or 0)
          else
            self.textLeft
          curr.lyrics[extraTextOnlyLyricIndex + 1]\setMaxWidth ctxt,
            self.staffRight - self.textLeft, self.staffRight - lastLyricRight
          firstOnLine = curr
        if firstOnLine
          firstOnLine.lyrics[extraTextOnlyLyricIndex + 1].lineWidth = curr.lyrics[extraTextOnlyLyricIndex + 1]\getRight!
      elseif fitsOnLine == false
        overflow = { from: i, prev: prevNeume, lyrics: {}, right: -math.huge, condensableSpaces: condensableSpaces }
        for lyric in *self.lastLyrics
          overflow.lyrics[#overflow.lyrics + 1] = lyric
        unless forceBreak
          overflow.from = i + 1
          overflow.prev = curr unless isClass curr, TextOnly
          LyricArray.mergeIn overflow.lyrics, curr.lyrics if curr\hasLyrics!
          overflow.right = self\reachOf curr
        while self.plannedEnd != i and self.numNotationsOnLine > 1 and
            (curr.isDivider or isClass(curr, Custos) or isTextOnlyBeforeDivider(notations, i)) and
            not isUnbreakableBefore(ctxt, self.score, i - 1)
          i -= 1
          curr = notations[i + 1]
          self.numNotationsOnLine -= 1
          if self.lastLyricsBeforeTextOnly and isTextOnlyBeforeDivider(notations, i)
            self.lastLyricsBeforeTextOnly = nil
        countSyllables = 0
        countNotes = 0
        if ctxt.minSyllablesLastLine != 0 and ctxt.minNotesLastLine != 0
          k = i + 1
          while k < #notations and countSyllables < ctxt.minSyllablesLastLine and countNotes < ctxt.minNotesLastLine
            notation = notations[k + 1]
            countSyllables += 1 if notation\hasLyrics!
            for note in *(notation.notes or {})
              countNotes += 1 if note
            k += 1
        breakInArea = nil
        fallbackCount = nil
        fallbackState = nil
        chosen = false
        j = i - 1
        while j > self.notationsStartIndex and self.plannedEnd != i
          cne = notations[j + 1]
          curr = notations[j + 2]
          if ctxt.minSyllablesLastLine != 0 and ctxt.minNotesLastLine != 0
            countSyllables += (if curr\hasLyrics! then 1 else 0)
            countNotes += #(curr.notes or {})
          if cne.firstWithNoWidth
            self.numNotationsOnLine -= 1
            j -= 1
            continue
          if lastTranslationTextWithEndNeume
            self.numNotationsOnLine -= 1
            lastTranslationTextWithEndNeume = nil if cne == lastTranslationTextWithEndNeume
            j -= 1
            continue
          if curr and curr.notes and (curr.notes[1].shape == NoteShape.Quilisma or curr.notes[1].shape == NoteShape.Inclinatum)
            self.numNotationsOnLine -= 1
            j -= 1
            continue
          if countSyllables < ctxt.minSyllablesLastLine and countNotes < ctxt.minNotesLastLine
            self.numNotationsOnLine -= 1
            j -= 1
            continue
          if cne.keepWithNext == true
            if cne.allowLineBreakBeforeNext and not self.maxNumNotationsOnLine and
                not isUnbreakableBefore(ctxt, self.score, j + 1) and
                (not self\keepsInArea(j) or self\isOverlongArea(ctxt, j, overflow))
              self.maxNumNotationsOnLine = self.numNotationsOnLine
            self.numNotationsOnLine -= 1
          elseif isUnbreakableBefore ctxt, self.score, j + 1
            self.numNotationsOnLine -= 1
          elseif self\keepsInArea j
            breakInArea = self.numNotationsOnLine if breakInArea == nil
            if not self.maxNumNotationsOnLine and self\isOverlongArea(ctxt, j, overflow)
              self.maxNumNotationsOnLine = self.numNotationsOnLine
            self.numNotationsOnLine -= 1
          else
            if ctxt.greedyStretchLimit and self\stretchExceedsLimit(ctxt, self.numNotationsOnLine)
              if fallbackCount == nil
                fallbackCount = self.numNotationsOnLine
                fallbackState = {
                  maxNum: self.maxNumNotationsOnLine
                  breakInArea: breakInArea
                  lastTranslation: lastTranslationTextWithEndNeume
                }
              self.numNotationsOnLine -= 1
            else
              chosen = true
              break
          j -= 1
        if not chosen and fallbackCount != nil
          self.numNotationsOnLine = fallbackCount
          self.maxNumNotationsOnLine = fallbackState.maxNum
          breakInArea = fallbackState.breakInArea
          lastTranslationTextWithEndNeume = fallbackState.lastTranslation
        elseif j == self.notationsStartIndex and breakInArea != nil
          self.numNotationsOnLine = breakInArea
        if self.extraTextOnlyIndex and (self.notationsStartIndex + self.numNotationsOnLine) <= self.extraTextOnlyIndex
          self.extraTextOnlyIndex = nil
        if self.numNotationsOnLine == 0
          self.numNotationsOnLine = 1
        curr = self\findNeumesToJustify prevLyrics
        self.lastLyrics = prevLyrics
        if self.maxNumNotationsOnLine
          extraSpace = self\getWhitespaceOnRight ctxt
          -- Les points intra-mot ne comptent pas ici : le repli sur
          -- maxNumNotationsOnLine ne doit pas changer les coupures.
          if extraSpace / self\countInterWordPoints! > ctxt.staffInterval * ctxt.maxExtraSpaceInStaffIntervals
            subset = {}
            for k = self.notationsStartIndex + self.numNotationsOnLine, self.notationsStartIndex + self.maxNumNotationsOnLine - 1
              subset[#subset + 1] = notations[k + 1]
            LyricArray.mergeInArray prevLyrics, subset
            self.numNotationsOnLine = self.maxNumNotationsOnLine
            self.maxNumNotationsOnLine = nil
        nextIndex = (if self.extraTextOnlyIndex == nil then self.notationsStartIndex + self.numNotationsOnLine else self.extraTextOnlyIndex) + 1
        nextNotation = self.score.notations[nextIndex]
        if nextNotation and startsWordWithLyrics(nextNotation) and (self.custos or self\wantsEolCustos(ctxt))
          -- (a null slot, as JS push(undefined) makes, when there is no custos)
          self.toJustify[#self.toJustify + 1] = if self.custos then self.custos else false
        if j - 1 >= self.notationsStartIndex and notations[j + 1].isDivider and isClass(notations[j], Custos)
          prevLyrics = placeCustosBeforeDivider self, ctxt, j, condensableSpaces
        -- La coupure tomberait juste avant une barre : la garder sur cette
        -- ligne (même règle que ci-dessus), quitte à déborder. `i` peut avoir
        -- dépassé la dernière notation réellement gardée (le repli ne décrémente
        -- que numNotationsOnLine) : repartir de cette dernière.
        keepIndex = self.notationsStartIndex + self.numNotationsOnLine
        -- Une seule tentative par barre : quand elle est dans une zone
        -- insécable (euouae, nlba) trop large, la replacer ne peut pas
        -- réussir et la boucle tournerait sans fin. On la laisse alors
        -- commencer le système suivant, comme Gregorio qui coupe avant
        -- l'EUOUAE plutôt que de déborder indéfiniment.
        if self.plannedEnd != i and retriedDivider != keepIndex and
            notations[keepIndex + 1] and notations[keepIndex + 1].isDivider
          retriedDivider = keepIndex
          i = keepIndex
          curr = notations[i]
          continue
        break
      LyricArray.mergeIn self.lastLyrics, curr.lyrics if curr\hasLyrics!
      if lastTranslationTextWithEndNeume and curr == lastTranslationTextWithEndNeume.translationText[1].endNeume
        lastTranslationTextWithEndNeume = nil
      elseif curr.translationText and #curr.translationText > 0 and curr.translationText[1].endNeume
        lastTranslationTextWithEndNeume = curr
      curr.line = self
      self.numNotationsOnLine += 1
      ctxt.activeClef = curr if curr.isClef
      if isClass(curr, ChantLineBreak) and width > 0 and hasNotesOnLine
        self.justify = curr.justify or self.extraTextOnlyIndex != nil or self\getWhitespaceOnRight(ctxt) < 0
        self\findNeumesToJustify prevLyrics if self.justify
        break
      if isClass curr, Custos
        self.custos = curr
      elseif curr.isNeume
        self.custos = nil
      if width > 0 and curr.isDivider
        -- Même fin de ligne qu'une coupure ordinaire : self.justify garde sa
        -- règle (la ligne n'est pas la dernière), et les neumes à étirer sont
        -- recensés comme dans la branche de dépassement.
        break if preferBreakAfterDivider self, ctxt, curr, i, prevLyrics
      i += 1
    -- Un système sans aucune note (rubrique) est gravé en texte seul : pas de
    -- custos, ni ici ni à la fin du système précédent (allowsCustosBefore).
    isLastLine = settleLineJustification self, ctxt, width, prevLyrics
    placeEndOfLineCustos self, ctxt
    -- Césure intra-syllabe : si la ligne se termine avant une syllabe qui peut
    -- être coupée à une frontière latine avant sa voyelle, le préfixe vient en
    -- fin de cette ligne (sans note, suivi du tiret) et la notation reste sur
    -- le système suivant avec le suffixe. Préférée à un étirement non plafonné ;
    -- avec justifyBetweenSyllables, l'élasticité reste prioritaire tant que
    -- l'écart par point est sous le plafond maxextraspace.
    tryIntraSyllableHyphenation self, ctxt
    if self.lastLyricsBeforeTextOnly
      self.lastLyrics = self.lastLyricsBeforeTextOnly
      self.lastLyricsBeforeTextOnly = nil
    fitLineEndConnectors self, ctxt, width
    adjustLineAfterBreak self, ctxt, width, isLastLine, condensableSpaces
    self\finishLayout ctxt

  -- ChantLine.ts:1700
  readEnd: (self, ctxt) ->
    notations = self.score.notations
    count = #notations
    furthest = self.furthestLaidOut
    endp = math.min count, furthest + 3
    k = furthest + 1
    while k < count and isClass(notations[k + 1], TextOnly)
      k += 1
    endp = math.max endp, math.min(count, k + 1)
    k = self.notationsStartIndex + self.numNotationsOnLine
    while k < count and not (notations[k + 1].isNeume and not notations[k + 1].hasNoWidth)
      k += 1
    endp = math.max endp, math.min(count, k + 1)
    if ctxt.minSyllablesLastLine != 0 and ctxt.minNotesLastLine != 0
      syllables = 0
      notes = 0
      k = furthest + 1
      while k < count and syllables < ctxt.minSyllablesLastLine and notes < ctxt.minNotesLastLine
        syllables += 1 if notations[k + 1]\hasLyrics!
        notes += #(notations[k + 1].notes or {})
        k += 1
      endp = math.max endp, k
    endp
}

-- Largeur d'une espace de la police des paroles : écart minimal entre deux
-- mots, que le tiret soit dessiné ou non.
lyricSpaceWidth = (ctxt) ->
  Lyric.new(ctxt, " ", LyricType.SingleSyllable).bounds.width

-- c continue le mot de p si p peut porter un connecteur et que c en est une
-- syllabe médiane ou finale. Une syllabe initiale (ou seule) ouvre un autre
-- mot, même quand p est typée « milieu » (groupe de notes sans parole).
continuesWord = (p, c) ->
  return false unless p and c
  p\allowsConnector! and
    (c.lyricType == LyricType.MiddleSyllable or c.lyricType == LyricType.EndingSyllable)

-- Écart minimal entre deux mots : une espace de la police des paroles, et
-- jamais moins que l'espace de mot déjà exigé par le moteur.
lyricWordGap = (ctxt) ->
  math.max ctxt.minLyricWordSpacing or 0, lyricSpaceWidth ctxt

-- Syllabe de mot ordinaire (les directives, astérisques et rubriques, ne sont
-- pas des mots : elles gardent l'espacement historique).
isWordSyllable = (lyric) ->
  return false unless lyric
  t = lyric.lyricType
  t == LyricType.SingleSyllable or t == LyricType.BeginningSyllable or
    t == LyricType.MiddleSyllable or t == LyricType.EndingSyllable

-- Tirets de syllabe après justification : comme dans le GR, un tiret n'est
-- dessiné que s'il a la place de tenir entre les deux paroles (seuil
-- hyphenThreshold, en largeur de tiret). Sinon les paroles se rapprochent et
-- le mot se lit d'un bloc ; les notes ne bougent pas. Entre deux mots, en
-- revanche, le tiret disparaît mais l'espace de mot demeure.
ChantLine.adjustConnectors = (self, ctxt) ->
  return if ctxt.alwaysDrawConnector
  threshold = ctxt.hyphenThreshold * ctxt.hyphenWidth
  spaceWidth = nil
  for i = self.notationsStartIndex, self.notationsStartIndex + self.numNotationsOnLine - 1
    curr = self.score.notations[i + 1]
    continue unless curr and curr\hasLyrics!
    prev = nil
    k = i - 1
    while k >= self.notationsStartIndex
      n = self.score.notations[k + 1]
      if n\hasLyrics!
        prev = n
        break
      k -= 1
    continue unless prev
    for j = 1, math.min(#curr.lyrics, #prev.lyrics)
      p = prev.lyrics[j]
      c = curr.lyrics[j]
      continue unless p and c and p.originalText and c.originalText and
        (p\allowsConnector! or
          (p.lyricType == LyricType.EndingSyllable and isWordSyllable c)) and
        not p.preventConnector
      if p.forceConnector
        p\setNeedsConnector true unless p.needsConnector
        continue
      -- c ne continue le mot de p que s'il en est une syllabe médiane ou
      -- finale : une syllabe initiale (ou seule) ouvre un autre mot, même
      -- quand p est typée « début » ou « milieu » (groupe de notes sans
      -- parole, par exemple une barre collée à la syllabe).
      unless continuesWord p, c
        -- Entre deux mots, pas de tiret et jamais moins d'une espace : le
        -- rapprochement ne doit pas souder deux mots.
        p\setNeedsConnector false if p.needsConnector
        gap = c\getLeft! - p\getRight!
        unless spaceWidth
          spaceWidth = lyricWordGap ctxt
        if gap < spaceWidth - 0.0001
          c.bounds.x += spaceWidth - gap
        continue
      -- Écart libre, tiret éventuel exclu de la largeur de la parole.
      gap = c\getLeft! - p\getRight! + (if p.needsConnector then p\getConnectorWidth! else 0)
      if gap + 0.0001 >= threshold
        p\setNeedsConnector true unless p.needsConnector
      else
        p\setNeedsConnector false if p.needsConnector
        c.bounds.x -= gap if math.abs(gap) > 0.0001

-- Étapes nommées de ChantLine.centerDividers : bornes de recul, notation
-- précédente, compression des espaces avant une barre.

-- Index (1-based) de la notation précédente qui porte des paroles, ou nil.
previousNotationWithLyricsIndex = (self, start) ->
  k = start
  while k >= self.notationsStartIndex
    return k + 1 if self.score.notations[k + 1]\hasLyrics!
    k -= 1
  nil

-- Borne de recul entre deux notations voisines, commune aux deux cascades :
-- espace de l'élément, espace minimal d'une barre, puis écart garanti entre
-- la première parole déplacée et la précédente.
dividerRecoilLimit = (self, ctxt, k, lastMoved, barShare = 1) ->
  notations = self.score.notations
  notation = notations[k + 1]
  limit = math.max 0, notation.bounds.x - notations[k].bounds\right!
  minimum = minimumSpaceBetween ctxt, notations[k], notation
  if minimum
    limit = math.min limit,
      math.max(0, notation.bounds.x - notations[k].bounds\right! - minimum)
  if notation.isDivider
    limit = math.min limit,
      math.max(0, notation.bounds.x - notations[k].bounds\right! - barShare * minimumDividerSpace(ctxt, notation))
  moved = nil
  for m = k + 1, lastMoved
    if notations[m]\hasLyrics!
      moved = notations[m]
      break
  if moved
    prevIndex = previousNotationWithLyricsIndex self, k - 1
    if prevIndex
      prevLyric = notations[prevIndex].lyrics[1]
      wordBoundary = not continuesWord prevLyric, moved.lyrics[1]
      required = if wordBoundary or not prevLyric\allowsConnector!
        ctxt.minLyricWordSpacing
      else
        ctxt.hyphenWidth
      limit = math.min limit,
        math.max(0, LyricArray.getLeft(moved.lyrics) - prevLyric\getRight! - required)
  limit

-- Dernière notation non TextOnly avant index : une barre terminale se cale
-- à sa droite plutôt qu'à celle du texte qui la précède.
previousTextOnlyRight = (self, index) ->
  k = index - 1
  while k >= self.notationsStartIndex
    notation = self.score.notations[k + 1]
    return notation.bounds\right! unless isClass notation, TextOnly
    k -= 1
  0

-- Comprime les espaces qui précèdent la barre : chaque recul décale aussi les
-- notations qui le suivent, donc les paroles gardent leurs écarts. Rend le
-- dépassement restant.
compressSpacesBeforeDivider = (self, ctxt, barIndex, over) ->
  k = barIndex - 1
  while over > 0.0001 and k >= self.notationsStartIndex
    if k > self.notationsStartIndex
      limit = dividerRecoilLimit self, ctxt, k, barIndex + 1
      take = math.min over, limit
      if take > 0.0001
        for m = k + 1, barIndex + 1
          self.score.notations[m].bounds.x -= take
        over -= take
    k -= 1
  over

-- Reprend l'espace manquant aux écarts antérieurs, de droite à gauche, sans
-- faire reculer la première notation sous la clé de départ. Rend le besoin
-- restant.
recoverAsteriskSpace = (self, ctxt, prevIndex, need) ->
  k = prevIndex - 1
  while need > 0.0001 and k >= self.notationsStartIndex
    notation = self.score.notations[k + 1]
    limit = 0
    if k == self.notationsStartIndex
      -- Au début de la ligne, la première notation ne recule pas sous la clé :
      -- elle garde la position que la mise en page lui donne après
      -- startingClef, soit la fin de la clé plus son espace de fin
      -- spaceafterlineclef, appliqué comme tout espace de fin par
      -- positionNotationElement.
      afterClef = self.startingClef.bounds\right! + self.startingClef.calculatedTrailingSpace
      limit = math.max 0, notation.bounds.x - afterClef
      for m = k + 1, prevIndex
        moved = self.score.notations[m]
        if moved\hasLyrics!
          -- Les paroles restent dans la zone de texte de la ligne.
          limit = math.min limit, math.max(0, LyricArray.getLeft(moved.lyrics) - self.textLeft)
    else
      limit = dividerRecoilLimit self, ctxt, k, prevIndex
    take = math.min need, limit
    if take > 0.0001
      for m = k + 1, prevIndex
        self.score.notations[m].bounds.x -= take
      need -= take
    k -= 1
  need

-- Part de l'espace d'une barre qui subsiste quand la place manque.
tightBarShare = 2 / 3

-- Reprend `need` par petites prises, toujours à l'écart le plus large entre deux
-- notations jusqu'à `prevIndex` : aucun ne se vide quand un autre reste large.
-- Tout recule jusqu'à `lastMoved`. Rend le besoin restant.
levelGapsBefore = (self, ctxt, prevIndex, lastMoved, need) ->
  notations = self.score.notations
  step = need / 16
  while need > 0.0001
    widest, at, room = 0, nil, 0
    for k = self.notationsStartIndex + 1, prevIndex - 1
      previous, notation = notations[k], notations[k + 1]
      gap = notation.bounds.x - previous.bounds\right!
      continue if gap <= widest
      floor = ctxt.intraNeumeSpacing
      floor = math.max floor, tightBarShare * minimumDividerSpace(ctxt, previous) if previous.isDivider
      limit = math.min gap - floor, dividerRecoilLimit(self, ctxt, k, lastMoved, tightBarShare)
      widest, at, room = gap, k, limit if limit > 0.0001
    break unless at
    take = math.min need, step, room
    for m = at + 1, lastMoved
      notations[m].bounds.x -= take
    need -= take
  need

-- Décale les paroles de la barre avec elle.
shiftDividerLyrics = (curr, offset) ->
  j = #curr.lyrics
  while j >= 1
    curr.lyrics[j].bounds.x += offset
    curr.lyrics[j].needsLayout = true
    j -= 1

-- ChantLine.ts:1728
ChantLine.centerDividers = (self, ctxt) ->
  lastIndex = if self.extraTextOnlyIndex == nil then self.notationsStartIndex + self.numNotationsOnLine else self.extraTextOnlyIndex
  for i = self.notationsStartIndex, lastIndex - 1
    curr = self.score.notations[i + 1]
    if curr and curr.isDivider
      prev = if i > self.notationsStartIndex then self.score.notations[i] else self.startingClef
      nxt = if i + 1 == lastIndex then self.custos else self.score.notations[i + 2]
      if prev == nxt and nxt == self.custos
        prev = if i - 2 >= self.notationsStartIndex then self.score.notations[i - 1] else self.startingClef
        nxt.bounds.x = self.staffRight - nxt.bounds.width
      oldBoundsX = curr.bounds.x
      barWidth = curr.bounds.width
      -- Dernière barre de la ligne (éventuels TextOnly/saut de ligne exceptés).
      isTerminal = true
      k = i + 2
      while k <= lastIndex
        notation = self.score.notations[k]
        unless isClass(notation, TextOnly) or isClass(notation, ChantLineBreak)
          isTerminal = false
          break
        k += 1
      if isTerminal and prev
        -- Une barre terminale n'est jamais centrée entre la dernière note et
        -- le custos : à droite si la ligne est justifiée, sinon après la
        -- dernière notation ; le custos reste au bord droit.
        leftPoint = if isClass(prev, TextOnly) and prev\hasLyrics! then prev.lyrics[1]\getRight! else prev.bounds\right!
        leftPoint = previousTextOnlyRight self, i if isClass prev, TextOnly
        minSpace = minimumDividerSpace ctxt, curr
        rightLimit = self.staffRight - barWidth
        if self.custos
          rightLimit = math.min rightLimit,
            self.custos.bounds.x - minSpace - barWidth
        if self.justify
          curr.bounds.x = rightLimit
        else
          curr.bounds.x = math.max oldBoundsX, leftPoint + minSpace
          if rightLimit >= leftPoint + minSpace
            curr.bounds.x = math.min curr.bounds.x, rightLimit
        curr.bounds.x = math.max curr.bounds.x, leftPoint + minSpace
      if prev and nxt
        leftPoint = if isClass(prev, TextOnly) and prev\hasLyrics! then prev.lyrics[1]\getRight! else prev.bounds\right!
        rightPoint = if isClass(nxt, TextOnly) and nxt\hasLyrics! then nxt.lyrics[1]\getLeft! else nxt.bounds.x
        leftPoint = previousTextOnlyRight self, i if isClass prev, TextOnly
        if isClass nxt, TextOnly
          nextAlt = nil
          endp = self.notationsStartIndex + self.numNotationsOnLine
          k = i + 1
          while k < endp
            notation = self.score.notations[k + 1]
            unless isClass(notation, TextOnly) or isClass(notation, ChantLineBreak)
              nextAlt = notation
              break
            k += 1
          nextAlt = nextAlt or self.custos
          if nextAlt and not nextAlt.isDivider and not nextAlt\hasLyrics!
            rightPoint = nextAlt.bounds.x
          elseif rightPoint < curr.bounds\right!
            rightPoint = 0
        -- Le préfixe de la parole suivante déborde à gauche de sa note : la
        -- barre centrée ne doit pas venir dessous.
        if nxt and nxt\hasLyrics! and js.truthy rightPoint
          prefixLeft = nil
          for lyric in *nxt.lyrics
            if hasLyricPrefix ctxt, lyric
              lyricLeft = lyric\getLeft!
              prefixLeft = lyricLeft if prefixLeft == nil or lyricLeft < prefixLeft
          if prefixLeft
            rightPoint = math.min rightPoint, prefixLeft - ctxt.intraNeumeSpacing / 2
        unless isTerminal
          if js.truthy(leftPoint) and js.truthy(rightPoint)
            curr.bounds.x = (leftPoint + rightPoint - barWidth) / 2
            curr.bounds.x = math.max curr.bounds.x, leftPoint + minimumDividerSpace(ctxt, curr)
        if curr\hasLyrics!
          -- La parole de la barre (astérisque de chœur) doit rester à droite
          -- de la dernière parole précédente : « vum : » dépasse sa notation
          -- à droite, et centerDividers ne regarde que les notations.
          prevLyricRight = 0
          prevIndex = previousNotationWithLyricsIndex self, i - 1
          if prevIndex
            prevLyricRight = LyricArray.getRight self.score.notations[prevIndex].lyrics
          offset = oldBoundsX - curr.bounds.x
          if prevLyricRight > 0
            lyricLeft = oldBoundsX + curr.lyrics[1].bounds.x
            minLeft = prevLyricRight + ctxt.minLyricWordSpacing
            if lyricLeft < minLeft
              curr.bounds.x += minLeft - lyricLeft
          -- Ne jamais dépasser le bord droit du système (ni le custos) :
          -- on reprend à gauche ce qui dépasse, sans descendre sous
          -- l'espace minimal avec la parole précédente.
          target = self.staffRight
          if js.truthy(rightPoint) and rightPoint > curr.bounds.x
            target = math.min target, rightPoint
          lyricLeftNow = curr.bounds.x + curr.lyrics[1].bounds.x + offset
          lyricRightNow = lyricLeftNow + curr.lyrics[1].bounds.width
          if lyricRightNow > target
            over = lyricRightNow - target
            -- 1. Réduire l'écart avec la parole précédente jusqu'au minimum.
            gap = lyricLeftNow - prevLyricRight
            reduce = math.min over, math.max(0, gap - ctxt.minLyricWordSpacing)
            curr.bounds.x -= reduce
            over -= reduce
            -- 2. Comprimer les espaces antérieurs en cascade : chaque recul
            -- décale aussi les notations qui le suivent (jusqu'à la barre),
            -- donc les paroles gardent leurs écarts entre elles.
            over = compressSpacesBeforeDivider self, ctxt, i, over
          shiftDividerLyrics curr, offset
          -- Barre en fin de système : l'astérisque reste centré sous la
          -- barre, qui garde son espace avant le custos. Sans cela, le
          -- recentrage de la barre et le décalage de l'astérisque divergent :
          -- la barre peut se retrouver sur ou après le custos. Extension du
          -- port (l'oracle svg_spec garde le comportement amont).
          if ctxt.keepLyricsWithinStaffRight and self.custos
            endsLine = true
            k = i + 2
            while k <= lastIndex
              notation = self.score.notations[k]
              unless isClass(notation, TextOnly) or isClass(notation, ChantLineBreak)
                endsLine = false
                break
              k += 1
            if endsLine
              lyric = curr.lyrics[1]
              astHalf = lyric.bounds.width / 2
              lyric.bounds.x = -astHalf
              hi = self.staffRight - astHalf - barWidth
              hi = math.min hi,
                self.custos.bounds.x - minimumDividerSpace(ctxt, curr) - barWidth
              curr.bounds.x = math.min curr.bounds.x, hi
              prevIndex = previousNotationWithLyricsIndex self, i - 1
              if prevIndex
                prevLyricRight = LyricArray.getRight self.score.notations[prevIndex].lyrics
                lo = prevLyricRight + ctxt.minLyricWordSpacing + astHalf
                -- De la place entre la parole précédente et le custos :
                -- pousser la barre jusqu'à l'écart minimal plutôt que de
                -- laisser l'astérisque coller à la parole précédente.
                curr.bounds.x = lo if lo <= hi and curr.bounds.x < lo
                need = lo - curr.bounds.x
                -- Reprendre l'espace aux écarts antérieurs en déplaçant la
                -- notation avec ses paroles, mais sans la barre : l'écart
                -- entre la parole précédente et l'astérisque grandit d'autant.
                need = recoverAsteriskSpace self, ctxt, prevIndex, need
                -- Dernier recours : l'espace n'existe nulle part, décaler
                -- l'astérisque à droite de la barre, sans quitter la portée.
                if need > 0.0001
                  maxShift = math.max 0,
                    self.staffRight - (curr.bounds.x + lyric.bounds.x + lyric.bounds.width)
                  lyric.bounds.x += math.min need, maxShift
                -- S'il reste un recouvrement avec la parole précédente, la
                -- ligne ne tient pas sous les minima : le mot précédent ouvrira
                -- le système suivant (ChantScore.layoutChantLines), à partir
                -- de son début et non de sa dernière syllabe.
                if prevIndex and
                    LyricArray.getLeft(curr.lyrics) < prevLyricRight + ctxt.minLyricWordSpacing - 0.0001
                  wordStart = wordStartIndex self.score, prevIndex, self.notationsStartIndex
                  -- Mot commencé avant la ligne : aucun renvoi ne peut ouvrir
                  -- le système suivant sur un début de mot. La meilleure
                  -- solution restante est de garder la ligne, avec
                  -- l'astérisque décalé dans la portée autant que possible.
                  self.reflowBefore = wordStart if wordStart

-- Signe de répétition (« ij. », « iii. ») sous la barre finale : une espace de
-- mots le sépare du chant qu'il répète. Elle est reprise aux écarts antérieurs
-- les plus larges, autour des barres surtout ; s'il en manque plus de la moitié,
-- le mot précédent ouvre le système suivant avec son signe.
ChantLine.clearRepeatSign = (self, ctxt) ->
  return unless ctxt.keepLyricsWithinStaffRight
  index = previousNotationWithLyricsIndex self, self.notationsStartIndex + self.numNotationsOnLine - 1
  notation = index and self.score.notations[index]
  return unless notation and notation.isDivider and startsWithRepeatSign notation
  prevIndex = previousNotationWithLyricsIndex self, index - 2
  return unless prevIndex
  gap = lyricWordGap ctxt
  need = LyricArray.getRight(self.score.notations[prevIndex].lyrics) + gap -
    LyricArray.getLeft(notation.lyrics)
  return if need <= 0.0001
  if levelGapsBefore(self, ctxt, prevIndex, index - 1, need) > gap / 2
    self.reflowBefore = wordStartIndex self.score, prevIndex, self.notationsStartIndex

-- Dernier garde-fou : aucun élément gravé ne dépasse le bord droit du système.
-- La justification répartit l'espace disponible et la compression absorbe un
-- débordement, mais l'espace minimal d'une barre (minimumDividerSpace) est
-- exclu de la part condensable : une barre forcée en fin de ligne peut donc
-- rester posée au-delà du bord. On reprend ici l'excédent aux écarts entre
-- notations, en commençant par le plus proche de la fin (celui de la barre),
-- et chaque écart retiré décale tout ce qui le suit.
-- Recul du signe de verset (℣. / ℟.) vers la barre ou la clé qui le précède
-- (GR 1961 : le signe est collé à la barre). Le signe est dans la ligne des
-- paroles, sous la portée : il peut passer sous la barre ou la clé sans les
-- masquer. Le recul est borné par la largeur du signe (dimension
-- versesignretreat, en fraction) et par l'écart disponible avec la parole
-- précédente de la même ligne ; en début de ligne (pas de parole précédente)
-- ou sans élément structurel avant, aucun recul.
ChantLine.retreatVerseSigns = (self, ctxt) ->
  rate = ctxt.dimensions and ctxt.dimensions.versesignretreat or 0
  return unless rate > 0
  notations = self.score.notations
  for i = self.notationsStartIndex, self.notationsStartIndex + self.numNotationsOnLine - 1
    curr = notations[i + 1]
    continue unless curr and curr\hasLyrics!
    for j = 1, #curr.lyrics
      lyric = curr.lyrics[j]
      continue unless lyric
      span = verseSignSpan ctxt, lyric
      -- Un span replié à la ligne porte déjà le décalage de son alignement.
      continue unless span and not span.newLine
      -- Une passe précédente a pu poser un recul : on repart du nominal.
      span.xOffset = nil
      -- Parole précédente de la même rangée de paroles.
      prev = nil
      k = i - 1
      while k >= self.notationsStartIndex
        n = notations[k + 1]
        if n\hasLyrics!
          prev = n.lyrics[j]
          break
        k -= 1
      continue unless prev
      -- Élément structurel (barre ou clé) entre cette parole et le signe.
      structural = false
      k = i - 1
      while k >= self.notationsStartIndex
        n = notations[k + 1]
        break if n\hasLyrics!
        if n.isDivider or n.isClef
          structural = true
          break
        k -= 1
      continue unless structural
      left = lyric.notation.bounds.x + lyric.bounds.x
      floor = prev\getRight! + lyricWordGap ctxt
      available = math.min left - floor, left - self.staffLeft
      continue unless available > 0.0001
      width = lyric\measureSubstring ctxt, js.length16(span.text), false, true
      retreat = math.min available, width * rate
      continue unless retreat > 0.0001
      span.xOffset = -retreat

ChantLine.keepWithinStaffRight = (self, ctxt) ->
  return if self.staffRight == math.huge
  notations = self.score.notations
  lastIndex = if self.extraTextOnlyIndex == nil then self.notationsStartIndex + self.numNotationsOnLine else self.extraTextOnlyIndex
  -- Extension : une barre forcée de rester en fin de ligne n'est pas toujours
  -- comptée dans numNotationsOnLine, et les paroles peuvent dépasser leur
  -- notation. Désactivé par défaut, l'oracle svg_spec reste amont.
  if ctxt.keepLyricsWithinStaffRight
    lastIndex = math.max lastIndex, self.furthestLaidOut
  firstIndex = self.notationsStartIndex + 1
  return if lastIndex < firstIndex
  overIndex = nil
  maxRight = -math.huge
  for i = firstIndex, lastIndex
    -- Les paroles peuvent dépasser la notation (astérisque de chœur) : elles
    -- comptent dans le bord droit réel du système.
    right = notations[i].bounds\right!
    if ctxt.keepLyricsWithinStaffRight and notations[i]\hasLyrics!
      right = math.max right, LyricArray.getRight(notations[i].lyrics)
    if right > maxRight
      maxRight = right
      overIndex = i
  excess = maxRight - self.staffRight
  return if excess <= 0.0001
  -- Écart maximal retirable à chaque position, de droite à gauche. La prise
  -- est ensuite répartie au prorata (voir plus bas) et non consommée par les
  -- seules espaces de droite.
  limits = {}
  sumLimits = 0
  -- Plafond propre à chaque barre : l'écart minimal « // » doit survivre au
  -- rabattement du bord droit. Il n'entre pas dans sumLimits : la
  -- répartition ordinaire reste identique tant qu'aucune barre ne l'atteint.
  dividerCaps = {}
  k = overIndex
  -- Marge encore disponible entre les deux paroles encadrantes : les prises
  -- d'espace dans les notations sans parole (barre, texte) décalent aussi la
  -- parole suivante, et ne doivent pas manger l'écart garanti entre deux mots.
  guard = nil
  while k > firstIndex
    gap = math.max 0, notations[k].bounds.x - notations[k - 1].bounds\right!
    if notations[k].isDivider
      dividerCaps[k] = math.max 0, gap - minimumDividerSpace(ctxt, notations[k])
    -- Ne pas retirer les minima typographiques : espace neumatique explicite,
    -- réserve d'unisson (frontière implicite entre deux notes de même
    -- hauteur, même métrique que la distropha) et espace inter-verbal au
    -- début d'un mot.
    minimum = minimumSpaceBetween(ctxt, notations[k - 1], notations[k]) or 0
    if startsWordWithLyrics notations[k]
      minimum = math.max minimum, ctxt.staffInterval * ctxt.dimensions.interwordspacenotes
    gap = math.max 0, gap - minimum if minimum > 0
    guard = nil if guard and k <= guard.prevIndex
    -- Ne jamais manger l'espace minimal entre une parole et la précédente :
    -- retirer ce gap décale la parole d'autant vers la gauche.
    if ctxt.keepLyricsWithinStaffRight and notations[k]\hasLyrics!
      prevLyricRight = 0
      prevLyric = nil
      j = k - 1
      while j >= firstIndex
        if notations[j]\hasLyrics!
          prevLyric = notations[j].lyrics[1]
          prevLyricRight = LyricArray.getRight notations[j].lyrics
          break
        j -= 1
      if prevLyricRight > 0
        required = if prevLyric and continuesWord(prevLyric, notations[k].lyrics[1])
          ctxt.minLyricWordSpacing
        elseif isWordSyllable notations[k].lyrics[1]
          lyricWordGap ctxt
        else
          ctxt.minLyricWordSpacing
        clearance = LyricArray.getLeft(notations[k].lyrics) - prevLyricRight - required
        gap = math.min gap, math.max(0, clearance)
        guard = { prevIndex: j, remaining: math.max(0, clearance) }
    gap = math.min gap, guard.remaining if guard
    limits[k] = gap
    sumLimits += gap
    guard.remaining -= gap if guard
    k -= 1
  return if sumLimits <= 0.0001
  -- Répartition au prorata des écarts retirables : la correction reste
  -- répartie sur toute la ligne au lieu d'être absorbée par les dernières
  -- espaces (une frontière de mot ne tombe pas au plancher pendant que ses
  -- voisines gardent 3 à 7 fois plus).
  total = math.min excess, sumLimits
  factor = total / sumLimits
  takes = {}
  for i = firstIndex + 1, overIndex
    takes[i] = (limits[i] or 0) * factor
  -- Une barre ne descend jamais sous son espace minimal : ce qui aurait dû
  -- lui être pris est reporté sur les écarts qui ont encore de la place. Sans
  -- barre concernée, takes reste exactement la répartition ci-dessus.
  remaining = 0
  for i = firstIndex + 1, overIndex
    cap = dividerCaps[i]
    if cap and takes[i] > cap + 1e-9
      remaining += takes[i] - cap
      takes[i] = cap
  -- Place encore disponible à la position i, plafond de barre compris.
  roomAt = (i) ->
    room = (limits[i] or 0) - takes[i]
    room = math.min room, dividerCaps[i] - takes[i] if dividerCaps[i]
    math.max 0, room
  while remaining > 1e-9
    capacity = 0
    for i = firstIndex + 1, overIndex
      capacity += roomAt i
    break if capacity <= 1e-9
    add = math.min remaining, capacity
    for i = firstIndex + 1, overIndex
      takes[i] += roomAt(i) * add / capacity
    remaining -= add
  shift = 0
  for i = firstIndex + 1, overIndex
    shift += takes[i] or 0
    notations[i].bounds.x -= shift
  for i = overIndex + 1, lastIndex
    notations[i].bounds.x -= shift

-- ChantLine.ts:1819
ChantLine.isSoftAccidentalVisible = (self, index) ->
  notations = self.score.notations
  accidental = notations[index + 1]
  clef = self.startingClef
  inEffect = nil
  i = index - 1
  while i >= self.notationsStartIndex
    notation = notations[i + 1]
    if notation.isAccidental and notation.staffPosition == accidental.staffPosition
      inEffect = notation.accidentalType
      break
    if notation.isClef
      clef = notation
      break
    i -= 1
  if inEffect == nil and clef.defaultAccidental and clef.defaultAccidental.staffPosition == accidental.staffPosition
    inEffect = clef.defaultAccidental.accidentalType
  if accidental.accidentalType == AccidentalType.Natural
    return inEffect != nil and inEffect != AccidentalType.Natural
  inEffect != accidental.accidentalType

-- ChantLine.ts:1858
ChantLine.spaceNeumeBeforeSoftAccidental = (self, ctxt, index) ->
  notations = self.score.notations
  neume = notations[index + 1]
  accidental = notations[index + 2]
  nxt = notations[index + 3]
  if not accidental or not accidental.soft or accidental.firstOfParentheses or not nxt or
      not nxt.isNeume or nxt.firstOfParentheses or
      not (js.is_callable(neume.trailingSpace) and type(neume.trailingSpace) == "table" and neume.trailingSpace.isDefault)
    return
  accidental\setHidden ctxt, not self\isSoftAccidentalVisible(index + 1)
  neume.keepWithNext = accidental.hidden
  neume.allowLineBreakBeforeNext = false
  if accidental.hidden
    splitSpace = 0
    if nxt.notes[1].shape != NoteShape.Quilisma
      splitSpace = ctxt.intraNeumeSpacing
      neume.allowLineBreakBeforeNext = true
    neume.calculatedTrailingSpace += splitSpace - neume.trailingSpace(ctxt)

-- ChantLine.ts:1893
ChantLine.alignHiddenAccidentals = (self) ->
  notations = self.score.notations
  nxt = nil
  i = self.notationsStartIndex + self.numNotationsOnLine - 1
  while i >= self.notationsStartIndex
    notation = notations[i + 1]
    if not isHiddenAccidental(notation)
      nxt = notation
    elseif nxt
      notation.bounds.x = nxt.bounds.x
    i -= 1

-- Espace restant par point de justification si la ligne s'arrêtait après
-- `numNotations` notations : en glouton, une coupure qui laisse la ligne
-- au-delà du plafond (staffInterval × maxextraspace) est refusée et le repli
-- remonte à une coupure antérieure. Ne modifie pas l'état de la ligne.
ChantLine.stretchExceedsLimit = (self, ctxt, numNotations) ->
  return false unless ctxt.greedyStretchLimit
  cap = ctxt.staffInterval * ctxt.maxExtraSpaceInStaffIntervals
  return false if cap == nil or cap == math.huge
  savedCount = self.numNotationsOnLine
  savedToJustify = self.toJustify
  savedIntra = self.numIntraWordPoints
  savedLastLyrics = self.lastLyrics
  savedCustos = self.custos
  self.numNotationsOnLine = numNotations
  self.custos = nil
  prevLyrics = {}
  self\findNeumesToJustify prevLyrics
  self.lastLyrics = prevLyrics
  points = #(self.toJustify or {})
  extraSpace = self\getWhitespaceOnRight ctxt
  exceeds = extraSpace > 0 and extraSpace / math.max(1, points) > cap + 1e-9
  self.numNotationsOnLine = savedCount
  self.toJustify = savedToJustify
  self.numIntraWordPoints = savedIntra
  self.lastLyrics = savedLastLyrics
  self.custos = savedCustos
  exceeds

-- ChantLine.ts:1908
ChantLine.findNeumesToJustify = (self, prevLyrics) ->
  self.toJustify = {}
  self.numIntraWordPoints = 0
  prev = nil
  curr = nil
  nxt = nil
  nextOrCurr = nil
  lastIndex = self.notationsStartIndex + self.numNotationsOnLine
  i = self.notationsStartIndex
  while i < lastIndex
    prev = nextOrCurr
    curr = self.score.notations[i + 1]
    if curr.isAccidental
      i += 1
      nxt = self.score.notations[i + 1]
    else
      nxt = nil
    nextOrCurr = nxt or curr
    if curr and prev
      if not (self.extraTextOnlyIndex != nil and i >= self.extraTextOnlyIndex and isClass(curr, TextOnly))
        LyricArray.mergeIn prevLyrics, prev.lyrics
        if self\canJustifyBefore(prev, curr, nextOrCurr, i, prevLyrics)
          unless nextOrCurr == self.custos and not nextOrCurr\hasLyrics!
            self.toJustify[#self.toJustify + 1] = curr
            self.numIntraWordPoints += 1 if self\isIntraWordGap prevLyrics, nextOrCurr
    i += 1
  LyricArray.mergeIn prevLyrics, nextOrCurr.lyrics if nextOrCurr != nil
  nextOrCurr

-- ChantLine.ts:1951
ChantLine.canJustifyBefore = (self, prev, curr, nextOrCurr, index, prevLyrics) ->
  return false if prev.keepWithNext == true
  if (isClass(prev, Custos) or prev.isClef) and prev.notationIndex != nil and
      self.score.notations[prev.notationIndex + 1] == prev and self\startsWithClefChangeAt(prev.notationIndex)
    return false
  hasLyrics = nextOrCurr\hasLyrics!
  if not curr.isDivider and #prevLyrics > 0 and prevLyrics[1]\allowsConnector! and hasLyrics
    return false unless self\isSyllableGap prevLyrics, nextOrCurr
  return false if isClass nextOrCurr, ChantLineBreak
  return false if index == 0 and self.score.useDropCap and hasLyrics
  true

-- Écart entre deux syllabes : l'option justifyBetweenSyllables rend élastique
-- tout écart qui sépare deux syllabes de mot — y compris à l'intérieur d'un
-- mot, que la césure porte un tiret ou non. Les directives, astérisques et
-- rubriques ne sont pas des syllabes et gardent l'espacement historique. Voir
-- docs/agents/linebreaking.md.
ChantLine.isSyllableGap = (self, prevLyrics, nextOrCurr) ->
  return false unless self.justifyBetweenSyllables
  prevLyric = prevLyrics[1]
  currLyric = nextOrCurr.lyrics and nextOrCurr.lyrics[1]
  (isWordSyllable prevLyric) and (isWordSyllable currLyric)

-- Écart à l'intérieur d'un mot (syllabe de début ou de milieu suivie d'une
-- syllabe médiane ou finale) : compté à part pour que les décisions de
-- coupure continuent de ne compter que les points inter-mots.
ChantLine.isIntraWordGap = (self, prevLyrics, nextOrCurr) ->
  prevLyric = prevLyrics[1]
  currLyric = nextOrCurr.lyrics and nextOrCurr.lyrics[1]
  continuesWord prevLyric, currLyric

-- Nombre de points de justification inter-mots : seuls eux décident de la
-- justification (moyenne comparée à maxextraspace), pour que l'option
-- n'ouvre ni ne déplace aucune coupure.
ChantLine.countInterWordPoints = (self) ->
  #(self.toJustify or {}) - (self.numIntraWordPoints or 0)

-- Écart courant devant un point de justification et nature de cet écart.
ChantLine.gapBeforePoint = (self, notation) ->
  return nil unless notation and notation.lyrics and notation.lyrics[1]
  notations = self.score.notations
  index = notation.notationIndex
  index = js.arr_indexof notations, notation if index == nil
  return nil if index == nil
  currLyric = notation.lyrics[1]
  k = index - 1
  while k >= self.notationsStartIndex
    prev = notations[k + 1]
    p = prev and prev.lyrics and prev.lyrics[1]
    if p and p.originalText
      -- getRight exclut le tiret (il est ajouté à part à la gravure) : l'écart
      -- est bien l'espace libre entre les deux syllabes. `collapsible` : le
      -- couple passe par le seuil du tiret dans adjustConnectors, qui reprend
      -- l'espace s'il est trop étroit ; un tiret forcé ou empêché garde son
      -- espace telle quelle.
      gap = currLyric\getLeft! - p\getRight!
      collapsible = p\allowsConnector! and not p.preventConnector and not p.forceConnector
      return { gap: gap, intraWord: continuesWord(p, currLyric), collapsible: collapsible, currLyric }
    k -= 1
  nil

-- Espace minimal à donner à un point pour que l'écart reste visible : à
-- l'intérieur d'un mot, adjustConnectors reprend une espace plus petite que le
-- tiret (les syllabes se rapprochent, le mot se lit d'un bloc). Il faut donc
-- de quoi loger le tiret, sinon le point n'est pas utilisé et sa part va aux
-- autres.
ChantLine.justifyMinimum = (self, ctxt, notation) ->
  return 0 if ctxt.alwaysDrawConnector
  info = self\gapBeforePoint notation
  return 0 unless info and info.intraWord and info.collapsible
  math.max 0, ctxt.hyphenThreshold * ctxt.hyphenWidth - info.gap

-- Répartition de l'espace à justifier (option justifyBetweenSyllables) :
-- l'espace disponible est intégralement réparti sur les écarts entre
-- syllabes (intra-mot compris) et autour des barres, sans plafond total qui
-- laisserait la ligne non remplie (l'utilisateur préfère justifier). Chaque
-- écart intra-mot reçoit au moins de quoi loger le tiret (justifyMinimum),
-- sinon adjustConnectors reprendrait l'espace ; si le total ne suffit pas
-- pour tous, les minima les plus élevés sont écartés au profit des autres
-- points, et la part restante est égalisée (remplissage par paliers).
-- Un même écart physique n'est compté qu'une fois ; les points nuls
-- (sentinelle de custos) sont ignorés.
ChantLine.justifyAnchor = (self, notation, lastIndex) ->
  notations = self.score.notations
  index = if notation then notation.notationIndex
  index = js.arr_indexof notations, notation if notation and index == nil
  return nil if index == nil or index < 0
  return nil if index < self.notationsStartIndex or index >= lastIndex
  anchor = index
  while anchor < lastIndex - 1 and notations[anchor] and notations[anchor].hasNoWidth
    anchor += 1
  anchor

ChantLine.distributeJustifySpace = (self, ctxt, toJustify, extraSpace) ->
  increments = {}
  n = #toJustify
  for i = 1, n
    increments[i] = 0
  return increments if n == 0 or extraSpace <= 0
  lastIndex = self.notationsStartIndex + self.numNotationsOnLine
  groups = {}
  byAnchor = {}
  for i = 1, n
    point = toJustify[i]
    if point
      anchor = self\justifyAnchor point, lastIndex
      if anchor != nil
        existing = byAnchor[anchor]
        if existing
          minimum = self\justifyMinimum ctxt, point
          existing.minimum = math.max existing.minimum, minimum
        else
          group = {
            index: i
            anchor: anchor
            minimum: self\justifyMinimum(ctxt, point)
          }
          groups[#groups + 1] = group
          byAnchor[anchor] = group
  return increments if #groups == 0
  totalMinimum = 0
  for group in *groups
    totalMinimum += group.minimum
  active = {}
  for group in *groups
    active[group] = true
  if totalMinimum > extraSpace + 1e-9
    -- Budget insuffisant pour tous les minima : retirer d'abord les plus
    -- élevés, puis ceux qui dépasseraient à eux seuls la moitié du total.
    sorted = {}
    for group in *groups
      sorted[#sorted + 1] = group
    table.sort sorted, (a, b) -> a.minimum > b.minimum
    sumMinimum = totalMinimum
    for group in *sorted
      if sumMinimum > extraSpace + 1e-9
        active[group] = false
        sumMinimum -= group.minimum
  count = 0
  for group in *groups
    count += 1 if active[group]
  if extraSpace > 0 and count > 1
    for group in *groups
      if active[group] and group.minimum > extraSpace / 2 + 1e-9
        active[group] = false
  count = 0
  for group in *groups
    count += 1 if active[group]
  if count == 0
    -- Aucun point ne satisfait les minima : garder le moins exigeant pour
    -- justifier la ligne plutôt que de tout laisser au bord droit.
    best = nil
    for group in *groups
      if best == nil or group.minimum < best.minimum
        best = group
    if best
      active[best] = true
      count = 1
  return increments if count == 0
  -- Égalisation sous contrainte de minimum : les points dont le minimum
  -- dépasse la part courante sont fixés à leur minimum, le reste est partagé
  -- à parts égales entre les autres.
  remaining = extraSpace
  unassigned = {}
  for group in *groups
    if active[group]
      unassigned[#unassigned + 1] = group
  while #unassigned > 0
    share = remaining / #unassigned
    fixed = false
    next = {}
    for group in *unassigned
      if group.minimum > share + 1e-9
        increments[group.index] = group.minimum
        remaining -= group.minimum
        fixed = true
      else
        next[#next + 1] = group
    if not fixed
      for group in *unassigned
        increments[group.index] = share
      remaining = 0
      break
    unassigned = next
  if remaining > 1e-9
    -- Repli d'arrondi : répartir le reliquat sur les points actifs.
    for group in *groups
      increments[group.index] += remaining / count if active[group]
  increments

-- Écart qui porte chaque incrément : renvoie une table `index de notation
-- (0-based, comme `i` dans justifyElements)` -> incrément à ajouter en
-- ouvrant l'écart devant cette notation. Une notation de largeur nulle ne
-- peut pas ouvrir d'écart : l'incrément est reporté sur la première notation
-- suivante qui a une largeur. Les incréments sont répartis une seule fois par
-- écart (voir distributeJustifySpace).
ChantLine.justifyAddAt = (self, ctxt, toJustify, increments) ->
  notations = self.score.notations
  lastIndex = self.notationsStartIndex + self.numNotationsOnLine
  addAt = {}
  for k = 1, #toJustify
    increment = increments[k] or 0
    if increment > 0
      point = toJustify[k]
      anchor = self\justifyAnchor point, lastIndex
      if anchor != nil
        addAt[anchor] = (addAt[anchor] or 0) + increment
  addAt

-- Application des incréments (option justifyBetweenSyllables) : chaque
-- incrément est appliqué à l'écart qui l'ouvre (voir justifyAddAt). Sans
-- point recevable, le blanc reste au bord droit.
ChantLine.applyCappedJustifySpace = (self, ctxt, toJustify, increments) ->
  notations = self.score.notations
  lastIndex = self.notationsStartIndex + self.numNotationsOnLine
  addAt = self\justifyAddAt ctxt, toJustify, increments
  offset = 0
  for i = self.notationsStartIndex, lastIndex - 1
    curr = notations[i + 1]
    if self.extraTextOnlyIndex != nil and i >= self.extraTextOnlyIndex and isClass(curr, TextOnly)
      continue
    offset += addAt[i] or 0
    if curr == self.custos
      if curr\hasLyrics!
        curr.bounds.x = math.min(curr.bounds.x + (self.staffRight - LyricArray.getRight(curr.lyrics)),
          self.staffRight - curr.bounds.width)
      else
        curr.bounds.x = math.min(curr.bounds.x + offset, self.staffRight - curr.bounds.width)
      continue
    curr.bounds.x += offset

-- ChantLine.ts:1983
ChantLine.getWhitespaceOnRight = (self, ctxt) ->
  notations = self.score.notations
  lastIndex = self.notationsStartIndex + self.numNotationsOnLine
  last = notations[lastIndex]
  if self.extraTextOnlyIndex != nil and isClass(last, TextOnly)
    lastIndex = self.extraTextOnlyIndex
    last = notations[lastIndex]
  lastRightNeume = if last then self\notationRight(last) + last.calculatedTrailingSpace else 0
  lastLyrics = self.lastLyricsBeforeTextOnly or self.lastLyrics
  lastRightLyric = if #lastLyrics > 0 then LyricArray.getRight(lastLyrics, false, true) else 0
  if self.custos
    lastRightNeume += self.custos.bounds.width + self.custos.leadingSpace
    if self.custos\hasLyrics!
      lastRightLyric = LyricArray.getRight self.custos.lyrics, false, true
  elseif ctxt and lastIndex < #notations and self\wantsEolCustos(ctxt)
    lastRightNeume += Glyphs.CustosLong.bounds.width * ctxt.glyphScaling
  reserve = self.hyphenPrefixReserve or 0
  self.staffRight - math.max(lastRightLyric + reserve, lastRightNeume)

-- ChantLine.ts:2018
ChantLine.notationRight = (self, notation) ->
  notations = self.score.notations
  index = notation.notationIndex
  -- ChantLine.ts:2020 teste `notations[index] !== notation` : sans index
  -- (clé de départ copiée sur la ligne), JS lit une case absente et renvoie
  -- les bornes ; `index + 1` sur nil lèverait une erreur en Lua.
  return notation.bounds\right! unless index
  return notation.bounds\right! if notations[index + 1] != notation
  stop = index
  while stop > self.notationsStartIndex and isClass(notations[stop + 1], TextOnly)
    stop -= 1
  math.max notation.bounds\right!, nabcRight(self, index, stop)

-- ChantLine.ts:2032
ChantLine.keepsInArea = (self, index) ->
  score = self.score
  unless score.keptInAreas
    inside = { noLineBreak: false, euouae: false }
    score.keptInAreas = {}
    for notation in *score.notations
      kept = false
      for area in *{ "noLineBreak", "euouae" }
        boundary = notation[area]
        inside[area] = true if boundary and boundary.start
        kept = true if inside[area] and not (boundary and boundary.end)
        inside[area] = false if boundary and boundary.end
      score.keptInAreas[#score.keptInAreas + 1] = kept
  score.keptInAreas[index + 1]

-- ChantLine.ts:2063
ChantLine.isOverlongArea = (self, ctxt, index, overflow) ->
  notations = self.score.notations
  startIndex = index
  while startIndex > 0 and self\keepsInArea(startIndex - 1)
    startIndex -= 1
  return true if startIndex <= self.notationsStartIndex
  if overflow.overlong == nil
    last = index
    while last + 1 < #notations and self\keepsInArea(last)
      last += 1
    spaces = { sum: 0 }
    prev = overflow.prev
    right = overflow.right
    for k = overflow.from, last
      curr = notations[k + 1]
      resetNotation ctxt, curr
      self\spaceNeumeBeforeSoftAccidental ctxt, k if curr.isNeume
      if isHiddenAccidental(curr)
        curr.bounds.x = prev.bounds\right! + prev.calculatedTrailingSpace
        continue
      self\positionNotationElement ctxt, overflow.lyrics, prev, curr, math.huge, spaces
      right = math.max right, self\reachOf(curr)
      LyricArray.mergeIn overflow.lyrics, curr.lyrics if curr\hasLyrics!
      prev = curr unless isClass curr, TextOnly
    self.furthestLaidOut = math.max self.furthestLaidOut, last
    condensable = spaces.sum
    for space in *overflow.condensableSpaces
      if space.notation.notationIndex > startIndex
        condensable += space.condensable
    left = (notation) ->
      m = notation.bounds.x
      for lyric in *notation.lyrics
        if lyric
          m = math.min m, lyric\getLeft!
      m
    overflow.overlong = right - condensable - left(notations[startIndex + 1]) >
      self.staffRight - left(notations[self.notationsStartIndex + 1])
  overflow.overlong

-- ChantLine.ts:2111
ChantLine.startsWithClefChangeAt = (self, index) ->
  notations = self.score.notations
  isPart = (notation) -> (isClass(notation, Custos) or js.truthy(notation.isClef)) and not notation\hasLyrics!
  return false if index < self.notationsStartIndex or not notations[index + 1] or not isPart(notations[index + 1])
  for k = self.notationsStartIndex, index - 1
    return false unless isPart notations[k + 1]
  k = index
  while k < #notations and isPart(notations[k + 1])
    return true if notations[k + 1].isClef
    k += 1
  false

-- ChantLine.ts:2123
ChantLine.reachOf = (self, notation) ->
  right = self\notationRight notation
  if notation\hasLyrics! then math.max(right, LyricArray.getRight(notation.lyrics, false, true)) else right

-- ChantLine.ts:2132
ChantLine.wantsEolCustos = (self, ctxt) ->
  custos = self\eolCustos ctxt
  custos == "always" or (custos == "allowed" and
    allowsCustosBefore(self.score.notations, self.notationsStartIndex + self.numNotationsOnLine))

-- ChantLine.ts:2148
ChantLine.eolCustos = (self, ctxt) ->
  notations = self.score.notations
  lastIndex = self.notationsStartIndex + self.numNotationsOnLine - 1
  last = self.clefLineBreak or notations[lastIndex + 1]
  if last and isClass(last, ChantLineBreak)
    return "always" if last.custos == "force"
    return "never" if last.custos == "none"
  -- Pas de custos après une barre finale (ni devant).
  return "never" if last and isClass(last, DoubleBar)
  nxt = notations[lastIndex + 2]
  return "never" if nxt and isClass(nxt, DoubleBar)
  i = lastIndex
  while i >= self.notationsStartIndex
    if notations[i + 1].isNeume
      notes = notations[i + 1].notes
      return "never" if notes[#notes].noCustos
      break
    i -= 1
  if ctxt.eolCustos == "manual" then "never" else "allowed"

-- ChantLine.ts:2168
ChantLine.justifyElements = (self, ctxt, doJustify, condensableSpaces) ->
  toJustify = self.toJustify or {}
  notations = self.score.notations
  lastIndex = self.notationsStartIndex + self.numNotationsOnLine
  lastNotation = notations[lastIndex]
  extraSpaceBeforeCustos = 0
  if self.staffRight < math.huge and self.custos and lastNotation.keepWithNext
    extraSpaceBeforeCustos = self.custos.bounds.x - self\notationRight(lastNotation) - lastNotation.calculatedTrailingSpace
  if extraSpaceBeforeCustos > 0
    i = 1
    while self.lastLyrics and self.lastLyrics[i]
      lyric = self.lastLyrics[i]
      if lyric\allowsConnector!
        connectorWidth = lyric\getConnectorWidth!
        if ctxt.minLyricWordSpacing < connectorWidth
          shrinkConnector ctxt, lyric, #self.lastLyrics, connectorWidth - extraSpaceBeforeCustos
      i += 1
    self.custos.bounds.x = self\notationRight(lastNotation) + lastNotation.calculatedTrailingSpace
  extraSpace = self\getWhitespaceOnRight!
  if math.abs(extraSpace) < 0.5 or (extraSpace > 0 and ((doJustify and #toJustify == 0) or not doJustify))
    return
  self.condensableSpaces = condensableSpaces
  offset = 0
  increment = extraSpace / #toJustify
  -- Répartition sur tous les écarts (option justifyBetweenSyllables) : sans
  -- l'option, increments reste nil et la répartition uniforme d'exsurge est
  -- conservée.
  increments = if extraSpace > 0 and ctxt.justifyBetweenSyllables
    self\distributeJustifySpace ctxt, toJustify, extraSpace
  -- Chemin réparti : chaque incrément est appliqué une seule fois, à l'écart
  -- qui l'ouvre (voir distributeJustifySpace).
  if increments
    self\applyCappedJustifySpace ctxt, toJustify, increments
    if extraSpaceBeforeCustos > 0
      self.custos.bounds.x = self\notationRight(lastNotation) + lastNotation.calculatedTrailingSpace
    return
  multiplier = 0
  toJustifyIndex = 1
  if extraSpace < 0
    filtered = {}
    for space in *condensableSpaces
      filtered[#filtered + 1] = space if space.condensable > 0
    toJustify = filtered
    -- Ne jamais retirer plus que la part condensable d'un espace : quand le
    -- dépassement dépasse leur somme, le multiplicateur passait sous -1 et
    -- les notes reculaient au-delà de leur propre espace, sous la clé.
    multiplier = if condensableSpaces.sum != 0
      math.max -1, extraSpace / condensableSpaces.sum
    else
      0
    increment = 0
  nextToJustify = toJustify[toJustifyIndex]
  nextIncrement = if increments then increments[toJustifyIndex] else increment
  pendingIncrement = nil
  toJustifyIndex += 1
  incrementOffsetAtNextChance = false
  curr = nil
  prev = nil
  for i = self.notationsStartIndex, lastIndex - 1
    prev = curr
    curr = notations[i + 1]
    if self.extraTextOnlyIndex != nil and i >= self.extraTextOnlyIndex and isClass(curr, TextOnly)
      continue
    if multiplier == 0 and curr == self.custos
      if curr\hasLyrics!
        curr.bounds.x = math.min(curr.bounds.x + (self.staffRight - LyricArray.getRight(curr.lyrics)),
          self.staffRight - curr.bounds.width)
        offset += increment
      else
        curr.bounds.x = math.min(curr.bounds.x + offset, self.staffRight - curr.bounds.width)
      continue
    if multiplier != 0
      if nextToJustify and nextToJustify.notation == curr
        reduce = -multiplier * nextToJustify.condensable
        -- Ne jamais manger la réserve d'unisson (frontière implicite de notes
        -- de même hauteur) : c'est le minimum de la distropha.
        if nextToJustify.minimum
          reduce = math.min reduce, math.max(0, nextToJustify.total - nextToJustify.minimum)
        offset -= reduce
        nextToJustify = toJustify[toJustifyIndex]
        toJustifyIndex += 1
    elseif nextToJustify == curr
      if prev.hasNoWidth
        incrementOffsetAtNextChance = true
        pendingIncrement = nextIncrement
      else
        offset += nextIncrement
      nextToJustify = toJustify[toJustifyIndex]
      toJustifyIndex += 1
      -- `curr` peut être nil après la dernière notation : la branche ci-dessus
      -- s'exécutait déjà avec l'incrément uniforme, on garde ce repli.
      nextIncrement = if increments then (increments[toJustifyIndex] or increment) else increment
    elseif incrementOffsetAtNextChance and not prev.hasNoWidth
      incrementOffsetAtNextChance = false
      offset += pendingIncrement or increment
    curr.bounds.x += offset
  if extraSpaceBeforeCustos > 0
    self.custos.bounds.x = self\notationRight(lastNotation) + lastNotation.calculatedTrailingSpace

-- ChantLine.ts:2288
ChantLine.handleEndBrace = (self, ctxt, note, i) ->
  startBrace = ctxt.lastStartBrace
  return unless startBrace
  k = startBrace.notationIndex
  notations = self.score.notations
  dy = ctxt.intraNeumeSpacing / 2
  startNote = startBrace.note
  y = 0
  if startBrace.isAbove
    y = math.min ctxt\calculateHeightFromStaffPosition(self.score.staffLineCount * 2),
      (startNote.bounds.y - dy), (note.bounds.y - dy)
    for idx = k, i
      n = notations[idx + 1]
      y = math.min y, if n then n.bounds.y - dy else y
  else
    y = math.max ctxt\calculateHeightFromStaffPosition(0),
      (startNote.bounds\bottom! + dy), (note.bounds\bottom! + dy)
    for idx = k, i
      n = notations[idx + 1]
      y = math.max y, if n then n.bounds\bottom! + dy else y
  addAcuteAccent = false
  if startBrace.shape == BraceShape.RoundBrace
    self.braces[#self.braces + 1] = RoundBraceVisualizer.new ctxt,
      startBrace\getAttachmentX(startNote), note.braceEnd\getAttachmentX(note), y, startBrace.isAbove
  else
    addAcuteAccent = true if startBrace.shape == BraceShape.AccentedCurlyBrace
    self.braces[#self.braces + 1] = CurlyBraceVisualizer.new ctxt,
      startBrace\getAttachmentX(startNote), note.braceEnd\getAttachmentX(note), y, startBrace.isAbove, addAcuteAccent
  ctxt.lastStartBrace = nil

-- Étapes nommées de ChantLine.finishLayout : lignes supplémentaires, empilement
-- des épisèmes, accolades et marques ouvertes en fin de ligne.

-- Ajoute une ligne supplémentaire, en fusionnant avec la dernière de même
-- position quand elles se touchent ou se suivent de près.
addLedgerLine = (self, ctxt, x1, x2, staffPosition) ->
  x2 = math.min x2, self.staffRight
  last = nil
  i = #self.ledgerLines
  while i >= 1 and not last
    last = self.ledgerLines[i] if self.ledgerLines[i].staffPosition == staffPosition
    i -= 1
  if last and x1 <= last.x2 and x2 >= last.x1
    last.x1 = math.min last.x1, x1
    last.x2 = math.max last.x2, x2
    return
  if last and x1 > last.x2 and x1 - last.x2 <= ctxt.staffInterval * ctxt.minLedgerSeparation
    halfWidth = (x1 - last.x2) / 2
    last.x2 += halfWidth
    x1 -= halfWidth
  self.ledgerLines[#self.ledgerLines + 1] = { x1: x1, x2: x2, staffPosition: staffPosition }

processElementForLedgerLine = (self, ctxt, line) ->
  offsetX = line.element.neume.bounds.x
  overhang = ctxt.staffInterval * ctxt.dimensions.ledgerlineoverhang
  x1 = if line.x1 == nil then line.element.bounds.x else line.x1
  x2 = if line.x2 == nil then line.endElem.bounds\right! else line.x2
  addLedgerLine self, ctxt, offsetX + x1 - overhang, offsetX + x2 + overhang, line.staffPosition

-- Lignes supplémentaires d'une notation (altération, custos, barre).
processSignForLedgerLine = (self, ctxt, notation) ->
  lines = {}
  overhang = ctxt.staffInterval * ctxt.dimensions.ledgerlineoverhang
  if notation.isAccidental and not notation.hidden
    for isAbove in *{ false, true }
      if hasDrawnLedgerLine(notation, isAbove)
        lines[#lines + 1] = { x1: notation.bounds.x - overhang, x2: notation.bounds\right! + overhang, isAbove: isAbove }
  elseif isClass notation, Custos
    custosOverhang = ctxt.staffInterval * ctxt.dimensions.custosledgerlineoverhang
    isAbove = notation.staffPosition >= ledgerLinePosition(ctxt, true)
    if isAbove or notation.staffPosition <= ledgerLinePosition(ctxt, false)
      lines[#lines + 1] = {
        x1: notation.bounds.x - custosOverhang
        x2: notation.bounds\right! + (if notation == self.custos then 0 else custosOverhang)
        isAbove: isAbove
      }
  elseif notation.isDivider and notation.ledgerLineExtent
    extent = notation.ledgerLineExtent
    lines[#lines + 1] = {
      x1: notation.bounds.x + extent.x1 - overhang
      x2: notation.bounds.x + extent.x2 + overhang
      isAbove: true
    }
  for line in *lines
    addLedgerLine self, ctxt, line.x1, line.x2, ledgerLinePosition(ctxt, line.isAbove)

-- Empile les épisèmes d'une note sur ceux des notes précédentes quand ils
-- s'alignent, et rend la pile à jour.
stackNoteEpisemata = (self, ctxt, neume, note, episemata) ->
  episemata = {} if #note.episemata == 0
  for k = 1, #note.episemata
    episema = note.episemata[k]
    episema.bounds = episema.layoutBounds\clone! if episema.layoutBounds
    spaceBetweenEpisemata = 0
    if #episemata > 0
      spaceBetweenEpisemata = neume.bounds.x + episema.bounds.x -
        (episemata[#episemata].note.neume.bounds.x + episemata[#episemata].bounds\right!)
    if #episemata == 0 or episemata[#episemata].positionHint != episema.positionHint or
        episemata[#episemata].terminating == true or
        episemata[#episemata].alignment == HorizontalEpisemaAlignment.Left or
        episemata[#episemata].alignment == HorizontalEpisemaAlignment.Center or
        episema.alignment == HorizontalEpisemaAlignment.Right or
        episema.alignment == HorizontalEpisemaAlignment.Center or
        (spaceBetweenEpisemata > ctxt.intraNeumeSpacing * 2 and note.glyphVisualizer.glyphCode != GlyphCode.None)
      episemata = { episema }
    else
      newY = nil
      if episema.positionHint == MarkingPositionHint.Below
        newY = math.max episema.bounds.y, episemata[#episemata].bounds.y
      else
        newY = math.min episema.bounds.y, episemata[#episemata].bounds.y
      if episema.bounds.y != newY
        episema.bounds.y = newY
      else
        for l = 1, #episemata
          episemata[l].bounds.y = newY
      newWidth = neume.bounds.x + episema.bounds.x -
        (episemata[#episemata].note.neume.bounds.x + episemata[#episemata].bounds.x)
      if newWidth < 0
        newWidth *= -1
        episemata[#episemata].bounds.x -= newWidth
      episemata[#episemata].bounds.width = newWidth
      episemata[#episemata + 1] = episema
  episemata

-- Accolade ouverte en fin de ligne : elle se ferme sur le custos, ou se
-- prolonge au système suivant.
closeBraceAtLineEnd = (self, ctxt, startBrace, lastIndex) ->
  return unless startBrace != nil
  notations = self.score.notations
  iAfterLoop = lastIndex
  if self.custos
    nextNotation = notations[lastIndex + 1]
    nextNote = nextNotation and nextNotation.notes and nextNotation.notes[1]
    nextNotationButOne = notations[lastIndex + 2]
    nextNoteButOne = nextNotationButOne and nextNotationButOne.notes and nextNotationButOne.notes[1]
    braceEnd = (nextNote and nextNote.braceEnd) or
      (nextNotation and nextNotation.isAccidental and nextNoteButOne and nextNoteButOne.braceEnd)
    if braceEnd
      self.custos.braceEnd = braceEnd
      self\handleEndBrace ctxt, self.custos, iAfterLoop
    else
      self.braceStart = startBrace
      self.custos.braceEnd = BracePoint.new self.custos, startBrace.isAbove, startBrace.shape, BraceAttachment.Right
      self\handleEndBrace ctxt, self.custos, iAfterLoop - 1
      ctxt.lastStartBrace = BracePoint.new nil, startBrace.isAbove, startBrace.shape, BraceAttachment.Left
      ctxt.lastStartBrace.notationIndex = iAfterLoop

-- Liaisons et lignes supplémentaires ouvertes : fermées au bord droit du
-- système quand la ligne n'est pas la dernière.
closeOpenMarks = (self, ctxt, lastIndex, customLedgerLines) ->
  notations = self.score.notations
  openSlurs = ctxt.openSlurs or {}
  for side in *{ "above", "below" }
    startObj = openSlurs[side]
    continue if not startObj or lastIndex >= #notations
    self.slurs[#self.slurs + 1] = Slur.new ctxt, self\startX(startObj), startObj.y, self.staffRight, startObj.y, side == "above"
    startObj.x = nil
  openLedgerLines = ctxt.openLedgerLines or {}
  for side in *{ "above", "below" }
    startObj = openLedgerLines[side]
    continue if not startObj or lastIndex >= #notations
    customLedgerLines[#customLedgerLines + 1] = {
      x1: self\startX(startObj), x2: self.staffRight, staffPosition: ledgerLinePosition(ctxt, side == "above")
    }
    startObj.x = nil
  for line in *customLedgerLines
    line.x1 = math.max line.x1, self.staffLeft
    line.x2 = math.min line.x2, self.staffRight
    self.ledgerLines[#self.ledgerLines + 1] = line

-- ChantLine.ts:2346
ChantLine.finishLayout = (self, ctxt) ->
  self.ledgerLines = {}
  self.slurs = {}
  customLedgerLines = {}
  notations = self.score.notations
  lastIndex = self.notationsStartIndex + self.numNotationsOnLine
  episemata = {}
  startBrace = nil
  positionNonLyricText = (text, neume, rightX, leftX) ->
    leftX = 0 if leftX == nil
    text\setMaxWidth ctxt, self.staffRight - self.textLeft
    text.bounds.x = leftX
    text.bounds.x = (text.bounds.x + rightX - text.bounds.width) / 2 if rightX != nil
    beyondStaffRight = neume.bounds.x + text.bounds\right! - self.staffRight
    text.bounds.x -= beyondStaffRight if beyondStaffRight > 0
    if neume.bounds.x + text.bounds.x < self.textLeft
      text.bounds.x = self.textLeft - neume.bounds.x
  for i = self.notationsStartIndex, lastIndex - 1
    neume = notations[i + 1]
    if isClass neume, Custos
      processSignForLedgerLine self, ctxt, neume
      continue
    processSignForLedgerLine self, ctxt, neume
    if neume.alText
      for text in *neume.alText
        positionNonLyricText text, neume
    if neume.translationText
      for text in *neume.translationText
        if text.endNeume
          endIndex = text.endNeume.notationIndex
          endsOnLine = nil
          if endIndex != nil and notations[endIndex + 1] == text.endNeume
            endsOnLine = endIndex >= i and endIndex < lastIndex
          else
            endsOnLine = false
            for k = i, lastIndex - 1
              endsOnLine = true if notations[k + 1] == text.endNeume
          rightX = nil
          if not endsOnLine
            rightX = self.staffRight
          elseif text.endNeume\hasLyrics!
            rights = {}
            for lyric in *text.endNeume.lyrics
              rights[#rights + 1] = lyric.bounds\right!
            rightX = text.endNeume.bounds.x + js.jsmax(unpack(rights))
          else
            rightX = text.endNeume.bounds\right!
          rightX -= neume.bounds.x
          positionNonLyricText text, neume, rightX
        elseif ctxt.translationCentering == "center"
          lyric = if neume\hasLyrics! then neume.lyrics[1] else nil
          lyricLeft = if lyric then lyric.bounds.x else 0
          lyricRight = if lyric then lyric.bounds.x + lyric.widthWithoutConnector else neume.bounds.width
          positionNonLyricText text, neume, lyricRight, lyricLeft
        else
          positionNonLyricText text, neume
    continue unless neume.isNeume
    for line in *neume.ledgerLines
      processElementForLedgerLine self, ctxt, line
    for j = 1, #neume.notes
      note = neume.notes[j]
      episemata = stackNoteEpisemata self, ctxt, neume, note, episemata
      self\handleSlurs ctxt, note if note.slurs
      self\handleCustomLedgerLines ctxt, note, customLedgerLines if note.customLedgerLines
      self\handleEndBrace ctxt, note, i if note.braceEnd
      if note.braceStart
        ctxt.lastStartBrace = note.braceStart
        startBrace = note.braceStart
        startBrace.notationIndex = i
  blockNotations = {}
  for i = self.notationsStartIndex, lastIndex - 1
    blockNotations[#blockNotations + 1] = notations[i + 1]
  self\alignEpisemaBlocks blockNotations
  closeBraceAtLineEnd self, ctxt, startBrace, lastIndex
  processSignForLedgerLine self, ctxt, self.custos if self.custos
  closeOpenMarks self, ctxt, lastIndex, customLedgerLines

-- ChantLine.ts:2664
ChantLine.startX = (self, startObj) ->
  if startObj.x == nil then self.startingClef.bounds\right! else startObj.x

-- ChantLine.ts:2672
ChantLine.handleCustomLedgerLines = (self, ctxt, note, customLedgerLines) ->
  openLedgerLines = ctxt.openLedgerLines or {}
  ctxt.openLedgerLines = openLedgerLines
  extent = (e) -> (if e == "overhang" then ctxt.dimensions.ledgerlineoverhang else e) * ctxt.staffInterval
  for line in *note.customLedgerLines
    side = if line.isAbove then "above" else "below"
    staffPosition = ledgerLinePosition ctxt, line.isAbove
    x = note.neume.bounds.x + (if line.before then note.bounds.x else note.bounds\right!)
    startObj = openLedgerLines[side]
    if line.kind == "fixed"
      customLedgerLines[#customLedgerLines + 1] = { x1: x - extent(line.left), x2: x + extent(line.right), staffPosition: staffPosition }
    elseif line.kind == "start"
      openLedgerLines[side] = { x: x - extent(line.left), right: line.right } unless startObj
    elseif startObj
      customLedgerLines[#customLedgerLines + 1] = { x1: self\startX(startObj), x2: x + extent(startObj.right), staffPosition: staffPosition }
      openLedgerLines[side] = nil

-- ChantLine.ts:2699
ChantLine.alignEpisemaBlocks = (self, notations) ->
  blocks = {}
  blockOrder = {}
  for notation in *notations
    for note in *(notation.notes or {})
      for episema in *note.episemata
        isAbove = episema.positionHint != MarkingPositionHint.Below
        tuning = note.episemaTuning and note.episemaTuning[if isAbove then "above" else "below"]
        if tuning and tuning.block
          unless blocks[tuning]
            blocks[tuning] = {}
            blockOrder[#blockOrder + 1] = tuning
          blocks[tuning][#blocks[tuning] + 1] = episema
  for tuning in *blockOrder
    episemata = blocks[tuning]
    y = nil
    if episemata[1].positionHint == MarkingPositionHint.Below
      y = -math.huge
      for e in *episemata
        y = math.max y, e.bounds.y
    else
      y = math.huge
      for e in *episemata
        y = math.min y, e.bounds.y
    for e in *episemata
      e.bounds.y = y

-- ChantLine.ts:2720
ChantLine.handleSlurs = (self, ctxt, note) ->
  openSlurs = ctxt.openSlurs or {}
  ctxt.openSlurs = openSlurs
  for mark in *note.slurs
    side = if mark.isAbove then "above" else "below"
    point = Slur.pointOnNote ctxt, note, mark
    startObj = openSlurs[side]
    if mark.kind == "fixed"
      self.slurs[#self.slurs + 1] = Slur.new ctxt, point.x, point.y,
        point.x + mark.width * ctxt.staffInterval, point.y - mark.height * ctxt.staffInterval, mark.isAbove
    elseif mark.kind == "start"
      openSlurs[side] = point unless startObj
    elseif startObj
      y = if startObj.x == nil then point.y else startObj.y
      self.slurs[#self.slurs + 1] = Slur.new ctxt, self\startX(startObj), y, point.x, point.y, mark.isAbove
      openSlurs[side] = nil

-- Élément structurel (clé ou barre) le plus proche à gauche de la notation,
-- sans franchir une parole : c'est lui qu'un préfixe de paroles (℣., ℟.,
-- numéro de verset), dessiné avant la voyelle, ne doit pas recouvrir.
nearestStructural = (line, notation) ->
  return nil unless notation.notationIndex
  notations = line.score.notations
  k = notation.notationIndex - 1
  while k >= line.notationsStartIndex
    n = notations[k + 1]
    break if n\hasLyrics!
    return n if n.isClef or n.isDivider
    k -= 1
  nil

-- Étapes nommées de ChantLine.positionNotationElement : position après la
-- notation précédente, espace condensable, paroles décalées, préfixe réservé.
-- Mêmes ordres d'effets et mêmes arrondis que le corps d'origine.

positionAfterPrev = (self, ctxt, prev, curr, prevLyrics) ->
  fixedX = false
  if (not curr.hasNoWidth or curr.firstWithNoWidth == curr) and prev.firstWithNoWidth
    curr.bounds.x = prev.firstWithNoWidth.bounds.x
    fixedX = true
  else
    curr.bounds.x = prev.bounds\right!
  if (isClass(curr, TextOnly) and self.extraTextOnlyIndex == nil) or
      (not curr\hasLyrics! and prev.calculatedTrailingSpace < 0 and not hasBackspace(ctxt, prev))
    if hasBackspace ctxt, prev
      curr.bounds.x += prev.calculatedTrailingSpace
    curr.calculatedTrailingSpace = if hasBackspace(ctxt, prev) then 0 else prev.calculatedTrailingSpace
    if curr\hasLyrics!
      curr.calculatedTrailingSpace -= curr.lyrics[1].bounds.width
    if isClass(curr, TextOnly) and #curr.lyrics == 1
      curr.lyrics[1]\setMaxWidth ctxt, self.staffRight,
        self.staffRight - LyricArray.getRight(prevLyrics) - ctxt.minLyricWordSpacing
  elseif not fixedX
    curr.bounds.x += prev.calculatedTrailingSpace
  fixedX

-- Barre : espace de son type des deux côtés, puis début de mot éventuel.
placeAfterDivider = (self, ctxt, prev, curr) ->
  if curr.isDivider
    curr.bounds.x += S.barSpace ctxt, curr
    curr.bounds.x = math.max curr.bounds.x, prev.bounds\right! + minimumDividerSpace(ctxt, curr)
  startsWord = not prev.isDivider and not prev.isAccidental and
    self.numNotationsOnLine > 0 and startsWordWithLyrics(curr)
  if startsWord
    curr.bounds.x += ctxt.staffInterval * ctxt.dimensions.interwordspacenotes
  startsWord

-- Alignement des nabc : l'espace avant la notation absorbe le décalage.
alignNabcSpace = (self, ctxt, prev, curr, space) ->
  if curr.firstOfParentheses or curr.nabcNeumes
    notations = self.score.notations
    stop = if prev.notationIndex != nil and notations[prev.notationIndex + 1] == prev then prev.notationIndex else self.notationsStartIndex
    shift = math.max 0, nabcRight(self, curr.notationIndex - 1, stop) - prev.bounds\right!
    if ctxt.nabcAlignment == "neume"
      for nabc in *(curr.nabcNeumes or {})
        shift += math.max 0, (if nabc then -nabc.bounds.x else 0)
    curr.bounds.x += shift
    space.total += shift

-- Décalage des paroles marquées `clear` : jusqu'à la notation précédente ou la
-- fin des paroles précédentes.
clearedLyricsShift = (self, curr, prev, prevLyrics) ->
  shift = 0
  for lyric in *curr.lyrics
    continue unless lyric.clear
    shift = math.max shift, prev.bounds\right! - lyric\getLeft!
    if #prevLyrics > 0
      shift = math.max shift, LyricArray.getRight(prevLyrics) - curr.bounds.x
  shift

-- Première notation d'une ligne : borner les paroles à gauche et rendre leur
-- bord droit maximal (l'appelant décide alors si l'ensemble tient).
boundFirstNotationLyrics = (self, ctxt, curr, space) ->
  maxRight = self\notationRight(curr) + curr.calculatedTrailingSpace
  for i = 1, #curr.lyrics
    currLyric = curr.lyrics[i]
    needsConnector = currLyric\allowsConnector! and currLyric.dropCap and currLyric.originalText and currLyric.text == ""
    currLyric\setNeedsConnector needsConnector
    minLeft = math.max self.staffLeft - self.paddingLeft,
      self.startingClef.bounds\right! + ctxt.intraNeumeSpacing / 2
    if currLyric\getLeft! < minLeft
      curr.bounds.x -= currLyric\getLeft! - minLeft
    space.condensable = math.min space.condensable, currLyric\getLeft! - minLeft
    maxRight = math.max maxRight, currLyric\getRight! - (currLyric.protrusionWidth or 0)
  maxRight

-- Largeurs de connecteur des paroles précédentes, de droite à gauche.
setTrailingConnectorWidths = (self, ctxt, curr, prevLyrics) ->
  i = math.min(#curr.lyrics, #prevLyrics) - 1
  while i >= 0
    pLyrics = prevLyrics[i + 1]
    if pLyrics and pLyrics.needsConnector and js.truthy(pLyrics.connectorWidth)
      currLyricLeft = curr.lyrics[i + 1]\getLeft!
      prevLyricRight = pLyrics\getRight! - pLyrics.connectorWidth
      spaceBetweenSyls = currLyricLeft - prevLyricRight
      spaceBetweenSyls = 0 if spaceBetweenSyls >= ctxt.hyphenWidth
      -- Connecteur forcé (tiret écrit dans le GABC) : garder l'espace
      -- minimal des fins de ligne, au lieu de l'écraser à l'espace restant.
      if pLyrics.forceConnector and spaceBetweenSyls > 0 and
          spaceBetweenSyls < ctxt.minLyricWordSpacing
        spaceBetweenSyls = ctxt.minLyricWordSpacing
      pLyrics\setConnectorWidth spaceBetweenSyls
    i -= 1

-- Un préfixe de paroles déborde à gauche de sa note : après une clé ou une
-- barre, lui réserver la place, puis retirer l'excédent des espaces
-- condensables qui précèdent. Rend le décalage appliqué (0 sans effet).
reservePrefixSpace = (self, ctxt, curr, prevLyrics, condensableSpaces) ->
  hasPrefix = false
  if curr\hasLyrics!
    for lyric in *curr.lyrics
      hasPrefix = true if hasLyricPrefix ctxt, lyric
  structural = if hasPrefix then nearestStructural(self, curr) else nil
  return 0 unless structural
  minLeft = structural.bounds\right! + ctxt.intraNeumeSpacing / 2
  shift = 0
  for lyric in *curr.lyrics
    continue unless hasLyricPrefix ctxt, lyric
    shift = math.max shift, minLeft - lyric\getLeft!
  return 0 unless shift > 0.01
  curr.bounds.x += shift
  -- Réduction maximale encore permise avant de recoller à la clé/barre ou à la
  -- parole précédente : on retire l'excédent des espaces condensables qui
  -- précèdent, de droite à gauche.
  allowed = math.huge
  for i, lyric in ipairs curr.lyrics
    continue unless hasLyricPrefix ctxt, lyric
    allowed = math.min allowed, math.max(0, lyric\getLeft! - minLeft)
    if prevLyrics[i]
      allowed = math.min allowed,
        math.max(0, lyric\getLeft! - prevLyrics[i]\getRight! - ctxt.minLyricWordSpacing)
  if allowed < math.huge
    runSum = 0
    k = #condensableSpaces
    while k >= 1
      s = condensableSpaces[k]
      break if s.notation\hasLyrics!
      runSum += s.condensable
      k -= 1
    excess = runSum - allowed
    k = #condensableSpaces
    while k >= 1 and excess > 0.0001
      s = condensableSpaces[k]
      break if s.notation\hasLyrics!
      take = math.min s.condensable, excess
      s.condensable -= take
      condensableSpaces.sum -= take
      excess -= take
      k -= 1
  shift

-- ChantLine.ts:2752
ChantLine.positionNotationElement = (self, ctxt, prevLyrics, prev, curr, rightNotationBoundary, condensableSpaces) ->
  condensableSpaces = { sum: 0 } if condensableSpaces == nil
  condensableSpaces.sum = 0 if condensableSpaces.sum == nil
  space = { notation: curr, total: 0, condensable: 0 }
  fixedX = positionAfterPrev self, ctxt, prev, curr, prevLyrics
  -- Une barre reçoit l'espace de son type des deux côtés (bar@..., Gregorio) :
  -- après le glyphe dans Divider.performLayout, avant ici.
  startsWord = placeAfterDivider self, ctxt, prev, curr
  startsWithClefChange = (isClass(curr, Custos) or js.truthy(curr.isClef)) and curr.notationIndex != nil and
    self.score.notations[curr.notationIndex + 1] == curr and self\startsWithClefChangeAt(curr.notationIndex)
  if curr.hasNoWidth or fixedX
    space.total = 0
    space.condensable = 0
  elseif self.extraTextOnlyIndex != nil and isClass(curr, TextOnly)
    curr.bounds.x = 0
    space.total = 0
    space.condensable = 0
  else
    space.total = curr.bounds.x - prev.bounds\right!
    space.condensable = if hasBackspace(ctxt, prev) then 0 else space.total * ctxt.condensingTolerance
    -- Un espace neumatique explicite (« / », « // », blanc de mélisme) ne se
    -- comprime pas sous l'espace interneumatique ordinaire, et la réserve
    -- d'unisson n'est pas compressible : la compression de ligne ne doit
    -- jamais rendre une coupure plus serrée qu'une séparation ordinaire.
    -- Voir docs/agents/linebreaking.md.
    minimum = minimumSpaceBetween ctxt, prev, curr
    if minimum
      space.condensable = math.min space.condensable, math.max(0, space.total - minimum)
    -- L'espace avant une barre ne se comprime pas sous « // ».
    if curr.isDivider
      space.condensable = math.min space.condensable,
        math.max 0, space.total - minimumDividerSpace(ctxt, curr)
    alignNabcSpace self, ctxt, prev, curr, space
  space.condensable = 0 if startsWithClefChange
  -- L'espace inter-verbal ajouté au début d'un mot est lui aussi un minimum :
  -- la condensation ne doit pas souder les notes de deux mots.
  if startsWord
    space.minimum = math.max space.minimum or 0,
      ctxt.staffInterval * ctxt.dimensions.interwordspacenotes
  cleared = false
  for lyric in *curr.lyrics
    cleared = true if lyric.clear
  if cleared
    shift = clearedLyricsShift self, curr, prev, prevLyrics
    curr.bounds.x += shift
    space.total += shift
    space.condensable = 0
  if #prevLyrics == 0
    maxRight = boundFirstNotationLyrics self, ctxt, curr, space
    if maxRight > rightNotationBoundary + condensableSpaces.sum + space.condensable
      return false
    condensableSpaces[#condensableSpaces + 1] = space
    condensableSpaces.sum += space.condensable
    return true
  else
    if curr.firstOfSyllable and #prevLyrics > 0 and not curr\hasLyrics!
      curr.bounds.x = math.max curr.bounds.x, prevLyrics[1]\getRight!
      space.total = curr.bounds.x - prev.bounds\right!
      space.condensable = if startsWithClefChange then 0 else space.total * ctxt.condensingTolerance
  space.condensable = 0 if isClass curr, ChantLineBreak
  if curr\hasLyrics! == false
    if self\notationRight(curr) + curr.calculatedTrailingSpace > rightNotationBoundary + condensableSpaces.sum + space.condensable
      return false
    condensableSpaces[#condensableSpaces + 1] = space
    condensableSpaces.sum += space.condensable
    return true
  condensed = false
  while true
    hasShifted = false
    atLeastOneWithoutConnector = false
    for i = 1, #curr.lyrics
      continue unless curr.lyrics[i].originalText
      prevLyricRight = 0
      condensableSpacesSincePrevLyric = { sum: 0 }
      condensableSpaceSincePrevLyric = nil
      if i <= #prevLyrics and prevLyrics[i]
        prevLyricRight = prevLyrics[i]\getRight!
        notationI = #condensableSpaces - 1
        while notationI >= 0 and condensableSpaces[notationI + 1].notation != prevLyrics[i].notation
          notationI -= 1
        if notationI >= 0
          for k = notationI + 2, #condensableSpaces
            condensableSpacesSincePrevLyric[#condensableSpacesSincePrevLyric + 1] = condensableSpaces[k]
          condensableSpacesSincePrevLyric.sum = sumCondensable condensableSpacesSincePrevLyric
        else
          condensableSpacesSincePrevLyric.sum = 0
        condensableSpacesSincePrevLyric.sum = 0 if cleared
      curr.lyrics[i]\setNeedsConnector false
      currLyricLeft = curr.lyrics[i]\getLeft!
      unless prevLyrics[i] and prevLyrics[i]\allowsConnector!
        extraSpace = currLyricLeft - prevLyricRight - ctxt.minLyricWordSpacing
        if extraSpace < 0
          shift = prevLyricRight + ctxt.minLyricWordSpacing - currLyricLeft
          curr.bounds.x += shift
          condensableSpaceSincePrevLyric = 0
          hasShifted = shift > 0.5
        else
          condensableSpaceSincePrevLyric = extraSpace
      else
        if not ctxt.alwaysDrawConnector and
            prevLyricRight + 0.1 > currLyricLeft - condensableSpacesSincePrevLyric.sum - space.condensable
          shift = prevLyricRight - currLyricLeft
          if shift < -0.1
            -- Ne jamais comprimer un écart sous son minimum (espace
            -- neumatique, réserve d'unisson) : on ne rapproche que ce que les
            -- espaces condensables peuvent céder.
            available = space.condensable
            for s in *condensableSpacesSincePrevLyric
              available += s.condensable
            if -shift > available + 1e-9
              shift = -available
            if shift < -0.1
              multiplier = shift / (condensableSpacesSincePrevLyric.sum + space.condensable)
              offset = 0
              for s in *condensableSpacesSincePrevLyric
                offset += multiplier * s.condensable
                s.notation.bounds.x += offset
          curr.bounds.x += shift
          condensableSpaceSincePrevLyric = 0
          atLeastOneWithoutConnector = true
          hasShifted = shift > 0.5
        else
          if ctxt.minLyricWordSpacing < ctxt.hyphenWidth
            spaceBetweenSyls = currLyricLeft - prevLyricRight
            if spaceBetweenSyls < ctxt.hyphenWidth
              shrinkConnector ctxt, prevLyrics[i], #prevLyrics, spaceBetweenSyls
          prevLyrics[i]\setNeedsConnector true
          prevLyricRight = prevLyrics[i]\getRight!
          if prevLyricRight + 0.1 > currLyricLeft
            shift = prevLyricRight - currLyricLeft
            curr.bounds.x += shift
            condensableSpaceSincePrevLyric = 0
            hasShifted = shift > 0.5
          else
            condensableSpaceSincePrevLyric = currLyricLeft - prevLyricRight
      if condensableSpaceSincePrevLyric != nil
        if condensableSpaceSincePrevLyric < condensableSpacesSincePrevLyric.sum + space.condensable
          multiplier = condensableSpaceSincePrevLyric / (condensableSpacesSincePrevLyric.sum + space.condensable)
          space.condensable *= multiplier
          if condensableSpacesSincePrevLyric.sum != 0
            for s in *condensableSpacesSincePrevLyric
              s.condensable *= multiplier
            condensed = true
    break unless #curr.lyrics > 1 and hasShifted and atLeastOneWithoutConnector
  condensableSpaces.sum = sumCondensable(condensableSpaces) if condensed
  curr.bounds.x += clearedLyricsShift(self, curr, prev, prevLyrics) if cleared
  -- Un préfixe de paroles déborde à gauche de sa note : après une clé ou une
  -- barre, lui réserver la place (voir reservePrefixSpace).
  prefixShift = reservePrefixSpace self, ctxt, curr, prevLyrics, condensableSpaces
  if prefixShift > 0.01
    space.total += prefixShift
    space.condensable = 0
  setTrailingConnectorWidths self, ctxt, curr, prevLyrics
  if self\notationRight(curr) + curr.calculatedTrailingSpace < rightNotationBoundary + condensableSpaces.sum + space.condensable and
      (rightNotationBoundary == math.huge or
       LyricArray.getRight(curr.lyrics, true, true) <= self.staffRight + condensableSpaces.sum + space.condensable)
    if prev.isAccidental and not prev.hidden
      shift = curr.bounds.x - prev.bounds.width - prev.calculatedTrailingSpace - prev.bounds.x
      prev.bounds.x += shift
      if math.abs(shift) > 0.1
        lastCondensable = condensableSpaces[#condensableSpaces]
        condensableSpaces.sum -= lastCondensable.condensable
        lastCondensable.condensable = 0
    condensableSpaces[#condensableSpaces + 1] = space
    condensableSpaces.sum += space.condensable
    return true
  false

-- ChantLine.ts:3110
ChantLine.repeatVerseNumbers = (self, ctxt, index) ->
  notations = self.score.notations
  notation = notations[index + 1]
  return if not ctxt.repeatVerseNumbers or not notation\hasLyrics!
  repeated = false
  for lyricIndex = 1, #notation.lyrics
    lyric = notation.lyrics[lyricIndex]
    continue unless lyric.verseNumberInEffect and lyric.originalText
    beforeFound = false
    for i = self.notationsStartIndex, index - 1
      before = notations[i + 1].lyrics[lyricIndex]
      if before and before.originalText
        beforeFound = true
        break
    continue if beforeFound
    lyric.repeatedVerseNumber = lyric\getRepeatedVerseNumber ctxt
    repeated = true
  notation\alignLyrics ctxt if repeated

-- ChantLine.ts:3128
ChantLine.lyricRow = (self, index) ->
  if index < #self.lyricRows then self.lyricRows[index + 1] else self.numLyricLines

return {
  :ChantLine, :isClass, :isHiddenAccidental, :startsWordWithLyrics, :isClefLineBreak
  :isTextOnlyBeforeDivider, :goesBelowLyrics, :startsTextOnlyLine, :allowsCustosBefore
  :copyBeginningLyrics, :resetNotation, :hasBackspace, :shrinkConnector, :sumCondensable
  :breakableSpaceRegex, :isUnbreakableBefore, :noteCounts, :splitCandidates
  :hasVerseSign
}
