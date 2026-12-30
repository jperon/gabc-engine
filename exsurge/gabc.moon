-- Port of Exsurge.Gabc.ts (40a2f01).  The editing API (updateMappingsFromSource,
-- diff, serialization) is out of scope for rendering and raises.

js = require "exsurge.js"
R = require "exsurge.regex"
oop = require "exsurge.oop"
bit = require "bit"
core = require "exsurge.core"
{ :Pitch, :Point, :Rect, :Margins, :Size, :Step } = core
CT = require "exsurge.chantconst"
{ :LiquescentType, :NoteShape, :NoteShapeModifiers } = CT
D = require "exsurge.drawing"
rubrics = require "exsurge.rubrics"
{ :MarkingPositionHint, :LyricType, :Lyric, :LyricArray, :AboveLinesText, :ChoralSign
  :NabcChoralSign, :TranslationText, :DefaultTrailingSpace, :GlyphCode, :Annotation, :Annotations
  :LyricTieSpecials, :VerseNumber } = D
T = require "exsurge.text"
languages = T.language
C = require "exsurge.chant"
{ :Note, :ChantMapping, :ChantScore, :ChantDocument, :Clef, :DoClef, :FaClef, :TrebleClef
  :ChantLineBreak, :ChiRhoClef, :TextOnly } = C
Markings = require "exsurge.markings"
Signs = require "exsurge.signs"
Neumes = require "exsurge.neumes"
{ :escapeChar, :escapedCharSource, :restoreEscapes } = require "exsurge.gabcescapes"
tex = require "exsurge.texlengths"

band = bit.band
bor = bit.bor
bnot = bit.bnot

local JS_parseInt, readSource, getNabcLines, getLyricLines, splitLyricLine, applyLyricLines, splitNabc, applyHeader, modeText, createMappingsFromSource, startParsing, finishMappings, createMappingsFromWords, createMappingFromWord, createSyllableLyrics, createLyric, makeLyric, parseNotations, joinElements, createNeumesFromNotes, createFusedNeumes, createNoteFromData, processInstructionForNote, endAutomaticBrace, processDecorationForNote, processEpisemaTuning, customLedgerLine, setStaffPositionAndOffset, gabcHeightToExsurgeHeight, getStaffPositionOffset, lyricTextIndex, linkTranslation, endTrailingAreas, markBracketStart, markNoLineBreakStart, markAutoFusionStart, setAreaBoundaries, readSyllableControls, NeumeBuilder, states, TrailingSpaceForAccidental, TrailingSpaceMultiple, NeumeSpace, createClef, splitWordsAfresh, maskWordEnds, splitMaskedWords, splitWords, nonEmptyWords, parseWord, setAutomaticLeanings, nextGregorioGlyph, splitFusion, fusedGlyphOfNeume, isLinea, isEmptyWord, isEmptyMaskedWord, maskGabc, maskGabcNow, findHeaderEnd, matchHeaderLine, camelCaseKey, headerTextValue, hasAreas, mergeAreas, hasMarks, openStylesKey, openStylesAfter, openStylesAfterLines, openingTags, replaceLyricTies, joinNabc, headerLines, GabcHeader, punctuationAtStart, elementCountForNotations, completeGregorioGlyphs, languagesByName, languagesByCenteringScheme, marksForNext, needToEndBrace, lastMasked, isAutoFusible, startsAutoFusedGlyph, isTailLiquescent, isNeverFused, isPlainPunctum, punctuationRegex, headerAnnotations

gabcStaffPosition = Neumes.gabcStaffPosition

-- Gabc.ts:129
isLinea = (note) ->
  note.shape == NoteShape.Default and (band(note.shapeModifiers, NoteShapeModifiers.Linea) != 0 or js.truthy(note.linea))

-- Gabc.ts:134
fusedGlyphOfNeume = (neume, fused) ->
  kind = nil
  if js.isa(neume, Neumes.Punctum) or js.isa(neume, Neumes.Oriscus)
    kind = Neumes.FusedGlyphKind.Punctum
  elseif js.isa neume, Neumes.Virga
    kind = if band(neume.notes[1].shapeModifiers, NoteShapeModifiers.Reverse) != 0 then Neumes.FusedGlyphKind.VirgaReversa else Neumes.FusedGlyphKind.Virga
  elseif js.isa neume, Neumes.Clivis
    kind = Neumes.FusedGlyphKind.Flexus
  elseif js.isa(neume, Neumes.Podatus) or js.isa(neume, Neumes.PesQuassus)
    kind = Neumes.FusedGlyphKind.Pes
  elseif js.isa neume, Neumes.Porrectus
    kind = Neumes.FusedGlyphKind.Porrectus
  else
    return nil
  { kind: kind, notes: neume.notes, fused: fused }

-- Gabc.ts:153
isAutoFusible = (note) ->
  switch note.shape
    when NoteShape.Default then not isLinea note
    when NoteShape.Oriscus, NoteShape.Quilisma then true
    when NoteShape.Virga then band(note.shapeModifiers, NoteShapeModifiers.Reverse) == 0
    else false

-- Gabc.ts:169
startsAutoFusedGlyph = (note) ->
  js.truthy(note.fused) or note.shape != NoteShape.Default or js.truthy(note.quadratum) or
    js.truthy(note.quilismaQuadratum) or band(note.liquescent, LiquescentType.InitioDebilis) != 0

-- Gabc.ts:177
isTailLiquescent = (note) -> band(note.liquescent, bnot(LiquescentType.InitioDebilis)) != 0

-- Gabc.ts:181
isNeverFused = (note) -> note.shape == NoteShape.Stropha or isLinea(note)

-- Gabc.ts:184
isPlainPunctum = (note) ->
  note.shape == NoteShape.Default and not isLinea(note) and not note.quadratum and not note.quilismaQuadratum

completeGregorioGlyphs = {
  "scandicus": true, "pesQuadratum": true, "salicusFlexus": true, "ancus": true
  "torculusLiquescens": true, "torculusResupinusFlexus": true, "porrectusFlexus": true
}

-- Gabc.ts:204
nextGregorioGlyph = (notes, index) ->
  first = notes[index + 1]
  position = (i) -> gabcStaffPosition notes[i + 1]
  canAdd = (i) ->
    i < #notes and not notes[i + 1].fused and band(notes[i + 1].liquescent, LiquescentType.InitioDebilis) == 0
  endp = index + 1
  if first.shape == NoteShape.Inclinatum
    while canAdd(endp) and notes[endp + 1].shape == NoteShape.Inclinatum and position(endp) != position(endp - 1)
      endp += 1
    return { length: endp - index }
  elseif first.shape == NoteShape.Stropha
    while endp - index < 3 and canAdd(endp) and notes[endp + 1].shape == NoteShape.Stropha and position(endp) == position(index)
      endp += 1
    return { length: endp - index }
  elseif first.shape == NoteShape.Virga
    if band(first.shapeModifiers, NoteShapeModifiers.Reverse) != 0
      return { length: 1, kind: Neumes.FusedGlyphKind.VirgaReversa }
    while endp - index < 3 and canAdd(endp) and notes[endp + 1].shape == NoteShape.Virga and
        band(notes[endp + 1].shapeModifiers, NoteShapeModifiers.Reverse) == 0 and position(endp) == position(index)
      endp += 1
    if endp - index == 1
      return { length: 1, kind: Neumes.FusedGlyphKind.Virga }
    return { length: endp - index }
  return { length: 1 } if isLinea first
  return { length: 1, kind: Neumes.FusedGlyphKind.Punctum } if isTailLiquescent first
  isNormalPunctum = first.shape == NoteShape.Default and band(first.liquescent, LiquescentType.InitioDebilis) == 0
  type = if first.quadratum then "quadratum" elseif first.quilismaQuadratum then "quilismaQuadratum" else "punctum"
  while canAdd endp
    note = notes[endp + 1]
    interval = position(endp) - position(endp - 1)
    nextType = nil
    break if math.abs(interval) > 5
    if note.shape == NoteShape.Oriscus and band(note.shapeModifiers, NoteShapeModifiers.Stemmed) != 0
      nextType = "pesOriscus" if type == "punctum" and interval > 0
    elseif isPlainPunctum(note) and interval != 0
      if type == "punctum"
        nextType = if interval > 0 then "pes" else "flexus"
      elseif type == "pes"
        if interval < 0 then nextType = "torculus"
        elseif isNormalPunctum then nextType = "scandicus"
      elseif type == "quadratum"
        nextType = if interval > 0 then "pesQuadratum" else "flexus"
      elseif type == "quilismaQuadratum"
        nextType = "pesQuadratum" if interval > 0
      elseif type == "pesOriscus"
        nextType = "salicus" if interval > 0
      elseif type == "salicus"
        nextType = "salicusFlexus" if interval < 0
      elseif type == "flexus"
        if interval > 0
          nextType = "porrectus" if isNormalPunctum
        elseif band(note.liquescent, LiquescentType.Small) != 0
          nextType = "ancus"
      elseif type == "torculus"
        if interval > 0 then nextType = "torculusResupinus"
        elseif note.liquescent == LiquescentType.Small then nextType = "torculusLiquescens"
      elseif type == "torculusResupinus" or type == "porrectus"
        nextType = type .. "Flexus" if interval < 0
    break if nextType == nil
    type = nextType
    if completeGregorioGlyphs[type] or isTailLiquescent(note)
      endp += 1
      break
    endp += 1
  if type == "torculus" and first.shape == NoteShape.Oriscus
    return { length: 1, kind: Neumes.FusedGlyphKind.Punctum, fusesNext: true }
  kinds = {
    punctum: Neumes.FusedGlyphKind.Punctum
    quadratum: Neumes.FusedGlyphKind.Punctum
    quilismaQuadratum: Neumes.FusedGlyphKind.Punctum
    pes: Neumes.FusedGlyphKind.Pes
    flexus: Neumes.FusedGlyphKind.Flexus
    porrectus: Neumes.FusedGlyphKind.Porrectus
  }
  { length: endp - index, kind: kinds[type] }

-- Gabc.ts:333
splitFusion = (notes, fused, previousInterval) ->
  pieces = {}
  add = (kind, glyphNotes) ->
    glyphFused = fused or #pieces > 0
    pieces[#pieces + 1] = { glyph: { kind: kind, notes: glyphNotes, fused: glyphFused }, fused: glyphFused }
  interval = (i) -> gabcStaffPosition(notes[i + 2]) - gabcStaffPosition(notes[i + 1])
  i = 0
  while i < #notes
    if i == #notes - 1
      add (if notes[i + 1].shape == NoteShape.Virga then Neumes.FusedGlyphKind.Virga else Neumes.FusedGlyphKind.Punctum), { notes[i + 1] }
      break
    shift = interval i
    if shift != 0 and i + 1 == #notes - 1
      rest = {}
      for k = i + 1, #notes
        rest[#rest + 1] = notes[k]
      add (if shift < 0 then Neumes.FusedGlyphKind.Flexus else Neumes.FusedGlyphKind.Pes), rest
      break
    if previousInterval >= 0 and shift < 0 and interval(i + 1) > 0
      if i + 2 == #notes - 1
        rest = {}
        for k = i + 1, #notes
          rest[#rest + 1] = notes[k]
        add Neumes.FusedGlyphKind.Porrectus, rest
        break
      add Neumes.FusedGlyphKind.Flexus, { notes[i + 1], notes[i + 2] }
      previousInterval = interval i + 1
      i += 2
      continue
    add Neumes.FusedGlyphKind.Punctum, { notes[i + 1] }
    previousInterval = shift
    i += 1
  pieces

-- Gabc.ts:375
setFinalTrailingSpace = (ctxt, neumes, finalTrailingSpace) ->
  if #neumes > 0
    unless type(finalTrailingSpace) == "table" and finalTrailingSpace.isDefault
      last = neumes[#neumes]
      last.trailingSpace = finalTrailingSpace
      last.keepWithNext = true
      value = if js.is_callable(finalTrailingSpace) then finalTrailingSpace(ctxt) else finalTrailingSpace
      if value > 0
        last.allowLineBreakBeforeNext = true
        last.keepWithNext = true

-- Gabc.ts:399
commentMask = "\u{FDD0}"

-- regexes
areaTagRegex = R.compile [==[<(\/)?(eu|nlba)>]==], "g"
clearRegex = R.compile [==[<\s*clear\s*\/?\s*>]==], "g"
protrusionRegex = R.compile [==[<\s*pr\s*(?::\s*(\d*\.?\d+|\d+\.)\s*)?\/?\s*>]==], "g"
escapeSource = "\\$(" .. escapedCharSource .. ")"
escapeRegex = R.compile escapeSource, "g"
smallCapsSource = "%[^%\\s][^%\\n]*%(?=[^\\n%(]*\\()"
commentSource = "%[^\\n]*\\n?"
commentRegex = R.compile ("<sp>[^<]*?<\\/sp>|<v>[\\s\\S]*?<\\/v>|" .. smallCapsSource .. "|" .. escapeSource ..
  "|(<alt>[\\s\\S]*?<\\/alt>)|(\\((?:\\$[\\s\\S]|[^)$])*\\)?)|(" .. commentSource .. "|\\uFEFF)"), "g"
-- entre crochets (`[nv:%x]`), « % » appartient à la commande, comme pour Gregorio
notesMaskRegex = R.compile (escapeSource .. "|\\[[a-z]+:[^\\]\\n)$]*\\]|(%(?:\\$[^\\n]|[^\\n)$])*|\\n)"), "g"
commentMaskRegex = R.compile [==[\uFDD0]==], "g"
nonEmptyMaskedRegex = R.compile [==[[^\s\uFDD0]]==], ""
syllablesRegex = R.compile [==[(?=[^\s\uFDD0])((?:<v>[\s\S]*?<\/v>|<alt>[\s\S]*?<\/alt>|<sp>[^<]*?<\/sp>|[^(])*)(?:\(?([^)]*)\)?)?]==], "g"
altTranslationRegex = R.compile [==[<alt>(.*?)<\/alt>|\[(alt:)?(.*?)\]]==], "g"
lyricLineRegex = R.compile [==[(<verseNum(?:\s*\/>|>[\s\S]*?<\/verseNum>)(?:<\/[a-z]+>)*\s*)|(<v>[\s\S]*?<\/v>|<alt>[\s\S]*?<\/alt>)|(<sp>[^<]*?<\/sp>|<[^<>]*>)|([\s+-]+)|([\s\S])]==], "gi"
leadingControlsRegex = R.compile ("^(?:" .. (areaTagRegex.source .. "|" .. clearRegex.source .. "|" .. protrusionRegex.source) .. ")*"), ""
notationsRegex = R.compile [==[z0|z[+-]?|Z[+-]?|((?:::|:\?|[,`](?:0\?|\?0?)|\^0?|`0?|,0|[,;][1-8]?|:)['_]*)|(?:[cf]|[cf]b|treble-?|xp-?)[1-5](?:@[cf]b?[1-5])?|\[nocustos\]|\/[0!]|\/\[-?(?:\.\d+|\d+(?:\.\d*)?)\]|\/+| |\!|\[\[|\[[^\[\]]*\]|\]\]?|<\/?nlba>|@\[|(?:-|@(?![cf]b?[1-5]))?[a-npA-NP](?:[oOwWvVrRsxXyY#~\+>_\.'0-9|=q?]|<(?!\/?nlba>)|\[(?!\[)[^\]]*\]?)*|\{([^}]+)\}?]==], "g"
noteMarkRegex = R.compile [==[^(?:\[\[|\]\]?|<\/?nlba>|@\[|\[[^\[\]]*\])$]==], ""
bracketedCommandRegex = R.compile [==[^([a-z]+):(.*)]==], ""
secondClefRegex = R.compile [==[^((?:[cf]|[cf]b|treble-?|xp-?)[1-5])@([cf])(b?)([1-5])$]==], ""
braceSpecRegex = R.compile [==[([ou])(b|cb|cba):([01])(?:([{}])|;([^\]]+))]==], ""
slurRegex = R.compile [==[^([ou])slur:([012])(?:;([^,]+),(.+)|([{}]))$]==], ""
ledgerLineRegex = R.compile [==[^([ou])ll:(?:([01])|(\})|([^;{]+)([;{])(.+))$]==], ""
episemaTuningRegex = R.compile [==[^([ou])h(?::(m|[ou]?[lh])?([+-][^{}]+)?)?([{}])?$]==], ""
headerEndRegex = R.compile [==[(?:^\uFEFF?|\n)[ \t]*(%%+)[ \t\r]*(\n|$)(?:[ \t\r]*\n)*]==], "g"
headerEndLineRegex = R.compile [==[^\s*%%+\s*$]==], ""
headerStartRegex = R.compile [==[^\uFEFF?(?:[ \t\r]*(?:[%#][^\n]*)?\n)*[ \t]*[\w-_.]+[ \t]*:]==], ""
headerLineRegex = R.compile [==[^[ \t]*([\w-_.]+)[ \t]*:\s*(.*?)(;;?[ \t]*(?:%.*)?)?$]==], "i"
headerValueEndRegex = R.compile [==[^(.*?);;?[ \t]*(?:%.*)?$]==], ""
headerEscapedLineRegex = R.compile [==[^[ \t]*([\w-_.]+)[ \t]*:\s*((?:\$[\s\S]?|[^$])*?)(;;?[ \t]*(?:%.*)?)?$]==], "i"
headerEscapedValueEndRegex = R.compile [==[^((?:\$[\s\S]?|[^$])*?);;?[ \t]*(?:%.*)?$]==], ""
headerNotValueRegex = R.compile [==[^[ \t]*(?:[\w-_.]+[ \t]*:|[%#])]==], "i"
headerCommentRegex = R.compile [==[^%.*]==], ""
punctuationRegex = R.compile [==[^[!-/:-@[-`{-~\u00a1-\u00bf\u2010-\u205e]]==], ""
styleTagRegex = R.compile [==[<v>[\s\S]*?<\/v>|<sp>[^<]*?<\/sp>|<(\/)?(i|b|tt|sc|ul|c)>]==], "g"
closingStyleTagsRegex = R.compile [==[<\/(?:i|b|tt|sc|ul|c)>]==], "g"
wordEndRegex = R.compile [==[(<v>[\s\S]*?<\/v>|<alt>[\s\S]*?<\/alt>|<sp>[^<]*?<\/sp>)|\)((?:<\/(?:eu|nlba|i|b|tt|sc|ul|c)>)*)\s(?=[^\)]*(?:\(|$))]==], "g"

-- Motifs constants des fonctions ci-dessous, compilés une seule fois. Une
-- table garde le chunk principal sous la limite de 200 locales de Lua.
-- R.compile ne garde aucun état par exécution (chaque matching construit son
-- contexte), un motif partagé est donc sûr.
patterns =
  camelCasePart: R.compile [==[-([a-z])]==], "g"
  spaceRun: R.compile [==[\s+]==], "g"
  trailingBarSigns: R.compile [==[\|+$]==], ""
  lyricTieSegment: R.compile [==[(^|<\/sp>)([\s\S]*?)($|<sp>)]==], "g"
  lyricTieKeep: R.compile [==[(<v>[\s\S]*?<\/v>|<alt>[\s\S]*?<\/alt>|\[[^\]]*\])|~]==], "g"
  lyricTie: R.compile [==[~]==], "g"
  syllableBreakSpace: R.compile [==[\s]==], ""
  dropCapStyle: R.compile [==[^[012]$]==], ""
  modeNumber: R.compile [==[^[1-8]]==], ""
  newline: R.compile [==[\n]==], "g"
  openParenStart: R.compile [==[^\(]==], ""
  closeParenEnd: R.compile [==[\)$]==], ""
  closingStyleTagTest: R.compile [==[<\/(?:i|b|tt|sc|ul|c)>]==], ""
  lowercaseLetter: R.compile [==[[a-z]]==], "i"
  notationLetter: R.compile [==[[a-np]]==], "i"
  spaceOrDollar: R.compile [==[\s$]==], ""
  trailingSpaceSigns: R.compile [==[\s+$]==], ""
  verseNumber: R.compile [==[^(\s*)((?:<[a-z]+>)*)<verseNum(?:\s*\/>|>([\s\S]*?)<\/verseNum>)((?:<\/[a-z]+>)*)\s*]==], "i"
  wordTag: R.compile [==[\w+]==], "g"
  leadingSpace: R.compile [==[^\s*]==], ""
  verseOrBrace: R.compile [==[(<v>[\s\S]*?<\/v>)|[{}]]==], "g"
  elisionEnd: R.compile [==[<\/e>$]==], ""
  italicEnd: R.compile [==[<\/i>$]==], ""
  directiveLyric: R.compile [==[^(?:[*†]+|i+j|\d+)\.?$]==], ""
  barSigns: R.compile [==[['_]*$]==], ""
  accidentalLetter: R.compile [==[[xXyY#]]==], ""
  parenthesizedAccidental: R.compile [==[^.(?:[XY]|##)]==], ""
  cavumDigit: R.compile [==[^[0-8]$]==], ""
  ledgerLineDigit: R.compile [==[^[01]$]==], ""
  zeroOrNine: R.compile [==[0|9]==], ""
  chiRhoLetter: R.compile [==[[A-NP]]==], ""
carriedStyles = { "i", "b", "tt", "sc", "ul", "c" }
romanModeNumbers = { "i", "ii", "iii", "iv", "v", "vi", "vii", "viii" }

-- Gabc.ts:755
lastMasked = { gabc: "", masked: "" }

maskGabc = (gabc) ->
  if gabc != lastMasked.gabc
    lastMasked = { gabc: gabc, masked: maskGabcNow gabc }
  lastMasked.masked

-- Gabc.ts:761
maskGabcNow = (gabc) ->
  R.replace commentRegex, gabc, (m) ->
    escaped, alt, notes, comment = m[1], m[2], m[3], m[4]
    if escaped
      escapeChar escaped
    elseif alt
      R.replace escapeRegex, alt, (em) -> escapeChar em[1]
    elseif notes
      R.replace notesMaskRegex, notes, (nm) ->
        if nm[1]
          escapeChar nm[1]
        elseif nm[2]
          string.rep commentMask, js.length16(nm[2])
        else
          nm.text
    elseif comment
      string.rep commentMask, js.length16(comment)
    else
      m.text

-- Gabc.ts:779
isEmptyWord = (word) -> isEmptyMaskedWord maskGabc word
isEmptyMaskedWord = (masked) -> not R.test nonEmptyMaskedRegex, masked

-- Gabc.ts:545
findHeaderEnd = (gabc) ->
  last = 0
  result = nil
  while true
    m = R.exec_at headerEndRegex, gabc, last
    break unless m
    if (m[1] == "%%" and js.truthy(m[2])) or R.test(headerStartRegex, gabc)
      result = m
      break
    last = m.endpos
    if m.endpos == m.index
      last += 1
  result

-- Gabc.ts:569
matchHeaderLine = (line) ->
  match = R.exec_at headerLineRegex, line, 0
  if match and match[1] == "lyric-line"
    R.exec_at headerEscapedLineRegex, line, 0
  else
    match

-- Gabc.ts:580
multiLineHeaderValue = (lines, startIndex, escaped) ->
  valueEnd = if escaped then headerEscapedValueEndRegex else headerValueEndRegex
  values = {}
  i = startIndex + 1
  while i < #lines
    break if R.test headerNotValueRegex, lines[i + 1]
    match = R.exec_at valueEnd, lines[i + 1], 0
    if match
      values[#values + 1] = match[1]
      return { values: values, ["end"]: i }
    values[#values + 1] = lines[i + 1]
    i += 1
  nil

-- Gabc.ts:593
readHeaderField = (lines, i) ->
  match = matchHeaderLine lines[i + 1]
  return nil unless match
  { match: match, multiLine: (if match[3] then nil else multiLineHeaderValue(lines, i, match[1] == "lyric-line")) }

-- Gabc.ts:600
camelCaseKey = (key) -> R.replace patterns.camelCasePart, key, (m) -> js.upper m[1]

-- Gabc.ts:603
headerLines = (key, value) ->
  if js.includes16 value, "\n"
    js.split16 "#{key}: #{value};;", "\n"
  else
    { "#{key}: #{value};" }

-- Gabc.ts:635
GabcHeader = oop.extend nil, {
  init: (self, text) ->
    text = "" if type(text) != "string"
    self.comments = {}
    self.cValues = {}
    self.original = ""
    match = findHeaderEnd text
    if match
      txtHeader = js.slice16 text, 0, match.index + js.length16(match.text)
      self.original = txtHeader
      txtHeader = js.replace_literal txtHeader, "\u{FEFF}", "", false
      lines = js.split16 txtHeader, "\n"
      i = 1
      while i <= #lines
        line = lines[i]
        field = readHeaderField lines, i - 1
        m = field and field.match
        if m
          key = camelCaseKey m[1]
          value = m[2]
          multiLine = field.multiLine
          if multiLine
            joined = { value }
            for v in *multiLine.values
              joined[#joined + 1] = v
            value = table.concat joined, "\n"
            i = multiLine["end"] + 1
          if self[m[1]]
            arrayName = m[1] .. "Array"
            unless self[arrayName]
              self[arrayName] = { self[m[1]] }
            self[arrayName][#self[arrayName] + 1] = value
          else
            self[m[1]] = value
          self[key] = self[m[1]] if key != m[1]
        else
          cm = R.exec_at headerCommentRegex, line, 0
          if cm
            unless R.test headerEndLineRegex, line
              m2 = matchHeaderLine js.slice16(line, 1)
              if m2
                key = camelCaseKey m2[1]
                self.cValues[m2[1]] = m2[2]
                self.cValues[key] = m2[2] if key != m2[1]
              else
                self.comments[i] = line
        i += 1
}

GabcHeader.getLength = (gabc) ->
  match = findHeaderEnd gabc
  if match then match.index + js.length16(match.text) else 0

-- Gabc.ts:856
headerAnnotations = setmetatable {}, __mode: "k"

-- Gabc.ts:862
punctuationAtStart = (text) -> R.test punctuationRegex, text

-- Gabc.ts:866
headerTextValue = (value) ->
  return "" unless value
  js.trim16 (R.replace patterns.spaceRun, value, " ")

-- Gabc.ts:869
elementCountForNotations = (items) ->
  sum = 0
  for item in *items
    sum += (if item.notes then #item.notes else 1)
  sum

-- Gabc.ts:876
hasAreas = (areas) -> js.truthy(areas.euouae) or js.truthy(areas.noLineBreak)

-- Gabc.ts:879
mergeAreas = (a, b) ->
  areas = {}
  for k, v in pairs a
    areas[k] = v
  for name in *{ "euouae", "noLineBreak" }
    if b[name]
      merged = {}
      if a[name]
        for k, v in pairs a[name]
          merged[k] = v
      for k, v in pairs b[name]
        merged[k] = v
      areas[name] = merged
  areas

-- Gabc.ts:886
noMarksForNext = { noteMarks: {}, areas: {} }

-- Gabc.ts:889
hasMarks = (marks) ->
  #marks.noteMarks > 0 or hasAreas(marks.areas) or
    js.truthy(marks.episemaBlocks and (marks.episemaBlocks.above or marks.episemaBlocks.below))

-- Gabc.ts:896
openStylesKey = (openStyles) ->
  openStyles = {} if openStyles == nil
  any = false
  for styles in *openStyles
    any = true if #styles > 0
  return "" unless any
  parts = {}
  for styles in *openStyles
    parts[#parts + 1] = table.concat styles, " "
  s = table.concat parts, "|"
  s = R.replace patterns.trailingBarSigns, s, ""
  s

-- Gabc.ts:912
openStylesAfter = (openStyles, text) ->
  return {} if #openStyles == 0 and not js.includes16(text, "<")
  open = {}
  for style in *openStyles
    open[style] = true
  for m in *R.exec_all(styleTagRegex, text)
    continue unless m[2]
    if m[1] then open[m[2]] = nil else open[m[2]] = true
  out = {}
  for style in *carriedStyles
    out[#out + 1] = style if open[style]
  out

-- Gabc.ts:927
openStylesAfterLines = (openStyles, lines) ->
  openStyles = {} if openStyles == nil
  out = {}
  n = math.max #lines, #openStyles
  for i = 1, n
    if i <= #lines
      out[i] = openStylesAfter (openStyles[i] or {}), lines[i]
    else
      out[i] = openStyles[i]
  out

-- Gabc.ts:932
openingTags = (openStyles) ->
  tags = {}
  for style in *openStyles
    tags[#tags + 1] = "<#{style}>"
  table.concat tags

-- Gabc.ts:449
replaceLyricTies = (ctxt, text) ->
  lyricTieSpecial = LyricTieSpecials[ctxt.lyricTie]
  lyricTie = (lyricTieSpecial and ctxt.specials[lyricTieSpecial]) or " "
  R.replace patterns.lyricTieSegment, text, (m) ->
    pre, main, post = m[1], m[2], m[3]
    inner = R.replace patterns.lyricTieKeep, main, (im) ->
      if im[1] then R.replace(patterns.lyricTie, im[1], " ") else lyricTie
    pre .. inner .. post

-- Gabc.ts:1591
readSource = (gabcSource) ->
  headerLength = GabcHeader.getLength gabcSource
  {
    headerLength: headerLength
    nabcLines: getNabcLines(gabcSource, headerLength)
    lyricLines: getLyricLines(gabcSource, headerLength)
    notations: js.slice16 gabcSource, headerLength
  }

-- Gabc.ts:1645
getNabcLines = (gabc, headerLength) ->
  headerLength = GabcHeader.getLength(gabc) if headerLength == nil
  return 0 if not headerLength
  value = GabcHeader.new(js.slice16(gabc, 0, headerLength))["nabc-lines"]
  n = JS_parseInt value
  if n and n > 0 then n else 0

JS_parseInt = (value) ->
  return 0 unless value
  js.parseint js.trim16(value)

-- Gabc.ts:1656
getLyricLines = (gabc, headerLength) ->
  headerLength = GabcHeader.getLength(gabc) if headerLength == nil
  lyricLines = {}
  return lyricLines if not headerLength
  lines = {}
  starts = {}
  start = 0
  for line in *js.split16(js.slice16(gabc, 0, headerLength), "\n")
    bom = if start == 0 and js.startswith16(line, "\u{FEFF}") then 1 else 0
    body = js.slice16 line, bom
    body = js.replace_literal body, "\r", "", false if js.endswith16 body, "\r"
    lines[#lines + 1] = body
    starts[#starts + 1] = start + bom
    start += js.length16(line) + 1
  i = 1
  while i <= #lines
    field = readHeaderField lines, i - 1
    unless field
      i += 1
      continue
    match, multiLine = field.match, field.multiLine
    if match[1] == "lyric-line"
      text = match[2]
      first = starts[i] + js.length16(lines[i]) - js.length16(text) - js.length16(match[3] or "")
      indices = {}
      for k = 0, js.length16(text) - 1
        indices[#indices + 1] = first + k
      if multiLine
        for j = 1, #multiLine.values
          value = multiLine.values[j]
          lineStart = starts[i + j]
          text = text .. "\n" .. value
          indices[#indices + 1] = lineStart - 1
          for k = 0, js.length16(value) - 1
            indices[#indices + 1] = lineStart + k
      if js.trim16(text) != ""
        maskedText = R.replace escapeRegex, text, (m) -> escapeChar m[1]
        lyricLines[#lyricLines + 1] = { text: maskedText, indices: indices }
    i = multiLine["end"] + 1 if multiLine
    i += 1
  lyricLines

-- Gabc.ts:1703
splitLyricLine = (ctxt, line) ->
  syllables = {}
  syllable = nil
  for m in *R.exec_all(lyricLineRegex, line.text)
    allText, breaks, char = m.text, m[4], m[5]
    if breaks != nil
      if syllable
        syllable.breakAfter = if R.test(patterns.syllableBreakSpace, breaks) then " " elseif js.includes16(breaks, "-") then "-" else "+"
        syllables[#syllables + 1] = syllable
        syllable = nil
      continue
    unless syllable
      syllable = { text: "", raw: "", index: line.indices[m.index + 1], breakAfter: "" }
    syllable.raw = syllable.raw .. allText
    syllable.text = syllable.text .. (if char == "_" then " " else allText)
  syllables[#syllables + 1] = syllable if syllable
  for s in *syllables
    s.text = replaceLyricTies ctxt, s.text
  result = {}
  for s in *syllables
    text = if s.raw == "_" then "" else s.text .. (if s.breakAfter == "-" then "-" else "")
    result[#result + 1] = { text: text, index: s.index, lyricType: LyricType.SingleSyllable }
  word = {}
  for i = 1, #result
    lyric = result[i]
    word[#word + 1] = lyric if lyric.text != ""
    continue if i < #result and (syllables[i].breakAfter == "+" or syllables[i].breakAfter == "-")
    for k = 1, #word
      word[k].lyricType = if #word == 1
        LyricType.SingleSyllable
      elseif k == 1
        LyricType.BeginningSyllable
      elseif k == #word
        LyricType.EndingSyllable
      else
        LyricType.MiddleSyllable
    word = {}
  result

-- Gabc.ts:1767
applyLyricLines = (ctxt, mappings, lyricLines) ->
  return if #lyricLines == 0
  slots = {}
  for mapping in *mappings
    for slot in *(mapping.lyricSlots or {})
      slots[#slots + 1] = slot
  lines = {}
  for line in *lyricLines
    lines[#lines + 1] = splitLyricLine ctxt, line
  openStyles = {}
  for i = 1, #lines
    openStyles[i] = {}
  for s = 1, #slots
    notation, notations = slots[s].notation, slots[s].notations
    oldLyrics = {}
    lyrics = {}
    for lyric in *notation.lyrics
      if lyric.fromLyricLine then oldLyrics[#oldLyrics + 1] = lyric else lyrics[#lyrics + 1] = lyric
    last = -1
    for k = 1, #lines
      last = k if lines[k][s] and lines[k][s].text != ""
    lyricFor = (key, lyricIndex, text, lyricType, index, opening) ->
      opening = "" if opening == nil
      found = nil
      for lyric in *oldLyrics
        if lyric.lyricLineKey == key and lyric.lyricIndex == lyricIndex
          found = lyric
          break
      if found
        moved = index - found.lyricLineIndex
        found.sourceIndex -= moved
        found.verseNumber.sourceIndex -= moved if found.verseNumber
      else
        found = createLyric ctxt, text, lyricType, notation, notations, index, opening
        found.sourceIndex = -found.sourceIndex
        found.verseNumber.sourceIndex = -found.verseNumber.sourceIndex if found.verseNumber
        found.fromLyricLine = true
        found.lyricLineKey = key
        found.lyricIndex = lyricIndex
      found.lyricLineIndex = index
      found
    if last >= 0
      firstLyric = {}
      for i = 1, math.min(1, #lyrics)
        firstLyric[#firstLyric + 1] = lyrics[i]
      lyrics = firstLyric
      index = lines[last][s].index
      lyrics[#lyrics + 1] = lyricFor("\\0", 0, "", LyricType.SingleSyllable, index) if #lyrics == 0
      for k = 1, last
        syllable = lines[k][s] or { text: "", index: index, lyricType: LyricType.SingleSyllable }
        opening = openingTags openStyles[k]
        openStyles[k] = openStylesAfter openStyles[k], syllable.text
        key = table.concat { syllable.text, js.jsstring(syllable.lyricType), opening }, "\\0"
        lyrics[#lyrics + 1] = lyricFor key, k, syllable.text, syllable.lyricType, syllable.index, opening
    changed = #lyrics != #notation.lyrics
    unless changed
      for i = 1, #lyrics
        changed = true if lyrics[i] != notation.lyrics[i]
    if changed
      notation.lyrics = lyrics
      notation.needsLayout = true

-- Gabc.ts:1840
splitNabc = (data, nabcLines) ->
  gabc = {}
  cuts = {}
  parts = {}
  part = nil
  lastGabc = ""
  index = 0
  snippets = js.split16 data, "|"
  for i = 1, #snippets
    snippet = snippets[i]
    state = (i - 1) % (nabcLines + 1)
    if state == 0
      if i > 1 and js.trim16(lastGabc) != "" and js.trim16(snippet) != ""
        cuts[#cuts + 1] = #table.concat(gabc)
        gabc[#gabc + 1] = "/"
      elseif i > 1
        gabc[#gabc + 1] = commentMask
      if js.trim16(snippet) != "" or not part
        part = { index: index, ["end"]: index + js.length16(snippet), nabc: {} }
        parts[#parts + 1] = part
      lastGabc = snippet if js.trim16(snippet) != ""
      gabc[#gabc + 1] = snippet
    else
      gabc[#gabc + 1] = string.rep(commentMask, js.length16(snippet) + 1)
      part.nabc[state] = joinNabc part.nabc[state], snippet
    index += js.length16(snippet) + 1
  for p in *parts
    for v = 1, #p.nabc
      p.nabc[v] = p.nabc[v] or ""
  filtered = {}
  for p in *parts
    filtered[#filtered + 1] = p if #p.nabc > 0
  { gabc: table.concat(gabc), cuts: cuts, parts: filtered }

-- Gabc.ts:1099
joinNabc = (first, second) ->
  if first and second then first .. "/" .. second else (first or "") .. second

-- Gabc.ts:1894
applyHeader = (score, ctxt, header, options) ->
  options = {} if options == nil
  rawAnnotations = header.annotationArray or { header.annotation }
  annotations = {}
  for value in *rawAnnotations
    text = headerTextValue value
    annotations[#annotations + 1] = text if text != ""
  annotations = { annotations[1], annotations[2] } if #annotations > 1
  if not score.annotation or headerAnnotations[score.annotation]
    annotation = nil
    if #annotations > 0
      if options.annotation != false
        annotation = if #annotations == 1 then Annotation.new(ctxt, annotations[1]) else Annotations.new(ctxt, unpack(annotations))
    elseif options.mode != false
      mode = modeText ctxt, headerTextValue(header.mode), headerTextValue(header["mode-modifier"]), headerTextValue(header["mode-differentia"])
      annotation = Annotation.new(ctxt, mode) if mode != ""
    headerAnnotations[annotation] = true if annotation
    score.annotation = annotation
  staffLineCount = js.parseint headerTextValue(header["staff-lines"])
  if options.staffLines != false and staffLineCount and staffLineCount >= 2 and staffLineCount <= 5 and
      staffLineCount != score.staffLineCount
    score.staffLineCount = staffLineCount
    for notation in *score.notations
      notation.needsLayout = true
  language = nil
  if options.language != false
    language = languagesByName[js.lower headerTextValue(header.language)]
  if options.legacy
    language = languagesByCenteringScheme[js.lower headerTextValue(header["centering-scheme"])] or language
  if language
    score.language = language
    for notation in *score.notations
      score\updateLanguage notation
  if options.legacy
    initialStyle = headerTextValue header["initial-style"]
    if R.test(patterns.dropCapStyle, initialStyle)
      score.useDropCap = initialStyle != "0"
      score\recreateDropCap ctxt
  score.needsLayout = true

languagesByName = {}
languagesByName.latin = languages.latin
languagesByName.la = languages.latin
languagesByName.lat = languages.latin
languagesByName.english = languages.english
languagesByName.en = languages.english
languagesByName.eng = languages.english
languagesByName.spanish = languages.spanish
languagesByName["español"] = languages.spanish
languagesByName.es = languages.spanish
languagesByName.spa = languages.spanish
for name in *{ "church slavonic", "church slavic", "old church slavonic", "old slavonic", "old bulgarian", "slavic", "cu", "chu", "polish", "pl", "pol", "czech", "cs", "ces", "cze", "slovak", "sk", "slk", "slo" }
  languagesByName[name] = languages.churchSlavonic
languagesByName.hungarian = languages.hungarian
languagesByName.hu = languages.hungarian
languagesByName.hun = languages.hungarian
languagesByCenteringScheme = { latine: languages.latin, english: languages.english }

-- Gabc.ts:1970
modeText = (ctxt, mode, modifier, differentia) ->
  modifier = "" if modifier == nil
  differentia = "" if differentia == nil
  return "" if mode == ""
  number = if R.test(patterns.modeNumber, mode) then js.parseint(js.charat16(mode, 0)) else 0
  if number and number > 0
    roman = romanModeNumbers[number]
    prefix = if ctxt.modeNumberSystem == "arabic"
      js.charat16 mode, 0
    elseif ctxt.modeNumberSystem == "roman-minuscule"
      roman
    else
      js.upper roman
    mode = prefix .. js.slice16(mode, 1)
  for part in *{ modifier, differentia }
    if part != ""
      mode = mode .. (if punctuationAtStart(part) then "" else " ") .. part
  mode

-- Gabc.ts:963
splitWordsAfresh = (source) ->
  words = {}
  maskedWords = {}
  starts = {}
  start = 0
  for maskedWord in *js.split16(maskWordEnds(maskGabc(source)), "\n")
    words[#words + 1] = js.slice16 source, start, start + js.length16(maskedWord)
    maskedWords[#maskedWords + 1] = maskedWord
    starts[#starts + 1] = start
    start += js.length16(maskedWord) + 1
  { source: source, words: words, maskedWords: maskedWords, starts: starts }

-- Gabc.ts:982
maskWordEnds = (masked) ->
  R.replace wordEndRegex, masked, (m) ->
    text, closingTags = m[1], m[2]
    if text
      R.replace patterns.newline, text, " "
    else
      ")" .. closingTags .. "\n"

-- Gabc.ts:4499
splitMaskedWords = (gabcNotations, last) ->
  return last if last and last.source == gabcNotations
  splitWordsAfresh gabcNotations

-- Gabc.ts:4488
splitWords = (gabcNotations) -> splitMaskedWords(gabcNotations).words

-- Gabc.ts:2412
nonEmptyWords = (allWords, maskedWords) ->
  words = {}
  starts = {}
  start = 0
  for i = 1, #allWords
    keep = false
    if maskedWords
      keep = not isEmptyMaskedWord maskedWords[i]
    else
      keep = not isEmptyWord allWords[i]
    if keep
      words[#words + 1] = allWords[i]
      starts[#starts + 1] = start
    start += js.length16(allWords[i]) + 1
  { words: words, starts: starts }

-- Gabc.ts:4521
parseWord = (gabcWord) ->
  syllables = {}
  maskedWord = maskGabc gabcWord
  for match in *R.exec_all(syllablesRegex, maskedWord)
    lyricsText = js.trim16 js.slice16(gabcWord, match.index, match.index + js.length16(match[1]))
    lyrics = js.split16 lyricsText, "|"
    notations = if match[2] == nil then nil else js.slice16(gabcWord, match.index + js.length16(match[1]) + 1, match.index + js.length16(match[1]) + 1 + js.length16(match[2]))
    syllables[#syllables + 1] = { notations: notations, lyrics: lyrics }
  syllables

-- Gabc.ts:2434
setAutomaticLeanings = (notes) ->
  run = {}
  leaning = nil
  rising = 0
  count = 0
  unison = true
  previous = nil
  endRun = ->
    runLeaning = leaning
    unless runLeaning
      if unison and (count > 1 or (count == 1 and rising == 0))
        runLeaning = "unison"
      elseif rising > 0
        runLeaning = "ascending"
      else
        runLeaning = "descending"
    for note in *run
      note.automaticLeaning = runLeaning
    run = {}
    unison = true
  for note in *notes
    isInclinatum = note.shape == NoteShape.Inclinatum
    isLiquescent = isInclinatum and band(note.liquescent, bor(LiquescentType.Small, bor(LiquescentType.Ascending, LiquescentType.Descending))) != 0
    step = if previous then js.jssign(note.staffPosition - previous.staffPosition) else 0
    note.automaticLeaning = nil
    if isInclinatum and not note.leaning and not isLiquescent
      if leaning
        note.automaticLeaning = leaning
      else
        rising += step
        unison = false if step != 0 and count > 0
        run[#run + 1] = note
      count += 1
    else
      if isLiquescent
        unison = false
        leaning = "descending"
      elseif isInclinatum
        leaning = note.leaning
      if #run > 0
        rising += step unless isInclinatum
        endRun!
      if isInclinatum
        count += 1
      else
        rising = 0
        count = 0
        unison = true
        leaning = nil
    previous = note
  endRun! if #run > 0

-- Gabc.ts:1088
markBracketStart = (note) -> note.bracketStart = true
-- Gabc.ts:1091
markNoLineBreakStart = (element) ->
  merged = {}
  if element.noLineBreak
    for k, v in pairs element.noLineBreak
      merged[k] = v
  merged.start = true
  element.noLineBreak = merged
-- Gabc.ts:1095
markAutoFusionStart = (note) ->
  merged = {}
  if note.autoFusion
    for k, v in pairs note.autoFusion
      merged[k] = v
  merged.start = true
  note.autoFusion = merged

-- Gabc.ts:1103
setAreaBoundaries = (items, areas) ->
  for name in *{ "euouae", "noLineBreak" }
    area = areas[name]
    continue unless area
    if area.start
      merged = {}
      if items[1][name]
        for k, v in pairs items[1][name]
          merged[k] = v
      merged.start = true
      items[1][name] = merged
    if area.end
      last = items[#items]
      merged = {}
      if last[name]
        for k, v in pairs last[name]
          merged[k] = v
      merged["end"] = true
      last[name] = merged

-- Gabc.ts:1118
readSyllableControls = (text, areas) ->
  -- Étiquette de zone ouverte dans ce texte : une fin qui la referme sans
  -- rien entre les deux (balise vide) annule le début au lieu de le marquer.
  pending = {}
  lastEnd = 0
  printedText = R.replace areaTagRegex, text, (m) ->
    between = js.slice16 text, lastEnd, m.index
    lastEnd = m.index + js.length16 m.text
    area = if m[2] == "eu" then "euouae" else "noLineBreak"
    if pending[area]
      pending[area].empty = pending[area].empty and js.trim16(between) == ""
    if m[1]
      -- Fin de zone. Gregorio attache <eu> à la syllabe courante
      -- (gabc-score-determination.y:1019-1025) : un début et une fin dans la
      -- même syllabe laissent EUOUAE_END, sans zone à marquer.
      if pending[area] and pending[area].empty
        areas[area] = nil
      else
        merged = {}
        if areas[area]
          for k, v in pairs areas[area]
            merged[k] = v
        merged["end"] = true
        areas[area] = merged
      pending[area] = nil
    else
      merged = {}
      if areas[area]
        for k, v in pairs areas[area]
          merged[k] = v
      merged.start = true
      areas[area] = merged
      pending[area] = { empty: true }
    ""
  printedText = R.replace clearRegex, printedText, ""
  printedText = R.replace protrusionRegex, printedText, ""
  if printedText != text and js.trim16(printedText) == "" then "" else printedText

-- Gabc.ts:1131
lyricTextIndex = (ctxt, lyric, text, index) ->
  index = js.length16 R.replace(patterns.spaceRun, (ctxt.textStyles.lyric.prefix or "") .. js.slice16(text, 0, index), " ")
  textIndex = 0
  for span in *lyric.spans
    if index < span.index + js.length16(span.text)
      return textIndex + math.max(0, index - span.index)
    textIndex += js.length16 span.text
  textIndex

-- Gabc.ts:1056
linkTranslation = (notation, lastTranslationNeumes) ->
  last = lastTranslationNeumes[1]
  for i = 1, #notation.translationText
    text = notation.translationText[i]
    lastText = if last and text.textAnchor == "end" then last.translationText[i] else nil
    lastText.endNeume = notation if lastText
  lastTranslationNeumes[1] = notation

-- Gabc.ts:1078
endTrailingAreas = (mappings, areas) ->
  notations = if #mappings > 0 then mappings[#mappings].notations else {}
  return if #notations == 0
  setAreaBoundaries notations, {
    euouae: (if areas.euouae and areas.euouae["end"] then { ["end"]: true } else nil)
    noLineBreak: (if areas.noLineBreak and areas.noLineBreak["end"] then { ["end"]: true } else nil)
  }

-- Gabc.ts:1591
createMappingsFromSource = (ctxt, gabcSource) ->
  src = readSource gabcSource
  ctxt.nabcLines = src.nabcLines
  ctxt.lyricLines = #src.lyricLines
  split = splitMaskedWords src.notations
  startParsing ctxt
  mappings = createMappingsFromWords ctxt, split.words, split.maskedWords
  finishMappings ctxt, mappings, src.lyricLines
  mappings

-- Gabc.ts:1618
startParsing = (ctxt) ->
  ctxt.activeClef = Clef.default!
  ctxt.activeClef\resetAccidentals!
  needToEndBrace = nil
  marksForNext = noMarksForNext

-- Rubrique entre parenthèses (« (Non repetitur.) ») attachée à une notation
-- suivie d'un mélisme sans paroles : le GR l'imprime à la fin du mélisme, pas
-- avant. Une rubrique non parenthésée (« ij. ») reste où le GR la met, avant
-- le mélisme : seule la forme parenthésée est déplacée.
relocateParenRubrics = (mappings) ->
  all = {}
  for mapping in *mappings
    for notation in *mapping.notations
      all[#all + 1] = notation
  for i = 1, #all
    notation = all[i]
    continue unless notation.lyrics and #notation.lyrics > 0
    kept = {}
    for lyric in *notation.lyrics
      target = nil
      t = rubrics.plainRubric lyric.text
      if R.test(patterns.openParenStart, t) and R.test(patterns.closeParenEnd, t)
        for k = i + 1, #all
          next = all[k]
          break if next.lyrics and #next.lyrics > 0
          break if js.isa next, ChantLineBreak
          target = next if next.isNeume
      if target
        target.lyrics = target.lyrics or {}
        lyric.notation = target
        lyric.lyricIndex = #target.lyrics
        target.lyrics[#target.lyrics + 1] = lyric
      else
        kept[#kept + 1] = lyric
    notation.lyrics = kept

-- Ponctuation d'une rubrique portée par la parole suivante : après
-- <i>In</i>() <i>fine</i>(), le « : » de « : et » appartient encore à la
-- rubrique. On colore la ponctuation de tête de la parole qui suit une
-- rubrique, sans toucher au texte chanté de la même parole.
leadingPunctuationRegex = R.compile [==[^[\s.:;,]*[.:;,][\s]*]==], ""
hasFill = (span) ->
  for entry in *span\mergedProperties!
    return true if entry[1] == "fill"
  false
lastSpanIsRubric = (lyric) ->
  for i = #lyric.spans, 1, -1
    span = lyric.spans[i]
    continue if js.length16(span.text) == 0
    for entry in *span\mergedProperties!
      return entry[2] == "rubric" if entry[1] == "class"
    return false
  false
colorRubricContinuations = (ctxt, mappings) ->
  previousRubric = false
  for mapping in *mappings
    for notation in *mapping.notations
      for lyric in *(notation.lyrics or {})
        if previousRubric and lyric.spans and #lyric.spans > 0
          span = lyric.spans[1]
          prefix = R.exec_at leadingPunctuationRegex, span.text, 0
          if prefix and not hasFill span
            length = js.length16 prefix.text
            properties = {}
            for dict in *span.propertyArray
              properties[#properties + 1] = dict
            properties[#properties + 1] = {
              { "fill", ctxt.rubricColor }
              { "class", "rubric" }
            }
            if length >= js.length16 span.text
              span.propertyArray = properties
              span.propertiesVersion = nil
            else
              prefixSpan = span\clone!
              prefixSpan.text = js.slice16 span.text, 0, length
              prefixSpan.propertyArray = properties
              prefixSpan.propertiesVersion = nil
              suffixSpan = span\clone!
              suffixSpan.text = js.slice16 span.text, length
              suffixSpan.index = span.index + length
              lyric.spans[1] = prefixSpan
              table.insert lyric.spans, 2, suffixSpan
        previousRubric = lastSpanIsRubric lyric

-- Gabc.ts:1631
finishMappings = (ctxt, mappings, lyricLines) ->
  endTrailingAreas mappings, marksForNext.areas
  relocateParenRubrics mappings
  colorRubricContinuations ctxt, mappings
  applyLyricLines ctxt, mappings, lyricLines
  if #mappings > 0 and #mappings[#mappings].notations > 0
    mappings[#mappings].notations[#mappings[#mappings].notations].trailingSpace = 0

-- Gabc.ts:2385
createMappingsFromWords = (ctxt, words, maskedWords) ->
  mappings = {}
  lastTranslationNeumes = {}
  ne = nonEmptyWords words, maskedWords
  for i = 1, #ne.words
    mapping = createMappingFromWord ctxt, ne.words[i], ne.starts[i], lastTranslationNeumes
    mappings[#mappings + 1] = mapping if mapping
  mappings

-- Gabc.ts:2496
createMappingFromWord = (ctxt, word, sourceIndex, lastTranslationNeumes, insertionIndex) ->
  matches = R.exec_all syllablesRegex, (maskGabc word)
  notations = {}
  currSyllable = 0
  maskedWord = maskGabc word
  resetAccidentals = false
  followsMarks = hasMarks marksForNext
  openStylesBefore = marksForNext.openStyles
  parsedUnderChiRho = js.isa ctxt.activeClef, ChiRhoClef
  lyricSlots = {}
  trailingAreas = {}
  closingStyleTags = ""
  mappingOf = ->
    merged = mergeAreas marksForNext.areas, trailingAreas
    -- Balise vide (`<eu> </eu>`, `<eu></eu>`) : un début et une fin arrivés
    -- sans notation entre eux s'annulent. Gregorio attache <eu> à la syllabe
    -- courante (gabc-score-determination.y:1019-1025, EUOUAE_BEGINNING puis
    -- EUOUAE_END) : une balise vide ne marque aucune syllabe et n'a aucun
    -- effet sur la coupure.
    for name in *{ "euouae", "noLineBreak" }
      area = merged[name]
      merged[name] = nil if area and area.start and area.end
    nMarks = {}
    for k, v in pairs marksForNext
      nMarks[k] = v
    nMarks.areas = merged
    marksForNext = nMarks
    if closingStyleTags != ""
      marksForNext.openStyles = openStylesAfterLines marksForNext.openStyles, (js.split16 closingStyleTags, "|")
    mapping = ChantMapping.new word, notations, sourceIndex
    if hasMarks(marksForNext) or openStylesKey(marksForNext.openStyles) != ""
      mapping.marksForNext = marksForNext
    mapping.followsMarks = true if followsMarks
    mapping.parsedUnderChiRho = true if parsedUnderChiRho
    mapping.openStylesBefore = openStylesBefore if openStylesKey(openStylesBefore) != ""
    mapping.lyricSlots = lyricSlots if #lyricSlots > 0
    mapping
  if #matches > 0
    lastMatch = matches[#matches]
    trailingText = R.replace commentMaskRegex, lastMatch[1], ""
    if lastMatch[2] == nil and readSyllableControls(R.replace(closingStyleTagsRegex, trailingText, ""), trailingAreas) == ""
      table.remove matches
      closingStyleTags = trailingText if R.exec_at(patterns.closingStyleTagTest, trailingText, 0) != nil
    else
      trailingAreas = {}
  for j = 1, #matches
    match = matches[j]
    lyricText = replaceLyricTies ctxt, R.replace(commentMaskRegex, match[1], "")
    alText = {}
    translationText = {}
    notationData = match[2]
    areas = {}
    printedText = readSyllableControls lyricText, areas
    lyricText = "" if printedText == ""
    -- Gabc.ts:2576 calls /[a-np]/i.test(notationData): JavaScript coerces an
    -- undefined argument to "undefined", which matches [a-np] via 'n'. The
    -- capture match[2] is absent for a word with no notations (Gabc.ts:2535-2543).
    if currSyllable == 0 and R.test(patterns.lowercaseLetter, printedText) and
        R.test(patterns.notationLetter, notationData or "undefined")
      ctxt.activeClef\resetAccidentals!
      resetAccidentals = true
    notationsSourceIndex = sourceIndex + match.index + js.length16(match[1]) + 1
    nabc = if ctxt.nabcLines > 0 and notationData and js.includes16(notationData, "|")
      splitNabc notationData, ctxt.nabcLines
    else
      nil
    items = parseNotations ctxt, (if nabc then (if isEmptyWord(nabc.gabc) then "" else nabc.gabc) else notationData), notationsSourceIndex, insertionIndex
    itemNotes = {}
    for item in *items
      for note in *(item.notes or {})
        itemNotes[#itemNotes + 1] = note
    if nabc
      sourceIndexOf = (item) -> if item.notes then item.notes[1].sourceIndex else item.sourceIndex
      drawsNabc = (item) -> js.truthy(item) and not item.isClef and not js.isa(item, ChantLineBreak)
      for part in *nabc.parts
        partIndex = notationsSourceIndex + part.index
        notation = nil
        for item in *items
          if sourceIndexOf(item) >= partIndex
            notation = item
            break
        notation = notation or items[#items]
        continue unless notation
        unless drawsNabc notation
          idx = js.arr_indexof(items, notation) + 1
          nextItem = items[idx + 1]
          if not drawsNabc(nextItem) or sourceIndexOf(nextItem) >= notationsSourceIndex + part["end"]
            nextItem = TextOnly.new partIndex, 0
            table.insert items, idx + 1, nextItem
          notation = nextItem
        notation.nabc = notation.nabc or {}
        for v = 1, #part.nabc
          notation.nabc[v] = joinNabc notation.nabc[v], part.nabc[v]
      for cut in *nabc.cuts
        noteBefore = nil
        for note in *itemNotes
          noteBefore = note if note.sourceIndex - notationsSourceIndex < cut
        if noteBefore and js.endswith16(noteBefore.sourceGabc, "/") and
            js.charat16(notationData, noteBefore.sourceIndex - notationsSourceIndex + js.length16(noteBefore.sourceGabc) - 1) != "/"
          noteBefore.sourceGabc = js.slice16 noteBefore.sourceGabc, 0, js.length16(noteBefore.sourceGabc) - 1
    continue if #items == 0
    notationWithLyrics = nil
    for i = 1, #items
      cne = items[i]
      continue if cne.isAccidental and i < #items
      notationWithLyrics = cne
      break
    if notationWithLyrics and notationWithLyrics.isNeume
      lyricSlots[#lyricSlots + 1] = { notation: notationWithLyrics, notations: items }
      if ctxt.lyricLines > 0 and js.includes16(lyricText, "|")
        lyricText = js.split16(lyricText, "|")[1]
        areas = {}
        readSyllableControls lyricText, areas
    setAutomaticLeanings itemNotes
    for note in *itemNotes
      endAutomaticBrace note
    setAreaBoundaries items, marksForNext.areas
    nMarks = {}
    for k, v in pairs marksForNext
      nMarks[k] = v
    nMarks.areas = {}
    marksForNext = nMarks
    setAreaBoundaries items, areas
    if resetAccidentals
      items[1].resetsAccidentalsBefore = true
      resetAccidentals = false
    insertionIndex -= elementCountForNotations(items) if insertionIndex and insertionIndex >= 0
    items[1].firstOfSyllable = printedText != ""
    items[1].firstOfParentheses = true
    for item in *items
      notations[#notations + 1] = item
    indexOffset = 0
    while true
      m = R.exec_at altTranslationRegex, lyricText, 0
      break unless m
      index = m.index
      lyricText = js.slice16(lyricText, 0, index) .. js.slice16(lyricText, index + js.length16(m.text))
      index += sourceIndex + indexOffset + 1
      if m[1] != nil
        elem = AboveLinesText.new ctxt, m[1], notationWithLyrics, index + 4
        elem.alIndex = #alText
        alText[#alText + 1] = elem
      elseif m[2] != nil
        elem = AboveLinesText.new ctxt, m[3], notationWithLyrics, index + js.length16(m[2])
        elem.alIndex = #alText
        alText[#alText + 1] = elem
      else
        elem = TranslationText.new ctxt, m[3], notationWithLyrics, index
        elem.translationIndex = #translationText
        translationText[#translationText + 1] = elem
      indexOffset += js.length16 m.text
    lyricText = "" if readSyllableControls(lyricText, {}) == ""
    continue if lyricText == "" and #alText == 0 and #translationText == 0
    return mappingOf! if notationWithLyrics == nil
    notationWithLyrics.alText = alText if #alText > 0
    if #translationText > 0
      notationWithLyrics.translationText = translationText
      linkTranslation notationWithLyrics, lastTranslationNeumes
    continue if lyricText == ""
    proposedLyricType = nil
    cne = notationWithLyrics
    unless cne.isNeume or js.isa(cne, TextOnly)
      proposedLyricType = LyricType.Directive
    elseif currSyllable == 0 and j == #matches
      proposedLyricType = LyricType.SingleSyllable
    elseif currSyllable == 0 and j < #matches
      proposedLyricType = LyricType.BeginningSyllable
    elseif j == #matches
      proposedLyricType = LyricType.EndingSyllable
    else
      proposedLyricType = LyricType.MiddleSyllable
    currSyllable += 1
    lyrics = createSyllableLyrics ctxt, lyricText, proposedLyricType, notationWithLyrics, items, sourceIndex + match.index
    continue if lyrics == nil or #lyrics == 0
    notationWithLyrics.lyrics = lyrics
  mappingOf!

-- Gabc.ts:2754
createSyllableLyrics = (ctxt, text, proposedLyricType, notation, notations, sourceIndex) ->
  lyrics = {}
  lyricTexts = js.split16 text, "|"
  openStyles = marksForNext.openStyles or {}
  nMarks = {}
  for k, v in pairs marksForNext
    nMarks[k] = v
  nMarks.openStyles = openStylesAfterLines openStyles, lyricTexts
  marksForNext = nMarks
  for i = 1, #lyricTexts
    lyricText = lyricTexts[i]
    if i > 1
      if R.test(patterns.spaceOrDollar, lyricText)
        lyricText = R.replace patterns.trailingSpaceSigns, lyricText, ""
        proposedLyricType = LyricType.EndingSyllable
      else
        proposedLyricType = LyricType.MiddleSyllable
    lyric = createLyric ctxt, lyricText, proposedLyricType, notation, notations, sourceIndex, openingTags(openStyles[i] or {})
    lyric.lyricIndex = #lyrics
    lyrics[#lyrics + 1] = lyric
    sourceIndex += js.length16(lyricTexts[i]) + 1
  notation.lyrics = lyrics
  lyrics

-- Gabc.ts:2804
createLyric = (ctxt, lyricText, proposedLyricType, notation, notations, sourceIndex, openStyles) ->
  leading = R.exec_at leadingControlsRegex, lyricText, 0
  lyricSourceIndex = sourceIndex + js.length16(leading.text)
  clear = false
  protrusion = nil
  lyricText = R.replace areaTagRegex, lyricText, ""
  lyricText = R.replace clearRegex, lyricText, (m) ->
    clear = true
    ""
  lyricText = R.replace protrusionRegex, lyricText, (m) ->
    unless protrusion
      factor = if m[1] then js.parsefloat m[1] else nil
      protrusion = { factor: factor, textIndex: m.index }
    ""
  verseNumber = nil
  endsVerseNumbers = false
  verseNumberMatch = R.exec_at patterns.verseNumber, lyricText, 0
  if verseNumberMatch
    tags = {}
    for tm in *R.exec_all(patterns.wordTag, verseNumberMatch[2])
      tags[#tags + 1] = tm.text
    rev = {}
    for i = #tags, 1, -1
      rev[#rev + 1] = "</" .. tags[i] .. ">"
    if verseNumberMatch[4] != table.concat(rev)
      verseNumberMatch = nil
  if verseNumberMatch
    space, open, number, close = verseNumberMatch[1], verseNumberMatch[2], verseNumberMatch[3], verseNumberMatch[4]
    length = js.length16 verseNumberMatch.text
    tieSpecial = LyricTieSpecials[ctxt.lyricTie]
    tie = tieSpecial and ctxt.specials[tieSpecial]
    if tie and js.startswith16(lyricText, tie, length)
      tail = js.slice16 lyricText, length + js.length16(tie)
      ws = R.exec_at patterns.leadingSpace, tail, 0
      length += js.length16(tie) + js.length16(ws.text)
    verseNumberText = js.trim16 (number or "")
    if verseNumberText != ""
      vsIndex = lyricSourceIndex + (if open != "" then js.length16(space) else js.indexof16(verseNumberMatch.text, ">", 0) + 1)
      verseNumber = VerseNumber.new ctxt, open .. verseNumberText .. close, vsIndex
    else
      endsVerseNumbers = true
    lyricText = js.slice16 lyricText, length
    lyricSourceIndex += length
    if protrusion
      protrusion.textIndex = math.max 0, protrusion.textIndex - length
  centerStartIndex = -1
  centerLength = 0
  braces = {}
  bracesRemoved = 0
  bracesBeforeProtrusion = 0
  lyricText = R.replace patterns.verseOrBrace, lyricText, (m) ->
    if m[1]
      return m[1]
    brace = m.text
    unless braces[brace]
      braces[brace] = { index: m.index, at: m.index - bracesRemoved }
    bracesRemoved += 1
    if protrusion and m.index < protrusion.textIndex
      bracesBeforeProtrusion += 1
    ""
  opening = braces["{"]
  closing = braces["}"]
  if opening and closing and closing.index > opening.index
    centerStartIndex = opening.at
    centerLength = closing.at - opening.at
  protrusion.textIndex -= bracesBeforeProtrusion if protrusion
  lyric = makeLyric ctxt, lyricText, proposedLyricType, notation, notations, lyricSourceIndex, openStyles
  if centerStartIndex >= 0
    textIndex = 0
    centerEndIndex = -1
    for span in *lyric.spans
      if centerStartIndex >= span.index and centerStartIndex <= span.index + js.length16(span.text)
        centerEndIndex = centerStartIndex + centerLength
        centerStartIndex += textIndex - span.index
      if centerEndIndex >= 0 and centerEndIndex >= span.index and centerEndIndex <= span.index + js.length16(span.text)
        centerEndIndex += textIndex - span.index
        centerLength = centerEndIndex - centerStartIndex
        centerEndIndex = -1
        break
      textIndex += js.length16 span.text
    if centerEndIndex >= 0
      centerEndIndex = textIndex
      centerLength = centerEndIndex - centerStartIndex
  if centerStartIndex >= 0
    lyric.centerStartIndex = centerStartIndex
    lyric.centerLength = centerLength
  lyric.clear = true if clear
  lyric.verseNumber = verseNumber if verseNumber
  lyric.endsVerseNumbers = true if endsVerseNumbers
  if protrusion
    protrusion.textIndex = lyricTextIndex ctxt, lyric, lyricText, protrusion.textIndex
    lyric.protrusion = protrusion
  lyric

-- Gabc.ts:2950
makeLyric = (ctxt, text, lyricType, notation, notations, sourceIndex, openStyles) ->
  openStyles = "" if openStyles == nil
  elides = false
  forceConnector = false
  preventConnector = false
  if js.length16(text) > 1 or text == "-"
    lastChar = js.charat16 text, js.length16(text) - 1
    if lastChar == "-"
      forceConnector = true
      if lyricType == LyricType.EndingSyllable
        lyricType = LyricType.MiddleSyllable
      elseif lyricType == LyricType.SingleSyllable
        lyricType = LyricType.BeginningSyllable
      text = js.slice16 text, 0, js.length16(text) - 1
    elseif lastChar == " "
      if lyricType == LyricType.MiddleSyllable
        lyricType = LyricType.EndingSyllable
      elseif lyricType == LyricType.BeginningSyllable
        lyricType = LyricType.SingleSyllable
      text = js.slice16 text, 0, js.length16(text) - 1
    elseif lastChar == "—" or lastChar == "–"
      preventConnector = true
    elseif R.test(patterns.elisionEnd, text) or (ctxt.italicMeansElision and R.test(patterns.italicEnd, text) and
        not rubrics.isRubricText(text, not (notation and notation.isNeume)))
      -- L'italique du transcripteur marque une élision, sauf quand il porte une
      -- rubrique (« <i>ij.</i> », « <i>vel</i> ») : elle ne se colle pas à la
      -- syllabe chantée qui suit (voir docs/agents/rubrics.md).
      elides = true
  lyricType = LyricType.Directive if R.test(patterns.directiveLyric, text)
  lyric = Lyric.new ctxt, text, lyricType, notation, notations, sourceIndex, openStyles, false
  lyric.elidesToNext = elides
  lyric\setForceConnector(true) if forceConnector
  lyric\setPreventConnector(true) if preventConnector
  lyric

-- Étapes nommées de parseNotations. Elles reçoivent les seules valeurs qu'elles
-- lisent ou modifient ; aucun état de l'analyseur n'est regroupé dans une table.

-- Consomme les marques « pour la prochaine note » : recopiées dans noteMarks,
-- puis retirées de marks.
takeNoteMarks = (marks, noteMarks) ->
  for mark in *marks.noteMarks
    noteMarks[#noteMarks + 1] = mark
  updated = {}
  for k, v in pairs marks
    updated[k] = v
  updated.noteMarks = {}
  updated, noteMarks

-- Dernière note posée : celle de la liste courante, sinon la dernière d'une
-- notation déjà fermée.
lastParsedNote = (notes, notations) ->
  return notes[#notes] if #notes > 0
  for i = #notations, 1, -1
    notationNotes = notations[i].notes
    if notationNotes and #notationNotes > 0
      return notationNotes[#notationNotes]
  nil

addToLastSourceGabc = (notes, gabc) ->
  notes[#notes].sourceGabc = notes[#notes].sourceGabc .. gabc if #notes > 0

-- Clé seconde écrite sur un atome (barre ou autre) : rendue à part.
splitSecondClef = (atom) ->
  secondClef = nil
  secondClefMatch = R.exec_at secondClefRegex, atom, 0
  if secondClefMatch
    secondClef = createClef secondClefMatch[2], js.parseint(secondClefMatch[4]), js.truthy(secondClefMatch[3])
    atom = secondClefMatch[1]
  secondClef, atom

-- Signes portés par une barre (_, ', ...) retirés de l'atome ; `carryover` dit
-- si la barre les reporte.
splitBarSigns = (atom, bar) ->
  barSigns = ""
  if bar
    bm = R.exec_at(patterns.barSigns, bar, 0)
    barSigns = bm.text
  carryover = js.includes16 barSigns, "_"
  atom = js.slice16 atom, 0, js.length16(atom) - js.length16(barSigns) if barSigns != ""
  atom, barSigns, carryover

-- Clôt l'analyse : marques restantes, noLineBreak des notes remonté dans leur
-- notation, et dernière notation rendue insécable après une espace finale.
finishParsedNotations = (notations, endsWithSpace, nextNoteMarks) ->
  nMarks = {}
  for k, v in pairs marksForNext
    nMarks[k] = v
  nMarks.noteMarks = nextNoteMarks
  marksForNext = nMarks
  for notation in *notations
    for note in *(notation.notes or {})
      if note.noLineBreak
        merged = {}
        if notation.noLineBreak
          for k, v in pairs notation.noLineBreak
            merged[k] = v
        for k, v in pairs note.noLineBreak
          merged[k] = v
        notation.noLineBreak = merged
  if endsWithSpace
    lastNotation = notations[#notations]
    lastNotation.keepWithNext = false
    lastNotation.allowLineBreakBeforeNext = false
  notations

-- Gabc.ts:3016
parseNotations = (ctxt, data, sourceIndex, insertionIndex) ->
  return { TextOnly.new(sourceIndex, 0) } if data == nil or data == ""
  baseSourceIndex = sourceIndex
  sourceLength = 0
  notations = {}
  notes = {}
  trailingSpace = DefaultTrailingSpace
  endsWithSpace = false
  nextNoteMarks = {}
  -- Les marques « pour la prochaine note » sont consommées : recopiées dans
  -- nextNoteMarks, puis retirées de marksForNext.
  marksForNext, nextNoteMarks = takeNoteMarks marksForNext, nextNoteMarks
  spaceBeforeNextNote = nil
  joinsNextElement = false
  autoFused = {}
  autoFusing = false
  currentMatch = nil
  secondClef = nil
  addNotation = nil
  addSpace = (atom, space, breakable) ->
    endsWithSpace = breakable and (endsWithSpace or #notes > 0)
    prevNotation = notations[#notations]
    if #notes == 0 and js.charat16(data, currentMatch.index - 1) == "!" and prevNotation and prevNotation.isNeume
      prevNotation.trailingSpace = space
    endsNeume = #notes > 0
    trailingSpace = space
    addToLastSourceGabc notes, atom
    addNotation nil
    if endsNeume and not breakable
      notations[#notations].allowLineBreakBeforeNext = false
    joinsNextElement = atom == "/0" or atom == "/!"
  addNotation = (notation) ->
    if #notes > 0
      fused = false
      for note in *notes
        fused = true if note.fused or autoFused[note]
      neumes = if fused
        createFusedNeumes ctxt, notes, trailingSpace, autoFused
      else
        createNeumesFromNotes ctxt, notes, trailingSpace
      joinsNextElement = joinElements neumes, joinsNextElement
      for neume in *neumes
        notations[#notations + 1] = neume
      notes = {}
    trailingSpace = DefaultTrailingSpace
    if notation != nil
      prevNotation = notations[#notations]
      notation.sourceIndex = sourceIndex
      notation.sourceGabc = currentMatch.text
      notation.continuesElement = js.truthy(notation.isAccidental) and joinsNextElement
      joinsNextElement = js.truthy notation.isAccidental
      if notation.isClef
        ctxt.activeClef = notation
        notation.secondClef = secondClef if secondClef
        if prevNotation and js.is_callable(prevNotation.trailingSpace) and type(prevNotation.trailingSpace) == "table" and prevNotation.trailingSpace.isDefault and prevNotation.isDivider
          prevNotation.trailingSpace = TrailingSpaceForAccidental
      elseif notation.isAccidental
        ctxt.activeClef.activeAccidental = notation
      elseif js.is_callable(notation.trailingSpace) and type(notation.trailingSpace) == "table" and notation.trailingSpace.isDefault and js.isa(notation, Signs.Custos)
        notation.trailingSpace = TrailingSpaceForAccidental
      elseif notation.resetsAccidentals
        ctxt.activeClef\resetAccidentals!
      include = false
      for mark in *nextNoteMarks
        include = true if mark == markNoLineBreakStart
      if include
        markNoLineBreakStart notation
        filtered = {}
        for mark in *nextNoteMarks
          filtered[#filtered + 1] = mark if mark != markNoLineBreakStart
        nextNoteMarks = filtered
      notations[#notations + 1] = notation
  last = 0
  while true
    m = R.exec_at notationsRegex, data, last
    break unless m
    currentMatch = m
    sourceIndex = baseSourceIndex + m.index
    sourceLength = js.length16 m.text
    atom = m.text
    bar = m[1]
    secondClef, atom = splitSecondClef atom
    atom, barSigns, barWithCarryover = splitBarSigns atom, bar
    if atom != " " and js.charat16(atom, 0) != "/" and atom != "[nocustos]" and not R.test(noteMarkRegex, atom)
      endsWithSpace = false
    if atom == "," or atom == ",0"
      addNotation Signs.QuarterBar.new barWithCarryover, atom == ",0"
    elseif atom == "`" or atom == "`0"
      addNotation Signs.Virgula.new barWithCarryover, atom == "`0"
    elseif atom == "^" or atom == "^0"
      addNotation Signs.DivisioMinimis.new barWithCarryover, atom == "^0"
    elseif atom == ",?" or atom == ",0?" or atom == ",?0" or atom == "`?" or atom == "`0?" or atom == "`?0"
      high = js.includes16 atom, "0"
      parenthesizedBar = if js.charat16(atom, 0) == "," then Signs.QuarterBar.new(barWithCarryover, high) else Signs.Virgula.new(barWithCarryover, high)
      parenthesizedBar.parenthesized = true
      addNotation parenthesizedBar
    elseif atom == ";"
      addNotation Signs.HalfBar.new barWithCarryover
    elseif atom == ";1" or atom == ";2" or atom == ";3" or atom == ";4" or atom == ";5" or atom == ";6" or atom == ";7" or atom == ";8" or
        atom == ",1" or atom == ",2" or atom == ",3" or atom == ",4" or atom == ",5" or atom == ",6" or atom == ",7" or atom == ",8"
      addNotation Signs.DominicanBar.new js.parseint(js.charat16(atom, 1))
    elseif atom == ":" or atom == ":?"
      addNotation Signs.FullBar.new barWithCarryover, atom == ":?"
    elseif atom == "::"
      addNotation Signs.DoubleBar.new!
    elseif atom == "c1" or atom == "c2" or atom == "c3" or atom == "c4" or atom == "c5" or
        atom == "f1" or atom == "f2" or atom == "f3" or atom == "f4" or atom == "f5" or
        atom == "cb1" or atom == "cb2" or atom == "cb3" or atom == "cb4" or atom == "cb5" or
        atom == "fb1" or atom == "fb2" or atom == "fb3" or atom == "fb4" or atom == "fb5"
      ctxt.activeClef = createClef(js.charat16(atom, 0), js.parseint(js.charat16(atom, js.length16(atom) - 1)), js.charat16(atom, 1) == "b")
      addNotation ctxt.activeClef
    elseif atom == "treble1" or atom == "treble2" or atom == "treble3" or atom == "treble4" or atom == "treble5" or
        atom == "treble-1" or atom == "treble-2" or atom == "treble-3" or atom == "treble-4" or atom == "treble-5"
      ctxt.activeClef = TrebleClef.new 2 * js.parseint(js.charat16(atom, js.length16(atom) - 1)) - 1, 2, nil, js.charat16(atom, 6) == "-"
      addNotation ctxt.activeClef
    elseif atom == "xp1" or atom == "xp2" or atom == "xp3" or atom == "xp4" or atom == "xp5" or
        atom == "xp-1" or atom == "xp-2" or atom == "xp-3" or atom == "xp-4" or atom == "xp-5"
      ctxt.activeClef = ChiRhoClef.new 2 * js.parseint(js.charat16(atom, js.length16(atom) - 1)) - 1, 2, nil, js.charat16(atom, js.length16(atom) - 2) == "-"
      addNotation ctxt.activeClef
    elseif atom == "z" or atom == "z+" or atom == "z-" or atom == "Z" or atom == "Z+" or atom == "Z-"
      addNotation ChantLineBreak.new js.charat16(atom, 0) == "z", (if js.charat16(atom, 1) == "+" then "force" elseif js.charat16(atom, 1) == "-" then "none" else "auto")
    elseif atom == "z0"
      addNotation Signs.Custos.new true
    elseif atom == "[nocustos]"
      note = lastParsedNote notes, notations
      if note
        note.noCustos = true
      else
        nextNoteMarks[#nextNoteMarks + 1] = (n) -> n.noCustosBefore = true
    elseif atom == "[["
      nextNoteMarks[#nextNoteMarks + 1] = markBracketStart
      spaceBeforeNextNote = 0 if spaceBeforeNextNote == nil
    elseif atom == "]]"
      note = lastParsedNote notes, notations
      if note
        hasBracketStart = false
        for mark in *nextNoteMarks
          hasBracketStart = true if mark == markBracketStart
        note.bracketEnd = true unless hasBracketStart
      spaceBeforeNextNote = 0 if spaceBeforeNextNote == nil
    elseif atom == "<nlba>"
      nextNoteMarks[#nextNoteMarks + 1] = markNoLineBreakStart
      spaceBeforeNextNote = TrailingSpaceMultiple 1
    elseif atom == "</nlba>"
      markEnd = (n) ->
        merged = {}
        if n.noLineBreak
          for k, v in pairs n.noLineBreak
            merged[k] = v
        merged["end"] = true
        n.noLineBreak = merged
      note = lastParsedNote notes, notations
      if note then markEnd(note) else nextNoteMarks[#nextNoteMarks + 1] = markEnd
      spaceBeforeNextNote = TrailingSpaceMultiple 1
    elseif atom == "@["
      nextNoteMarks[#nextNoteMarks + 1] = markAutoFusionStart
    elseif atom == "]"
      note = lastParsedNote notes, notations
      if note
        merged = {}
        if note.autoFusion
          for k, v in pairs note.autoFusion
            merged[k] = v
        merged["end"] = true
        note.autoFusion = merged
      autoFusing = false
      filtered = {}
      for mark in *nextNoteMarks
        filtered[#filtered + 1] = mark if mark != markAutoFusionStart
      nextNoteMarks = filtered
    elseif atom == "!"
      trailingSpace = 0
      addToLastSourceGabc notes, atom
      addNotation nil
      joinsNextElement = true
    elseif atom == " "
      addSpace atom, NeumeSpace(" "), true
    elseif atom == "/0" or atom == "/!"
      addSpace atom, NeumeSpace(atom), false
    elseif js.startswith16 atom, "/["
      factor = js.parsefloat js.slice16(atom, 2, js.length16(atom) - 1)
      addSpace atom, NeumeSpace("/", factor), factor > 0
    elseif js.charat16(atom, 0) == "/"
      slashes = js.length16 atom
      -- « // » vaut deux « / », chaque barre de plus un « / » : un seul
      -- NeumeSpace étiqueté (facteur slashes / 2), pour que la mise en page
      -- reconnaisse aussi « /// » et suivants.
      spaceFn = if slashes == 1
        NeumeSpace "/"
      else
        NeumeSpace "//", slashes / 2
      addSpace atom, spaceFn, true
    elseif js.charat16(atom, 0) == "["
      instruction = js.slice16 atom, 1, js.length16(atom) - 1
      command = R.exec_at bracketedCommandRegex, instruction, 0
      results = R.exec_at ledgerLineRegex, instruction, 0
      line = results and not results[2] and customLedgerLine(results)
      if command and command[1] == "alt"
        text = command[2]
        alIndex = sourceIndex + 1
        nextNoteMarks[#nextNoteMarks + 1] = (n) -> n.alText = AboveLinesText.new(ctxt, text, n, alIndex)
      elseif line
        lineBefore = {}
        for k, v in pairs line
          lineBefore[k] = v
        lineBefore.before = true
        nextNoteMarks[#nextNoteMarks + 1] = (n) ->
          n.customLedgerLines = (n.customLedgerLines or {})
          n.customLedgerLines[#n.customLedgerLines + 1] = lineBefore
      else
        processEpisemaTuning instruction, nil
    elseif js.length16(atom) > 1 and js.endswith16(atom, "+")
      custos = Signs.Custos.new!
      setStaffPositionAndOffset custos, atom, ctxt.activeClef
      addNotation custos
    elseif js.length16(atom) > 1 and R.test(patterns.accidentalLetter, js.charat16(atom, 1))
      accidentalType = nil
      c1 = js.charat16 atom, 1
      if c1 == "y" or c1 == "Y" then accidentalType = Signs.AccidentalType.Natural
      elseif c1 == "#" then accidentalType = Signs.AccidentalType.Sharp
      else accidentalType = Signs.AccidentalType.Flat
      noteArray = {}
      createNoteFromData ctxt, ctxt.activeClef, atom, noteArray, sourceIndex
      accidental = Signs.Accidental.new noteArray[1].staffPosition, accidentalType,
        R.test(patterns.parenthesizedAccidental, atom)
      accidental.parenthesized = true if js.charat16(atom, 2) == "?"
      accidental.pitch = ctxt.activeClef\staffPositionToPitch noteArray[1].staffPosition
      accidental.sourceIndex = sourceIndex
      accidental.sourceLength = sourceLength
      accidental.trailingSpace = TrailingSpaceForAccidental
      ctxt.activeClef.activeAccidental = accidental
      addNotation accidental
    elseif js.length16(atom) > 1 and js.charat16(atom, 0) == "{"
      trailingSpace = 0
      addNotation nil
      bracketedNotations = parseNotations ctxt, m[2], sourceIndex + 1
      marksForNext, nextNoteMarks = takeNoteMarks marksForNext, nextNoteMarks
      for neume in *bracketedNotations
        neume.hasNoWidth = true
        neume.firstWithNoWidth = bracketedNotations[1]
      for neume in *bracketedNotations
        notations[#notations + 1] = neume
      joinsNextElement = false
    else
      if spaceBeforeNextNote != nil
        if #notes > 0
          trailingSpace = spaceBeforeNextNote
          addNotation nil
          joinsNextElement = spaceBeforeNextNote == 0
        spaceBeforeNextNote = nil
      if insertionIndex == -1
        trailingSpace = TrailingSpaceMultiple 1
        addNotation nil
      firstNewNote = #notes
      createNoteFromData ctxt, ctxt.activeClef, atom, notes, sourceIndex
      for mark in *nextNoteMarks
        mark notes[firstNewNote + 1]
      nextNoteMarks = {}
      if notes[firstNewNote + 1].autoFusion and notes[firstNewNote + 1].autoFusion.start
        autoFusing = true
      if autoFusing
        for i = firstNewNote + 1, #notes
          autoFused[notes[i]] = true
      insertionIndex -= 1 if insertionIndex
    if js.includes16 barSigns, "'"
      notations[#notations].hasVerticalEpisema = true
    last = m.endpos
  addNotation nil
  finishParsedNotations notations, endsWithSpace, nextNoteMarks

-- Gabc.ts:525
TrailingSpaceForAccidental = (ctxt) -> ctxt.staffInterval * ctxt.dimensions.alterationspace
-- Gabc.ts:527
TrailingSpaceMultiple = (multiplier) -> (ctxt) -> ctxt.intraNeumeSpacing * multiplier
-- Gabc.ts:530
-- Espace neumatique explicite (« / », « // », blanc, « /0 », « /! ») : fonction
-- appelable étiquetée, pour que la mise en page reconnaisse ces écarts (largeur
-- minimale non compressible) sans dépendre de leur valeur.
-- Le blanc vaut une note entière : la largeur d'un punctum, pas un multiple de
-- « / » (il ne suit donc pas interglyphspace). Voir docs/agents/dimensions.md.
NeumeSpace = (code, factor) ->
  factor = 1 if factor == nil
  space = {
    isNeumeSpace: true
    code: code
    factor: factor
    __call: (_, ctxt) ->
      width = if code == " "
        ctxt.glyphPunctumWidth * ctxt.glyphScaling
      else
        ctxt.intraNeumeSpacing * ctxt.neumeSpaceMultipliers[code]
      width * factor
  }
  setmetatable space, space

-- Gabc.ts:3526
createClef = (type, line, flat) ->
  staffPosition = 2 * line - 1
  if type == "c"
    return DoClef.new staffPosition, 2,
      (if flat then Signs.Accidental.new(staffPosition - 1, Signs.AccidentalType.Flat) else nil)
  FaClef.new staffPosition, 2,
    (if flat then Signs.Accidental.new((if staffPosition <= 3 then staffPosition + 3 else staffPosition - 4), Signs.AccidentalType.Flat) else nil)

-- Gabc.ts:3567
joinElements = (neumes, joinsPreviousElement) ->
  tailLiquescence = bor(LiquescentType.Large, bor(LiquescentType.Small, bor(LiquescentType.Ascending, LiquescentType.Descending)))
  isInclinatum = (note) -> note.shape == NoteShape.Inclinatum
  glyphs = {}
  run = {}
  runIsFused = false
  endRun = ->
    i = 0
    while i < #run
      glyph = nextGregorioGlyph run, i
      notesSlice = {}
      for k = i + 1, i + glyph.length
        notesSlice[#notesSlice + 1] = run[k]
      glyphs[#glyphs + 1] = { notes: notesSlice, kind: glyph.kind, fused: runIsFused and i == 0 }
      i += glyph.length
    run = {}
  for neume in *neumes
    isFusedNeume = js.isa neume, Neumes.FusedNeume
    if isFusedNeume or neume.fusedToPrevious or #run == 0
      endRun!
      runIsFused = js.truthy neume.fusedToPrevious
    if isFusedNeume
      notesCopy = {}
      for note in *neume.notes
        notesCopy[#notesCopy + 1] = note
      glyphs[#glyphs + 1] = { notes: notesCopy, fused: js.truthy(neume.fusedToPrevious), isFusedNeume: true }
    else
      for note in *neume.notes
        run[#run + 1] = note
  endRun!
  isSingleNote = (glyph) ->
    not isInclinatum(glyph.notes[1]) and (#glyph.notes == 1 or
      (not glyph.isFusedNeume and (glyph.notes[1].shape == NoteShape.Virga or glyph.notes[1].shape == NoteShape.Stropha)))
  isInclinata = (glyph) -> isInclinatum glyph.notes[1]
  isPes = (glyph) -> not glyph.isFusedNeume and glyph.kind == Neumes.FusedGlyphKind.Pes
  isVirga = (glyph) -> not glyph.isFusedNeume and glyph.kind == Neumes.FusedGlyphKind.Virga
  isStropha = (glyph) -> #glyph.notes == 1 and glyph.notes[1].shape == NoteShape.Stropha
  isDescending = (glyph) -> #glyph.notes > 1 and glyph.notes[#glyph.notes].staffPosition < glyph.notes[1].staffPosition
  lastNoteOf = (glyph) -> glyph.notes[#glyph.notes]
  doNotCut = joinsPreviousElement
  forceCut = false
  previous = nil
  starts = {}
  for i = 1, #glyphs
    glyph = glyphs[i]
    cut = false
    if i > 1 and glyph.fused
      doNotCut = true
    elseif forceCut
      cut = true
      previous = nil
    forceCut = false
    if isInclinata(glyph) and not isDescending(glyph)
      cut = true unless doNotCut
      doNotCut = true
    elseif isStropha(glyph) or (isInclinata(glyph) and isDescending(glyph))
      doNotCut = false
      if isStropha(glyph) and band(lastNoteOf(glyph).liquescent, bor(LiquescentType.Ascending, LiquescentType.Descending)) != 0
        forceCut = true
    else
      step = if previous then glyph.notes[1].staffPosition - lastNoteOf(previous).staffPosition else 0
      if previous and band(lastNoteOf(previous).liquescent, tailLiquescence) == 0 and
          ((isSingleNote(previous) and step == 0) or
           (isInclinata(previous) and isSingleNote(glyph) and math.abs(step) < 2) or
           (isPes(previous) and isVirga(glyph) and step >= 0))
        doNotCut = false
      elseif doNotCut
        doNotCut = false
      else
        cut = true
    forceCut = true if #lastNoteOf(glyph).morae > 0
    previous = glyph
    cut = not joinsPreviousElement if i == 1
    starts[glyph.notes[1]] = true if cut
  for i = 1, #neumes
    neume = neumes[i]
    cut = js.truthy starts[neume.notes[1]]
    neume.continuesElement = not cut
    -- Une frontière implicite entre deux éléments vaut l'espace de « / » :
    -- le zéro de raccord d'une note montante ne tient que si les notes sont
    -- effectivement chaînées (même élément). Sinon leurs encres se soudent.
    -- Un « ! » ou un espace explicite n'est pas une frontière coupée : son
    -- zéro (ou sa largeur) est conservé tel quel.
    if cut and i > 1 and neumes[i - 1].trailingSpace == 0
      neumes[i - 1].trailingSpace = NeumeSpace "/"
    for k = 1, #neume.notes
      neume.notes[k].startsElement = true if k > 1 and starts[neume.notes[k]]
  doNotCut and not forceCut

-- Gabc.ts:1152
NeumeBuilder = oop.extend nil, {
  init: (self, notes) ->
    self.notes = notes
    self.neumes = {}
    self.firstNoteIndex = 0
    self.currNoteIndex = 0
  createNeume: (self, neume, includeCurrNote, includePrevNote) ->
    includePrevNote = true if includePrevNote == nil
    lastNoteIndex = nil
    if includeCurrNote then lastNoteIndex = self.currNoteIndex
    elseif includePrevNote then lastNoteIndex = self.currNoteIndex - 1
    else lastNoteIndex = self.currNoteIndex - 2
    return nil if lastNoteIndex < 0
    while self.firstNoteIndex <= lastNoteIndex
      note = self.notes[self.firstNoteIndex + 1]
      self.firstNoteIndex += 1
      neume\addNote note
      if note.alText
        neume.alText = neume.alText or {}
        neume.alText[#neume.alText + 1] = note.alText
        note.alText.noteIndex = self.firstNoteIndex - 1
    self.neumes[#self.neumes + 1] = neume
    unless includeCurrNote
      self.currNoteIndex -= 1
      self.currNoteIndex -= 1 unless includePrevNote
      neume.keepWithNext = true
      nextNote = self.notes[self.currNoteIndex + 2]
      lastNote = neume.notes[#neume.notes]
      if nextNote.shape == NoteShape.Quilisma
        -- Un quilisma se colle à la note précédente, sauf à l'unisson : deux
        -- notes de même hauteur gardent la réserve de la distropha
        -- (intraNeumeSpacing), sinon leurs encres se soudent.
        if lastNote and nextNote.staffPosition == lastNote.staffPosition
          neume.trailingSpace = NeumeSpace "/"
        else
          neume.trailingSpace = 0
      else
        neume.trailingSpace = NeumeSpace "/"
        neume.allowLineBreakBeforeNext = true
    states.unknown
}

states = {}

states.unknown = {
  neume: -> Neumes.Punctum.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if currNote.linea
      return builder\createNeume Neumes.Punctum.new!, true
    elseif currNote.shape == NoteShape.Virga
      return states.virga
    elseif currNote.shape == NoteShape.Stropha
      return states.apostropha
    elseif currNote.shape == NoteShape.Oriscus
      return states.oriscus
    elseif currNote.shape == NoteShape.Inclinatum
      return states.punctaInclinata
    elseif band(currNote.shapeModifiers, NoteShapeModifiers.Cavum) != 0 and band(currNote.shapeModifiers, NoteShapeModifiers.Linea) != 0
      return builder\createNeume Neumes.Punctum.new!, true
    else
      states.punctum
}

states.punctum = {
  neume: -> Neumes.Punctum.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if currNote.shape == NoteShape.Oriscus and band(currNote.shapeModifiers, NoteShapeModifiers.Stemmed) != 0 and
        currNote.staffPosition > prevNote.staffPosition and prevNote.liquescent == LiquescentType.None and
        currNote.liquescent == LiquescentType.None
      return states.pesOriscus
    if currNote.shape != NoteShape.Default or prevNote.liquescent == LiquescentType.Small
      neume = Neumes.Punctum.new!
      state = builder\createNeume neume, false
      if currNote.staffPosition > prevNote.staffPosition and
          (js.jsmod(currNote.staffPosition, 2) == 1 or prevNote.staffPosition != currNote.staffPosition - 1 or
           not prevNote.morae or #prevNote.morae == 0)
        neume.trailingSpace = 0
      return state
    if currNote.staffPosition > prevNote.staffPosition
      currNote.ictus.positionHint = MarkingPositionHint.Above if currNote.ictus
      return builder\createNeume(Neumes.PesQuadratum.new!, true) if prevNote.quadratum
      return states.podatus
    elseif currNote.staffPosition < prevNote.staffPosition
      prevNote.ictus.positionHint = MarkingPositionHint.Above if prevNote.ictus
      return (if currNote.shape == NoteShape.Inclinatum then states.climacus else states.clivis)
    elseif not prevNote.morae or #prevNote.morae == 0
      return states.distropha
    builder\createNeume Neumes.Punctum.new!, false
}

states.punctaInclinata = {
  neume: -> Neumes.PunctaInclinata.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if currNote.shape != NoteShape.Inclinatum
      builder\createNeume Neumes.PunctaInclinata.new!, false
    else
      states.punctaInclinata
}

states.oriscus = {
  neume: -> Neumes.Oriscus.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if currNote.shape == NoteShape.Default
      if currNote.staffPosition > prevNote.staffPosition
        return builder\createNeume Neumes.PesQuassus.new!, true
      elseif currNote.staffPosition < prevNote.staffPosition
        return builder\createNeume Neumes.Clivis.new!, true
    neume = Neumes.Oriscus.new!
    state = builder\createNeume neume, false
    if currNote.staffPosition > prevNote.staffPosition and
        (js.jsmod(currNote.staffPosition, 2) == 1 or prevNote.staffPosition != currNote.staffPosition - 1 or
         not prevNote.morae or #prevNote.morae == 0)
      neume.trailingSpace = 0
    state
}

states.pesOriscus = {
  neume: -> Neumes.PesOriscus.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if currNote.shape == NoteShape.Default and currNote.staffPosition > prevNote.staffPosition
      states.salicus
    else
      builder\createNeume Neumes.PesOriscus.new!, false
}

states.podatus = {
  neume: -> Neumes.Podatus.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if currNote.staffPosition > prevNote.staffPosition
      currNote.ictus.positionHint = MarkingPositionHint.Above if currNote.ictus
      prevNote.ictus.positionHint = MarkingPositionHint.Below if prevNote.ictus
      return (if prevNote.shape == NoteShape.Oriscus then states.salicus else states.scandicus)
    elseif currNote.staffPosition < prevNote.staffPosition
      return (if currNote.shape == NoteShape.Inclinatum then states.pesSubpunctis else states.torculus)
    else
      builder\createNeume Neumes.Podatus.new!, false
}

states.clivis = {
  neume: -> Neumes.Clivis.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if currNote.shape == NoteShape.Default and currNote.staffPosition > prevNote.staffPosition
      currNote.ictus.positionHint = MarkingPositionHint.Above if currNote.ictus
      return states.porrectus
    elseif currNote.staffPosition < prevNote.staffPosition and band(currNote.liquescent, LiquescentType.Small) != 0
      return builder\createNeume Neumes.Ancus.new!, true
    else
      builder\createNeume Neumes.Clivis.new!, false
}

states.climacus = {
  neume: -> Neumes.Climacus.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if currNote.shape != NoteShape.Inclinatum then builder\createNeume Neumes.Climacus.new!, false else states.climacus
}

states.porrectus = {
  neume: -> Neumes.Porrectus.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if currNote.shape == NoteShape.Default and currNote.staffPosition < prevNote.staffPosition
      builder\createNeume Neumes.PorrectusFlexus.new!, true
    else
      builder\createNeume Neumes.Porrectus.new!, false
}

states.pesSubpunctis = {
  neume: -> Neumes.PesSubpunctis.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if currNote.shape != NoteShape.Inclinatum then builder\createNeume Neumes.PesSubpunctis.new!, false else states.pesSubpunctis
}

states.salicus = {
  neume: -> Neumes.Salicus.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if currNote.shape == NoteShape.Default and currNote.staffPosition < prevNote.staffPosition
      states.salicusFlexus
    else
      builder\createNeume Neumes.Salicus.new!, false
}

states.salicusFlexus = {
  neume: -> Neumes.SalicusFlexus.new!
  handle: (currNote, prevNote, notesRemaining, builder) -> builder\createNeume Neumes.SalicusFlexus.new!, false
}

states.scandicus = {
  neume: -> Neumes.Scandicus.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if prevNote.shape == NoteShape.Virga and currNote.shape == NoteShape.Inclinatum and currNote.staffPosition < prevNote.staffPosition
      builder\createNeume Neumes.Podatus.new!, false, false
    elseif currNote.shape == NoteShape.Default and currNote.staffPosition < prevNote.staffPosition
      states.scandicusFlexus
    else
      builder\createNeume Neumes.Scandicus.new!, false
}

states.scandicusFlexus = {
  neume: -> Neumes.ScandicusFlexus.new!
  handle: (currNote, prevNote, notesRemaining, builder) -> builder\createNeume Neumes.ScandicusFlexus.new!, false
}

states.virga = {
  neume: -> Neumes.Virga.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if currNote.shape == NoteShape.Inclinatum and currNote.staffPosition < prevNote.staffPosition
      states.climacus
    elseif currNote.shape == NoteShape.Virga and currNote.staffPosition == prevNote.staffPosition
      states.bivirga
    else
      builder\createNeume Neumes.Virga.new!, false
}

states.bivirga = {
  neume: -> Neumes.Bivirga.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if currNote.shape == NoteShape.Virga and currNote.staffPosition == prevNote.staffPosition
      builder\createNeume Neumes.Trivirga.new!, true
    else
      builder\createNeume Neumes.Bivirga.new!, false
}

states.apostropha = {
  neume: -> Neumes.Apostropha.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if currNote.staffPosition == prevNote.staffPosition
      states.distropha
    else
      builder\createNeume Neumes.Apostropha.new!, false
}

states.distropha = {
  neume: -> Neumes.Distropha.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if currNote.staffPosition == prevNote.staffPosition
      if prevNote.morae and #prevNote.morae > 0
        builder\createNeume Neumes.Distropha.new!, false
      else
        states.tristropha
    else
      builder\createNeume Neumes.Apostropha.new!, false, false
}

states.tristropha = {
  neume: -> Neumes.Tristropha.new!
  handle: (currNote, prevNote, notesRemaining, builder) -> builder\createNeume Neumes.Distropha.new!, false, false
}

states.torculus = {
  neume: -> Neumes.Torculus.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if currNote.shape == NoteShape.Default and currNote.staffPosition > prevNote.staffPosition
      currNote.ictus.positionHint = MarkingPositionHint.Above if currNote.ictus
      return states.torculusResupinus
    builder\createNeume Neumes.Torculus.new!, false
}

states.torculusResupinus = {
  neume: -> Neumes.TorculusResupinus.new!
  handle: (currNote, prevNote, notesRemaining, builder) ->
    if currNote.shape == NoteShape.Default and currNote.staffPosition < prevNote.staffPosition
      builder\createNeume Neumes.TorculusResupinusFlexus.new!, true
    else
      builder\createNeume Neumes.TorculusResupinus.new!, false
}

-- Gabc.ts:3661
createNeumesFromNotes = (ctxt, notes, finalTrailingSpace) ->
  builder = NeumeBuilder.new notes
  neumes = builder.neumes
  state = states.unknown
  while builder.currNoteIndex < #notes
    prevNote = if builder.currNoteIndex > 0 then notes[builder.currNoteIndex] else nil
    currNote = notes[builder.currNoteIndex + 1]
    if (currNote.linea or currNote.quadratum) and state != states.unknown
      state = builder\createNeume state.neume!, false
    else
      state = state.handle currNote, prevNote, #notes - 1 - builder.currNoteIndex, builder
    if builder.currNoteIndex == #notes - 1 and state != states.unknown
      builder\createNeume state.neume!, true
    builder.currNoteIndex += 1
  setFinalTrailingSpace ctxt, neumes, finalTrailingSpace
  neumes

-- Gabc.ts:3709
createFusedNeumes = (ctxt, notes, finalTrailingSpace, autoFused) ->
  pieces = {}
  startsArea = (note) -> js.truthy(note.autoFusion and note.autoFusion.start)
  addNeumes = (someNotes, fused) ->
    neumes = createNeumesFromNotes ctxt, someNotes, DefaultTrailingSpace
    for i = 1, #neumes
      neume = neumes[i]
      neumeFused = fused and i == 1
      pieces[#pieces + 1] = { glyph: fusedGlyphOfNeume(neume, neumeFused), neume: neume, fused: neumeFused }
  addSegment = (segment, fusedAfter) ->
    glyphs = {}
    i = 0
    fused = js.truthy(segment[1].fused) and not isNeverFused(segment[1])
    while i < #segment
      glyph = nextGregorioGlyph segment, i
      glyphs[#glyphs + 1] = { start: i, length: glyph.length, kind: glyph.kind, fused: fused }
      fused = js.truthy glyph.fusesNext
      i += glyph.length
    first = 0
    while first < #glyphs and glyphs[first + 1].fused and glyphs[first + 1].kind
      first += 1
    last = #glyphs
    if fusedAfter
      while last > first and glyphs[last].kind and (last == #glyphs or glyphs[last + 1].fused)
        last -= 1
    addGlyph = (glyph) ->
      slice = {}
      for k = glyph.start + 1, glyph.start + glyph.length
        slice[#slice + 1] = segment[k]
      pieces[#pieces + 1] = { glyph: { kind: glyph.kind, notes: slice, fused: glyph.fused }, fused: glyph.fused }
    for k = 1, first
      addGlyph glyphs[k]
    if last > first
      slice = {}
      for k = glyphs[first + 1].start + 1, glyphs[last].start + glyphs[last].length
        slice[#slice + 1] = segment[k]
      addNeumes slice, glyphs[first + 1].fused
    for k = last + 1, #glyphs
      addGlyph glyphs[k]
  addAutoFused = (areaNotes) ->
    fusing = {}
    fusingIsFused = false
    others = {}
    othersAreFused = false
    endedWithNote = false
    fusingInterval = 0
    endFusing = ->
      if #fusing > 0
        for piece in *splitFusion(fusing, fusingIsFused, fusingInterval)
          pieces[#pieces + 1] = piece
      fusing = {}
    endOthers = ->
      addNeumes others, othersAreFused if #others > 0
      others = {}
    for note in *areaNotes
      if #fusing > 0 and isTailLiquescent(note) and not note.fused and band(note.liquescent, LiquescentType.InitioDebilis) == 0
        fusing[#fusing + 1] = note
        endFusing!
        endedWithNote = true
      elseif isAutoFusible note
        previous = others[#others]
        endOthers!
        endFusing! if startsAutoFusedGlyph note
        if #fusing == 0
          fusingIsFused = js.truthy(note.fused) or (not startsArea(note) and band(note.liquescent, LiquescentType.InitioDebilis) == 0)
          fusingInterval = if previous and not startsAutoFusedGlyph(note) and
              (previous.shape == NoteShape.Stropha or previous.shape == NoteShape.Virga)
            gabcStaffPosition(note) - gabcStaffPosition(previous)
          else
            0
        fusing[#fusing + 1] = note
        endedWithNote = isTailLiquescent(note) or note.shape == NoteShape.Virga
        endFusing! if endedWithNote
      else
        endFusing!
        endOthers! if note.fused
        unless #others > 0
          othersAreFused = (js.truthy(note.fused) or (not startsArea(note) and endedWithNote)) and not isNeverFused(note)
        others[#others + 1] = note
        endedWithNote = false
    endFusing!
    endOthers!
  start = 0
  while start < #notes
    inArea = autoFused[notes[start + 1]] == true
    endp = start + 1
    while endp < #notes and (autoFused[notes[endp + 1]] == true) == inArea and
        not (inArea and startsArea(notes[endp + 1]))
      endp += 1
    if inArea
      slice = {}
      for k = start + 1, endp
        slice[#slice + 1] = notes[k]
      addAutoFused slice
    else
      segmentStart = start
      while segmentStart < endp
        segmentEnd = segmentStart + 1
        while segmentEnd < endp and not notes[segmentEnd + 1].fused
          segmentEnd += 1
        slice = {}
        for k = segmentStart + 1, segmentEnd
          slice[#slice + 1] = notes[k]
        addSegment slice, (segmentEnd < #notes and js.truthy(notes[segmentEnd + 1].fused) and not isNeverFused(notes[segmentEnd + 1]))
        segmentStart = segmentEnd
    start = endp
  neumes = {}
  fusedToPrevious = {}
  first = 1
  while first <= #pieces
    last = first + 1
    if pieces[first].glyph
      while last <= #pieces and pieces[last].fused and pieces[last].glyph
        last += 1
    run = {}
    for k = first, last - 1
      run[#run + 1] = pieces[k]
    runNeumes = {}
    if #run > 1 or (run[1].glyph and run[1].fused)
      glyphList = {}
      for piece in *run
        glyphList[#glyphList + 1] = piece.glyph
      neume = Neumes.FusedNeume.new glyphList
      lastNeume = run[#run].neume
      if lastNeume
        neume.trailingSpace = lastNeume.trailingSpace
        neume.keepWithNext = lastNeume.keepWithNext
        neume.allowLineBreakBeforeNext = lastNeume.allowLineBreakBeforeNext
      for i = 1, #neume.notes
        note = neume.notes[i]
        if note.alText
          neume.alText = neume.alText or {}
          neume.alText[#neume.alText + 1] = note.alText
          note.alText.noteIndex = i - 1
      runNeumes = { neume }
    elseif run[1].neume
      runNeumes = { run[1].neume }
    else
      runNeumes = createNeumesFromNotes ctxt, run[1].glyph.notes, DefaultTrailingSpace
    for i = 1, #runNeumes
      neumes[#neumes + 1] = runNeumes[i]
      fusedToPrevious[#fusedToPrevious + 1] = (i == 1 and run[1].fused and #neumes > 1)
    first = last
  for n = 1, #neumes - 1
    current = neumes[n]
    if fusedToPrevious[n + 1]
      current.fusedToNext = true if js.isa current, Neumes.FusedNeume
      neumes[n + 1].fusedToPrevious = true
      current.trailingSpace = 0
      current.keepWithNext = true
      current.allowLineBreakBeforeNext = false
    elseif js.is_callable(current.trailingSpace) and type(current.trailingSpace) == "table" and current.trailingSpace.isDefault
      current.keepWithNext = true
      nextNote = neumes[n + 1].notes[1]
      lastNote = current.notes[#current.notes]
      if nextNote.shape == NoteShape.Quilisma
        -- Même règle qu'à createNeume : le quilisma se colle, sauf à
        -- l'unisson où la réserve de la distropha reste due.
        if lastNote and nextNote.staffPosition == lastNote.staffPosition
          current.trailingSpace = NeumeSpace "/"
        else
          current.trailingSpace = 0
      else
        current.trailingSpace = NeumeSpace "/"
        current.allowLineBreakBeforeNext = true
  setFinalTrailingSpace ctxt, neumes, finalTrailingSpace
  neumes

-- Gabc.ts:3927
-- Étapes nommées de createNoteFromData : lecture des modificateurs d'une note.
-- Elles reçoivent la note courante et les seules valeurs qu'elles lisent, et
-- rendent ce qu'elles déplacent (note répétée, index de caractère).

-- Point d'augmentation (mora), avec son placement éventuel.
Note.applyMora = (self, ctxt, notes, haveLookahead, lookahead) ->
  if #self.morae > 0 and #notes > 0
    previousNote = notes[#notes]
    previousMora = self.morae[#self.morae]
    previousMora.note = previousNote
  mark = Markings.Mora.new ctxt, self
  if haveLookahead and lookahead == "1"
    mark.positionHint = MarkingPositionHint.Above
  elseif haveLookahead and lookahead == "0"
    mark.positionHint = MarkingPositionHint.Below
  self.morae[#self.morae + 1] = mark

-- Ictus, au-dessus par défaut sur une virga.
Note.applyIctus = (self, ctxt, haveLookahead, lookahead) ->
  mark = Markings.Ictus.new ctxt, self
  if haveLookahead and lookahead == "1"
    mark.positionHint = MarkingPositionHint.Above
  elseif haveLookahead and lookahead == "0"
    mark.positionHint = MarkingPositionHint.Below
  elseif self.shape == NoteShape.Virga
    mark.positionHint = MarkingPositionHint.Above
  self.ictus = mark

-- Modificateur « r » : cavum, ou accent / musica ficta du chiffre qui suit.
-- Rend le nombre de caractères consommés (1 quand un chiffre est lu).
Note.applyCavumModifier = (self, ctxt, haveLookahead, lookahead) ->
  unless haveLookahead and R.test(patterns.cavumDigit, lookahead)
    self.shapeModifiers = bor self.shapeModifiers, NoteShapeModifiers.Cavum
    return 0
  if lookahead == "0"
    self.shapeModifiers = bor self.shapeModifiers, NoteShapeModifiers.Cavum
    self.shapeModifiers = bor self.shapeModifiers, NoteShapeModifiers.Linea
  elseif lookahead == "1"
    self.accent = Markings.Accent.new ctxt, self, GlyphCode.AcuteAccent
  elseif lookahead == "2"
    self.accent = Markings.Accent.new ctxt, self, GlyphCode.GraveAccent
  elseif lookahead == "3"
    self.accent = Markings.Accent.new ctxt, self, GlyphCode.Circle
  elseif lookahead == "4"
    self.accent = Markings.Accent.new ctxt, self, GlyphCode.Semicircle
  elseif lookahead == "5"
    self.accent = Markings.Accent.new ctxt, self, GlyphCode.ReversedSemicircle
  elseif lookahead == "6"
    self.accent = Markings.MusicaFicta.new ctxt, self, GlyphCode.Flat
  elseif lookahead == "7"
    self.accent = Markings.MusicaFicta.new ctxt, self, GlyphCode.Natural
  elseif lookahead == "8"
    self.accent = Markings.MusicaFicta.new ctxt, self, GlyphCode.Sharp
  1

-- Oriscus : orientation éventuelle après le glyphe ; rend le caractère consommé.
Note.applyOriscusVariants = (self, haveLookahead, lookahead) ->
  if haveLookahead and (lookahead == "<" or lookahead == "1")
    self.shapeModifiers = bor self.shapeModifiers, NoteShapeModifiers.Ascending
    1
  elseif haveLookahead and (lookahead == ">" or lookahead == "0")
    self.shapeModifiers = bor self.shapeModifiers, NoteShapeModifiers.Descending
    1
  else
    0

-- Liquescence « ~ », de taille selon la forme de la note.
Note.applyLiquescent = (self) ->
  if self.shape == NoteShape.Inclinatum
    self.liquescent = bor self.liquescent, LiquescentType.Small
  elseif self.shape == NoteShape.Oriscus
    self.liquescent = bor self.liquescent, LiquescentType.Large
  else
    self.liquescent = bor self.liquescent, LiquescentType.Small

-- Altérations de pitch dues aux lettres x, y et #.
Note.adjustPitch = (self, c) ->
  if c == "x" or c == "X"
    if self.pitch.step == Step.Mi then self.pitch.step = Step.Me
    elseif self.pitch.step == Step.Ti then self.pitch.step = Step.Te
  elseif c == "y" or c == "Y"
    if self.pitch.step == Step.Te then self.pitch.step = Step.Ti
    elseif self.pitch.step == Step.Me then self.pitch.step = Step.Mi
    elseif self.pitch.step == Step.Du then self.pitch.step = Step.Do
    elseif self.pitch.step == Step.Fu then self.pitch.step = Step.Fa
  elseif c == "#"
    if self.pitch.step == Step.Do then self.pitch.step = Step.Du
    elseif self.pitch.step == Step.Fa then self.pitch.step = Step.Fu

-- Instruction entre crochets : lue jusqu'au « ] », puis appliquée à la note.
-- Rend l'index du « ] ».
Note.readBracketInstruction = (self, ctxt, data, i) ->
  startIndex = i + 1
  i += 1
  while i < js.length16(data) and js.charat16(data, i) != "]"
    i += 1
  processInstructionForNote ctxt, self, js.slice16(data, startIndex, i), startIndex
  i

createNoteFromData = (ctxt, clef, data, notes, sourceIndex) ->
  note = Note.new!
  note.sourceIndex = sourceIndex
  note.sourceGabc = restoreEscapes data
  episemaBlocks = marksForNext.episemaBlocks
  if episemaBlocks and (episemaBlocks.above or episemaBlocks.below)
    note.episemaTuning = { above: episemaBlocks.above, below: episemaBlocks.below }
  error "Invalid note data: #{data}" if js.length16(data) < 1
  if js.charat16(data, 0) == "-"
    note.liquescent = LiquescentType.InitioDebilis
    data = js.slice16 data, 1
  elseif js.charat16(data, 0) == "@"
    note.fused = true
    data = js.slice16 data, 1
  error "Invalid note data: #{data}" if js.length16(data) < 1
  firstChar = js.charat16 data, 0
  if js.upper(firstChar) == firstChar and js.lower(firstChar) != firstChar
    note.shape = NoteShape.Inclinatum
    second = js.charat16 data, 1
    leanings = { "descending", "ascending", "unison" }
    leaning = leanings[(tonumber(second) or -1) + 1]
    note.leaning = leaning if leaning
  setStaffPositionAndOffset note, data, clef
  note.pitch = clef\staffPositionToPitch note.staffPosition
  mark = nil
  episemaNoteIndex = #notes
  episemaNote = note
  i = 1
  startRepeatedNote = (sourceGabc) ->
    newNote = Note.new!
    newNote.sourceIndex = sourceIndex + i
    newNote.sourceGabc = sourceGabc
    newNote.staffPosition = note.staffPosition
    newNote.pitch = note.pitch
    notes[#notes + 1] = note
    note = newNote
    episemaNoteIndex += 1
  while i < js.length16 data
    c = js.charat16 data, i
    lookahead = "\0"
    haveLookahead = i + 1 < js.length16(data)
    lookahead = js.charat16(data, i + 1) if haveLookahead
    if c == "."
      note\applyMora ctxt, notes, haveLookahead, lookahead
    elseif c == "_"
      episemaHadModifier = false
      mark = Markings.HorizontalEpisema.new episemaNote
      while haveLookahead
        if lookahead == "0"
          mark.positionHint = MarkingPositionHint.Below
        elseif lookahead == "1"
          mark.positionHint = MarkingPositionHint.Above
        elseif lookahead == "2"
          mark.terminating = true
        elseif lookahead == "3"
          mark.alignment = Markings.HorizontalEpisemaAlignment.Left
        elseif lookahead == "4"
          mark.alignment = Markings.HorizontalEpisemaAlignment.Center
        elseif lookahead == "5"
          mark.alignment = Markings.HorizontalEpisemaAlignment.Right
        else
          break
        if mark.alignment != Markings.HorizontalEpisemaAlignment.Default and mark.positionHint != MarkingPositionHint.Below
          episemaHadModifier = true
        i += 1
        haveLookahead = i + 1 < js.length16(data)
        lookahead = js.charat16(data, i + 1) if haveLookahead
      episemaNote.episemata[#episemaNote.episemata + 1] = mark if episemaNote
      if episemaNote == note and episemaHadModifier
        episemaNote = note
      elseif episemaNoteIndex >= 0 and #notes > 0
        episemaNoteIndex -= 1
        episemaNote = notes[episemaNoteIndex + 1]
    elseif c == "'"
      note\applyIctus ctxt, haveLookahead, lookahead
    elseif c == "|"
      note.inclinataFlags = (note.inclinataFlags or 0) + 1
    elseif c == "r"
      i += note\applyCavumModifier ctxt, haveLookahead, lookahead
    elseif c == "R"
      note.shapeModifiers = bor note.shapeModifiers, NoteShapeModifiers.Linea
    elseif c == "s"
      startRepeatedNote "s" if note.shape == NoteShape.Stropha
      note.shape = NoteShape.Stropha
    elseif c == "v"
      startRepeatedNote "v" if note.shape == NoteShape.Virga
      note.shape = NoteShape.Virga
    elseif c == "V"
      if js.charat16(data, i - 1) == "V"
        note.shapeModifiers = band note.shapeModifiers, bnot(NoteShapeModifiers.Reverse)
        startRepeatedNote "V"
        note.shape = NoteShape.Virga
      else
        note.shape = NoteShape.Virga
        note.shapeModifiers = bor note.shapeModifiers, NoteShapeModifiers.Reverse
    elseif c == "w"
      note.shape = NoteShape.Quilisma
    elseif c == "W"
      note.shape = NoteShape.Quilisma
      note.quilismaQuadratum = true
    elseif c == "q"
      note.quadratum = true
    elseif c == "="
      note.linea = true
    elseif c == "o" or c == "O"
      note.shape = NoteShape.Oriscus
      note.shapeModifiers = bor(note.shapeModifiers, NoteShapeModifiers.Stemmed) if c == "O"
      i += note\applyOriscusVariants haveLookahead, lookahead
    elseif c == "~"
      note\applyLiquescent!
    elseif c == "<"
      note.liquescent = bor note.liquescent, LiquescentType.Ascending
    elseif c == ">"
      note.liquescent = bor note.liquescent, LiquescentType.Descending
    elseif c == "["
      i = note\readBracketInstruction ctxt, data, i
    else
      note\adjustPitch c
    i += 1
  notes[#notes + 1] = note

-- Gabc.ts:4271
processInstructionForNote = (ctxt, note, instruction, sourceIndexOffset) ->
  if instruction == "nocustos"
    note.noCustos = true
    return
  return if processDecorationForNote note, instruction
  results = R.exec_at bracketedCommandRegex, instruction, 0
  return if results == nil
  cmd, data = results[1], results[2]
  if cmd == "cs"
    note.choralSign = ChoralSign.new ctxt, data, note, note.sourceIndex + sourceIndexOffset
    note.choralNabc = nil
    return
  elseif cmd == "cn"
    note.choralNabc = NabcChoralSign.new data, note, note.sourceIndex + sourceIndexOffset
    note.choralSign = nil
    return
  elseif cmd == "alt"
    note.alText = AboveLinesText.new ctxt, data, note, note.sourceIndex + sourceIndexOffset
    return
  elseif cmd == "shape"
    note.shapeHint = data
    return
  elseif cmd == "ll"
    note.lowLedgerLine = data == "1" if note.lowLedgerLine == nil and R.test(patterns.ledgerLineDigit, data)
    return
  elseif cmd == "hl"
    note.highLedgerLine = data == "1" if note.highLedgerLine == nil and R.test(patterns.ledgerLineDigit, data)
    return
  results = R.exec_at braceSpecRegex, instruction, 0
  return if results == nil
  above = results[1] == "o"
  shape = Markings.BraceShape.CurlyBrace
  if results[2] == "b" then shape = Markings.BraceShape.RoundBrace
  elseif results[2] == "cb" then shape = Markings.BraceShape.CurlyBrace
  elseif results[2] == "cba" then shape = Markings.BraceShape.AccentedCurlyBrace
  attachmentPoint = if results[3] == "1" then Markings.BraceAttachment.Left else Markings.BraceAttachment.Right
  if results[4] == "{" or results[5]
    note.braceStart = Markings.BracePoint.new note, above, shape, attachmentPoint
  else
    note.braceEnd = Markings.BracePoint.new note, above, shape, attachmentPoint
  if results[5]
    note.braceStart.automatic = true
    note.braceStart.length = tex.texLengthToStaffIntervals results[5]

-- Gabc.ts:4381
endAutomaticBrace = (note) ->
  if note.braceEnd and note.braceEnd.automatic
    note.braceEnd = nil
  if needToEndBrace and not note.braceStart and not note.braceEnd
    note.braceEnd = Markings.BracePoint.new note, needToEndBrace.isAbove, needToEndBrace.shape,
      (if needToEndBrace.attachment == Markings.BraceAttachment.Left then Markings.BraceAttachment.Right else Markings.BraceAttachment.Left)
    note.braceEnd.automatic = true
    needToEndBrace = nil
  elseif note.braceStart and note.braceStart.automatic
    needToEndBrace = note.braceStart

-- Gabc.ts:4401
processDecorationForNote = (note, instruction) ->
  return true if processEpisemaTuning instruction, note
  results = R.exec_at ledgerLineRegex, instruction, 0
  if results
    if results[2] and results[1] == "o"
      note.ledgerLineAbove = results[2] == "1" if note.ledgerLineAbove == nil
    elseif results[2]
      note.ledgerLineBelow = results[2] == "1" if note.ledgerLineBelow == nil
    else
      line = customLedgerLine results
      if line
        note.customLedgerLines = (note.customLedgerLines or {})
        note.customLedgerLines[#note.customLedgerLines + 1] = line
    return true
  results = R.exec_at slurRegex, instruction, 0
  if results
    mark = {
      isAbove: results[1] == "o"
      shift: tonumber results[2]
      kind: (if results[5] == "{" then "start" elseif results[5] == "}" then "end" else "fixed")
    }
    if mark.kind == "fixed"
      width = tex.texLengthToStaffIntervals results[3]
      height = tex.texLengthToStaffIntervals results[4]
      return true if width == nil or height == nil
      mark.width = width
      mark.height = height
    note.slurs = (note.slurs or {})
    note.slurs[#note.slurs + 1] = mark
    return true
  false

-- Gabc.ts:4442
processEpisemaTuning = (instruction, note) ->
  results = R.exec_at episemaTuningRegex, instruction, 0
  return false unless results
  side = if results[1] == "o" then "above" else "below"
  hasPositionOrNudge = js.truthy(results[2]) or js.truthy(results[3])
  tuning = {}
  tuning.position = results[2] if results[2]
  if results[3]
    nudge = tex.texLengthToStaffIntervals results[3]
    return true if nudge == nil
    tuning.nudge = nudge
  blocks = marksForNext.episemaBlocks or {}
  if results[4] == "{"
    unless blocks[side]
      nb = {}
      for k, v in pairs blocks
        nb[k] = v
      tcopy = {}
      for k, v in pairs tuning
        tcopy[k] = v
      tcopy.block = true
      nb[side] = tcopy
      nMarks = {}
      for k, v in pairs marksForNext
        nMarks[k] = v
      nMarks.episemaBlocks = nb
      marksForNext = nMarks
  elseif results[4] == "}"
    unless hasPositionOrNudge
      nb = {}
      for k, v in pairs blocks
        nb[k] = v
      nb[side] = nil
      nMarks = {}
      for k, v in pairs marksForNext
        nMarks[k] = v
      nMarks.episemaBlocks = nb
      marksForNext = nMarks
  elseif note and hasPositionOrNudge and not blocks[side]
    merged = {}
    if note.episemaTuning
      for k, v in pairs note.episemaTuning
        merged[k] = v
    merged[side] = tuning
    note.episemaTuning = merged
  true

-- Gabc.ts:4470
customLedgerLine = (results) ->
  isAbove = results[1] == "o"
  return { isAbove: isAbove, kind: "end" } if results[3]
  extent = (text) ->
    if text == "0" then 0 elseif text == "1" then "overhang" else tex.texLengthToStaffIntervals(text)
  left = extent results[4]
  right = if results[5] == ";" then tex.texLengthToStaffIntervals(results[6]) else extent(results[6])
  return nil if left == nil or right == nil
  { isAbove: isAbove, kind: (if results[5] == ";" then "fixed" else "start"), left: left, right: right }

-- Gabc.ts:4556
gabcHeightToExsurgeHeight = (gabcHeight) ->
  letter = js.lower gabcHeight
  js.char_code_at16(letter, 0) - js.char_code_at16("c", 0) - (if letter == "p" then 1 else 0)

-- Gabc.ts:4569
getStaffPositionOffset = (staffPosition, zeroOrNine) ->
  offset = 0
  if zeroOrNine and R.test(patterns.zeroOrNine, zeroOrNine)
    basis = if js.jsmod(staffPosition, 2) != 0 then 2 else 1
    offset = (if tonumber(zeroOrNine) != 0 then basis else -basis) / 3
  offset

-- Gabc.ts:4584
setStaffPositionAndOffset = (note, gabcAtom, clef) ->
  staffPosition = gabcHeightToExsurgeHeight js.charat16(gabcAtom, 0)
  note.staffPositionOffset = 0
  if js.isa clef, ChiRhoClef
    first = js.charat16 gabcAtom, 0
    isLeaning = js.isa(note, Note) and R.test(patterns.chiRhoLetter, first) and js.charat16(gabcAtom, 1) == "0"
    zeroOrNine = if isLeaning then nil else js.charat16(gabcAtom, 1)
    zeroOrNine = "0" if js.jsmod(staffPosition, 2) == 0 and zeroOrNine != "9"
    note.staffPositionOffset = getStaffPositionOffset staffPosition, zeroOrNine
  note.staffPosition = staffPosition + note.staffPositionOffset

return {
  :GabcHeader, :createMappingsFromSource, :createMappingsFromWords, :readSource
  :getNabcLines, :getLyricLines, :splitLyricLine, :applyLyricLines, :splitNabc
  :applyHeader, :modeText, :splitWords, :splitMaskedWords, :parseWord, :parseSource
  :createMappingFromWord, :createSyllableLyrics, :createLyric, :makeLyric
  :parseNotations, :createClef, :joinElements, :createNeumesFromNotes
  :createFusedNeumes, :createNoteFromData, :processInstructionForNote
  :processDecorationForNote, :processEpisemaTuning, :customLedgerLine
  :setStaffPositionAndOffset, :gabcHeightToExsurgeHeight, :getStaffPositionOffset
  :maskGabc, :isEmptyWord, :splitWordsAfresh, :replaceLyricTies
  :maskWordEnds, :nonEmptyWords, :setAutomaticLeanings, :markBracketStart
  :markNoLineBreakStart, :markAutoFusionStart, :readSyllableControls
  :lyricTextIndex, :linkTranslation, :endTrailingAreas, :elementCountForNotations
  :TrailingSpaceForAccidental, :hasMarks, :mergeAreas, :openStylesKey, :openStylesAfter
  :openStylesAfterLines, :openingTags, :noMarksForNext, :findHeaderEnd, :matchHeaderLine
  :camelCaseKey, :readHeaderField
}
