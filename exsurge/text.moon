-- Port of Exsurge.Text.ts (40a2f01): syllabification and vowel centering.
-- JavaScript string indices are UTF-16 indexes; the port indexes unit arrays
-- with the same 0-based positions to keep the algorithms identical.

js = require "exsurge.js"
R = require "exsurge.regex"
oop = require "exsurge.oop"
unicode = require "exsurge.unicode"

whitespaceRegex = R.compile [[[\s]+]], ""

has = js.arr_includes
idx = js.arr_indexof
sub = (u, start, len) ->
  if len == nil
    js.slice16 js.from_u16(u), start
  else
    js.slice16 js.from_u16(u), start, start + len

-- Text.ts:19
Language = oop.extend nil, {
  init: (self, name) ->
    self.name = if name != nil then name else "<unknown>"
    self.centerNeume = false

  -- Text.ts:36
  syllabify: (self, text) ->
    parsedWords = {}
    return parsedWords if text == nil or text == ""
    words = R.split whitespaceRegex, text
    for word in *words
      parsedWords[#parsedWords + 1] = self\syllabifyWord word
    parsedWords
}

-- Text.ts:61
English = oop.extend Language, {
  init: (self) ->
    Language.init self, "English"
    self.centerNeume = true
    self.regexLetter = R.compile [[[a-z\u00c0-\u02af\u0300-\u036f\u1e00-\u1eff‿]+]], "i"

  -- Text.ts:75
  findVowelSegment: (self, s, startIndex) ->
    match = R.exec_at self.regexLetter, js.slice16(s, startIndex), 0
    if match
      return { found: true, startIndex: startIndex + match.index, length: js.length16 match.text }
    { found: false, startIndex: -1, length: -1 }
}

-- Text.ts:92
Latin = oop.extend Language, {
  init: (self) ->
    Language.init self, "Latin"
    self.diphthongs = { "ae", "au", "oe", "aé", "áu", "oé" }
    self.possibleDiphthongs = {}
    for d in *self.diphthongs
      self.possibleDiphthongs[#self.possibleDiphthongs + 1] = d
    for d in *{ "ei", "eu", "ui", "éi", "éu", "úi" }
      self.possibleDiphthongs[#self.possibleDiphthongs + 1] = d
    self.regexVowel = R.compile [[(i|(?:[qg]|^)u)?([eé][iu]|[uú]i|[ao][eé]|[aá]u|[aeiouáéíóúäëïöüāēīōūăĕĭŏŭåe̊o̊ůæœǽyýÿ)]], "gi"

    wordExceptions = {}
    wordExceptions.huius = { "hui", "us" }
    wordExceptions.cuius = { "cui", "us" }
    wordExceptions.huic = { "huic" }
    wordExceptions.cui = { "cui" }
    wordExceptions.hui = { "hui" }
    wordExceptions.euge = { "eu", "ge" }
    wordExceptions.seu = { "seu" }
    self.wordExceptions = wordExceptions

    self.vowels = {
      "a", "e", "i", "o", "u", "á", "é", "í", "ó", "ú", "ä", "ë", "ï", "ö"
      "ü", "ā", "ē", "ī", "ō", "ū", "ă", "ĕ", "ĭ", "ŏ", "ŭ", "å", "e̊"
      "o̊", "ů", "æ", "œ", "ǽ", "y", "ý", "ÿ"
    }
    self.vowelsThatMightBeConsonants = { "i", "u" }
    self.muteConsonantsAndF = { "b", "c", "d", "g", "p", "t", "f" }
    self.liquidConsonants = { "l", "r" }

  -- Text.ts:180
  isVowel: (self, c) -> has self.vowels, c
  -- Text.ts:184
  isVowelThatMightBeConsonant: (self, c) -> has self.vowelsThatMightBeConsonants, c
  -- Text.ts:189
  isVowelActingAsConsonant: (self, substring) ->
    self\isVowelThatMightBeConsonant(js.charat16(substring, 0)) and self\isVowel(js.charat16(substring, 1))
  -- Text.ts:203
  isMuteConsonantOrF: (self, c) -> has self.muteConsonantsAndF, c
  -- Text.ts:212
  isLiquidConsonant: (self, c) -> has self.liquidConsonants, c
  -- Text.ts:221
  isDiphthong: (self, s) -> has self.diphthongs, s
  -- Text.ts:230
  isPossibleDiphthong: (self, s) -> has self.possibleDiphthongs, s

  -- Text.ts:254
  syllabifyWord: (self, word) ->
    syllables = {}
    haveCompleteSyllable = false
    previousWasVowel = false
    workingString = js.to_u16 unicode.lower(word)
    wordUnits = js.to_u16 word
    startSyllable = 0
    wordLength = #workingString

    makeSyllable = (length) ->
      if haveCompleteSyllable
        syllables[#syllables + 1] = sub wordUnits, startSyllable, length
        startSyllable += length
      haveCompleteSyllable = false

    i = 0
    while i < wordLength
      c = js.from_u16 { workingString[i + 1] }
      lookahead = "*"
      haveLookahead = i + 1 < wordLength
      lookahead = js.from_u16 { workingString[i + 2] } if haveLookahead

      cIsVowel = self\isVowel c
      if c == "i"
        if i == 0 and haveLookahead and self\isVowel(lookahead)
          cIsVowel = false
        elseif previousWasVowel and haveLookahead and self\isVowel(lookahead)
          cIsVowel = false

      if c == "-"
        haveCompleteSyllable = true
        previousWasVowel = false
        makeSyllable i - startSyllable
        startSyllable += 1
      elseif cIsVowel
        haveCompleteSyllable = true
        if previousWasVowel and not self\isDiphthong(js.from_u16({ workingString[i], workingString[i + 1] }))
          makeSyllable i - startSyllable
          haveCompleteSyllable = true
        previousWasVowel = true
      elseif haveLookahead
        if (c == "q" and lookahead == "u") or (lookahead == "h" and (c == "c" or c == "p" or c == "t"))
          makeSyllable i - startSyllable
          i += 1
        elseif previousWasVowel and self\isVowel(lookahead)
          makeSyllable i - startSyllable
        elseif self\isMuteConsonantOrF(c) and self\isLiquidConsonant(lookahead)
          makeSyllable i - startSyllable
        elseif haveCompleteSyllable
          makeSyllable i + 1 - startSyllable
        previousWasVowel = false
      i += 1

    if haveCompleteSyllable
      syllables[#syllables + 1] = sub wordUnits, startSyllable
    elseif startSyllable > 0
      syllables[#syllables] = syllables[#syllables] .. sub(wordUnits, startSyllable)
    syllables

  -- Text.ts:356
  findVowelSegment: (self, s, startIndex, ignore) ->
    stringSlice = js.slice16 s, startIndex
    match = R.exec_at self.regexVowel, stringSlice, 0
    isIgnoredMatch = (range) ->
      return false unless match
      (range.index <= match.index and range.endIndex > match.index) or
        (range.index < match.endpos and range.endIndex >= match.endpos)
    inIgnore = nil
    if match and ignore and #ignore > 0
      for range in *ignore
        if isIgnoredMatch range
          inIgnore = range
          break
    while inIgnore
      match = R.exec_at self.regexVowel, stringSlice, match.endpos
      inIgnore = nil
      if match and ignore
        for range in *ignore
          if isIgnoredMatch range
            inIgnore = range
            break
    if match
      index = match.index
      index += js.length16(match[1]) if match[1]
      return { found: true, startIndex: startIndex + index, length: js.length16 match[2] }
    { found: false, startIndex: -1, length: -1 }
}

-- Text.ts:386
Spanish = oop.extend Language, {
  init: (self) ->
    Language.init self, "Spanish"
    self.vowels = { "a", "e", "i", "o", "u", "y", "á", "é", "í", "ó", "ú", "ü" }
    self.weakVowels = { "i", "u", "ü", "y" }
    self.strongVowels = { "a", "e", "o", "á", "é", "í", "ó", "ú" }
    self.diphthongs = {
      "ai", "ei", "oi", "ui", "ia", "ie", "io", "iu", "au", "eu", "ou", "ua"
      "ue", "uo", "ái", "éi", "ói", "úi", "iá", "ié", "ió", "iú", "áu", "éu"
      "óu", "uá", "ué", "uó", "üe", "üi"
    }
    self.uDiphthongExceptions = {
      "gue", "gui", "qua", "que", "qui", "quo", "gué", "guí", "quá", "qué"
      "quí", "quó"
    }

  -- Text.ts:453
  isVowel: (self, c) -> has self.vowels, c
  -- Text.ts:461
  isWeakVowel: (self, c) -> has self.weakVowels, c
  -- Text.ts:469
  isStrongVowel: (self, c) -> has self.strongVowels, c
  -- Text.ts:478
  isDiphthong: (self, s) -> has self.diphthongs, s
  -- Text.ts:482
  createSyllable: (self, text) -> text

  -- Text.ts:510
  syllabifyWord: (self, word) ->
    syllables = {}
    haveCompleteSyllable = false
    previousIsVowel = false
    previousIsStrongVowel = false
    startSyllable = 0
    u = js.to_u16 word
    n = #u

    i = 0
    while i < n
      c = js.from_u16 { u[i + 1] }
      c = unicode.lower c
      if self\isVowel c
        haveCompleteSyllable = true
        cIsStrongVowel = self\isStrongVowel c
        if previousIsVowel
          if cIsStrongVowel
            if previousIsStrongVowel
              syllables[#syllables + 1] = self\createSyllable(sub(u, startSyllable, i - startSyllable))
              startSyllable = i
        previousIsVowel = true
        previousIsStrongVowel = cIsStrongVowel
      else
        if haveCompleteSyllable
          if js.from_u16({ u[i + 1] }) == "-"
            syllables[#syllables + 1] = self\createSyllable(sub(u, startSyllable, i - startSyllable))
            i += 1
            startSyllable = i
          else
            numberOfConsonants = 1
            consonant2 = nil
            j = i + 1
            while j < n
              break if self\isVowel js.from_u16 { u[j + 1] }
              numberOfConsonants += 1
              j += 1
            if numberOfConsonants == 1
              syllables[#syllables + 1] = self\createSyllable(sub(u, startSyllable, i - startSyllable))
              startSyllable = i
            elseif numberOfConsonants == 2
              consonant2 = unicode.lower js.from_u16 { u[i + 2] }
              if consonant2 == "l" or consonant2 == "r" or (c == "c" and consonant2 == "h")
                syllables[#syllables + 1] = self\createSyllable(sub(u, startSyllable, i - startSyllable))
                startSyllable = i
                i += 1
              else
                i += 1
                syllables[#syllables + 1] = self\createSyllable(sub(u, startSyllable, i - startSyllable))
                startSyllable = i
            elseif numberOfConsonants == 3
              consonant2 = unicode.lower js.from_u16 { u[i + 2] }
              if consonant2 == "s"
                i += 2
                syllables[#syllables + 1] = self\createSyllable(sub(u, startSyllable, i - startSyllable))
              else
                i += 1
                syllables[#syllables + 1] = self\createSyllable(sub(u, startSyllable, i - startSyllable))
              startSyllable = i
            elseif numberOfConsonants == 4
              syllables[#syllables + 1] = self\createSyllable(sub(u, startSyllable, i - startSyllable + 2))
              startSyllable = i + 2
              i += 3
          haveCompleteSyllable = false
        previousIsVowel = false
      i += 1

    if haveCompleteSyllable
      syllables[#syllables + 1] = sub u, startSyllable
    elseif startSyllable > 0
      syllables[#syllables] = syllables[#syllables] .. sub(u, startSyllable)
    elseif #syllables == 0
      syllables[#syllables + 1] = self\createSyllable word
    syllables

  -- Text.ts:650
  findVowelSegment: (self, s, startIndex) ->
    workingString = unicode.lower s
    n = js.length16 workingString
    index = startIndex
    while index < n
      if js.charat16(workingString, index) == "u" and index > 0 and
          idx(self.uDiphthongExceptions, js.slice16(workingString, index - 1, index + 2)) >= 0
        index += 1
        continue
      if idx(self.diphthongs, js.slice16(workingString, index, index + 2)) >= 0
        return { found: true, startIndex: index, length: 2 }
      if self\isVowel js.charat16(workingString, index)
        return { found: true, startIndex: index, length: 1 }
      index += 1
    { found: false, startIndex: -1, length: -1 }
}

-- Text.ts:704
makeTrie = (strings, backwards) ->
  backwards = false if backwards == nil
  root = { next: {}, isFinal: false }
  for string in *strings
    chars = js.chars string
    continue if #chars == 0
    if backwards
      rev = {}
      for i = #chars, 1, -1
        rev[#rev + 1] = chars[i]
      chars = rev
    node = root
    for char in *chars
      nxt = node.next[char]
      unless nxt
        nxt = { next: {}, isFinal: false }
        node.next[char] = nxt
      node = nxt
    node.isFinal = true
  root

-- Text.ts:723
ELISION_MARK = "\u{FFFE}"

-- Text.ts:732
VowelRulesLanguage = oop.extend Language, {
  init: (self, name, rules) ->
    Language.init self, name
    self.vowels = {}
    for ch in *js.chars(rules.vowels)
      self.vowels[ch] = true
    self.prefixes = makeTrie rules.prefixes or {}, true
    self.suffixes = makeTrie rules.suffixes or {}, false
    self.secondary = makeTrie rules.secondary or {}, false

  -- Text.ts:790
  isVowel: (self, char) -> char != nil and self.vowels[char] == true

  -- Text.ts:799
  findVowelSegment: (self, s, startIndex, ignore) ->
    ignore = {} if ignore == nil
    chars = {}
    indices = {}
    index = startIndex
    for char in *js.chars(js.slice16(s, startIndex))
      offset = index - startIndex
      range = nil
      for r in *ignore
        if r.index <= offset and offset < r.endIndex
          range = r
          break
      if not range
        chars[#chars + 1] = char
        indices[#indices + 1] = index
      elseif offset == range.index
        chars[#chars + 1] = ELISION_MARK
        indices[#indices + 1] = index
      index += js.length16 char
    indices[#indices + 1] = index

    segment = (start, endpos) ->
      {
        found: true
        startIndex: indices[start + 1]
        length: indices[endpos + 1] - indices[start + 1]
      }

    isInPrefix = (i) ->
      node = self.prefixes
      nxt = nil
      nxt = node.next[chars[i + 1]] if i >= 0 and chars[i + 1] != nil
      while i >= 0 and nxt
        node = nxt
        i -= 1
        nxt = node.next[chars[i + 1]] if i >= 0 and chars[i + 1] != nil
      node.isFinal

    start = -1
    endp = -1
    suffix = nil
    for i = 0, #chars
      char = chars[i + 1]
      if start < 0
        if self\isVowel char
          following = chars[i + 2]
          if (not self\isVowel(following) and following != ELISION_MARK) or not isInPrefix i
            start = i
      elseif not suffix
        if not self\isVowel char
          endp = i
          suffix = self.suffixes.next[char or "\0"] if char != nil
          suffix = nil if char == nil
          return segment(start, endp) unless suffix
      else
        endp = i if suffix.isFinal
        suffix = suffix.next[char or "\0"]
        return segment(start, endp) unless suffix

    start = 0
    while start < #chars
      node = self.secondary
      endp = -1
      i = start
      while true
        break if chars[i + 1] == nil
        nxt = node.next[chars[i + 1]]
        break unless nxt
        node = nxt
        endp = i + 1 if node.isFinal
        i += 1
      return segment(start, endp) if endp >= 0
      start += 1

    { found: false, startIndex: -1, length: -1 }
}

-- Text.ts:751
VowelRulesLanguage.fromVowelFile = (text) ->
  rules = {}
  aliases = {}
  current = nil
  reComment = R.compile [[#[^\n\r]*]], "g"
  statements = R.split (R.compile [[;]], ""), (R.replace reComment, text, "")
  reStatement = R.compile [[^\s*(\w+)([\s\S]*)$]], ""
  reName = R.compile "\\[([^\\]]+)\\]", "g"
  reSplit = R.compile [[[\s,]+]], ""
  for statement in *statements
    match = R.exec_at reStatement, statement, 0
    continue unless match
    keyword = match[1]
    rest = match[2]
    names = {}
    for m in *R.exec_all(reName, rest)
      names[#names + 1] = m[1]
    strings = {}
    for part in *R.split(reSplit, rest)
      strings[#strings + 1] = part if part != ""
    if keyword == "language" and #names > 0
      current = rules[names[1]]
      unless current
        current = { vowels: "", prefixes: {}, suffixes: {}, secondary: {} }
        rules[names[1]] = current
    elseif keyword == "alias" and #names == 2
      aliases[names[1]] = names[2]
    elseif current and keyword == "vowel"
      for s in *strings
        current.vowels = current.vowels .. s
    elseif current and (keyword == "prefix" or keyword == "suffix")
      target = if keyword == "prefix" then current.prefixes else current.suffixes
      for s in *strings
        target[#target + 1] = s
    elseif current and keyword == "secondary"
      for s in *strings
        current.secondary[#current.secondary + 1] = s
  languages = {}
  for name, rule in pairs rules
    languages[name] = VowelRulesLanguage.new name, rule
  for alias, target in pairs aliases
    name = target
    i = 0
    while i < 10 and not languages[name] and aliases[name]
      name = aliases[name]
      i += 1
    if languages[name] and not languages[alias]
      languages[alias] = languages[name]
  languages

-- Text.ts:877
ChurchSlavonic = oop.extend VowelRulesLanguage, {
  init: (self) ->
    VowelRulesLanguage.init self, "Church Slavonic", {
      vowels: "aàáâąAÀÁÂĄeèéêëěęEÈÉÊËĚĘiìíîIÌÍÎoòóôOÒÓÔuùúûůUÙÚÛŮyỳýYỲÝæǽÆǼœŒ"
      secondary: { "l", "L", "ĺ", "Ĺ", "r", "R", "ŕ", "Ŕ", "m", "M" }
    }
}

-- Text.ts:888
Hungarian = oop.extend VowelRulesLanguage, {
  init: (self) ->
    VowelRulesLanguage.init self, "Hungarian", {
      vowels: "aáAÁéeëÉEËiíIÍoóöőOÓÖŐuúüűUÚÜŰ"
    }
}

-- Text.ts:896
language = {
  english: English.new!
  latin: Latin.new!
  spanish: Spanish.new!
  churchSlavonic: ChurchSlavonic.new!
  hungarian: Hungarian.new!
}

return {
  :Language, :English, :Latin, :Spanish, :VowelRulesLanguage
  :ChurchSlavonic, :Hungarian, :language, :makeTrie, :ELISION_MARK
}
