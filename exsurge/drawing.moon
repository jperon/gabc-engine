-- Port of Exsurge.Drawing.ts (40a2f01).  Line comments give the TS line.
--
-- Only the fragment (SVG string) output is ported: the DOM and canvas
-- strategies are out of scope (see docs/agents/port.md).  Attributes are kept
-- as ordered {key, value} pairs so the serialized attribute order is exactly
-- the TS object insertion order.

js = require "exsurge.js"
R = require "exsurge.regex"
oop = require "exsurge.oop"
core = require "exsurge.core"
{ :getCssForProperties, :Point, :Rect } = core
Glyphs = require "exsurge.glyphs"
glyphfuncs = require "exsurge.glyphfuncs"
porrectusSwash = glyphfuncs.porrectusSwash
porrectusSwashWidth = glyphfuncs.porrectusSwashWidth
tex = require "exsurge.texlengths"
Dimensions = require "exsurge.dimensions"
addaccent = require "exsurge.addaccent"
addAccent = addaccent.addAccent
gabcEscapes = require "exsurge.gabcescapes"
restoreEscapes = gabcEscapes.restoreEscapes
unescapeText = gabcEscapes.unescapeText
greextraGlyphs = require "exsurge.greextraglyphs"
ledgerLines = require "exsurge.ledgerlines"
textmod = require "exsurge.text"
unicode = require "exsurge.unicode"
nabc = require "exsurge.nabc"
stemQueue = ledgerLines.stemQueue
makeLig = require "exsurge.makeligature"
makeLigature = makeLig.makeLigature
rubrics = require "exsurge.rubrics"
latin = require "gabc_latin"

-- forward references to classes and helpers defined later in this module
D = {}
D.defaultLanguage = textmod.language.latin

-- Paroles : plage par défaut de la condensation horizontale. Les deux sens
-- sont permis (la borne haute dépasse 1 : dilatation) ; une valeur explicite
-- `{ min, max }` de setLyricWidthScale peut l'élargir.
LYRIC_WIDTH_MIN = 0.9
LYRIC_WIDTH_MAX = 1.1

-- Exsurge.Drawing.ts:129
canAccessDOM = false

-- Exsurge.Drawing.ts:133
textStyleVersion = 0

-- Propriété d'un span : dictionnaire (table Lua) ou liste ordonnée {clé, valeur}
-- telle que la renvoie TextSpan\mergedProperties. La mesure doit voir le gras
-- et l'italique pour choisir le même dessin que la gravure.
property_of = (properties, key) ->
  value = properties[key]
  return value if value != nil
  for pair in *properties
    return pair[2] if pair[1] == key
  nil

-- Dessin (Regular/Italic/Bold/BoldItalic) demandé par les propriétés d'un span.
font_face = (properties) ->
  properties = {} if properties == nil
  italic = if property_of(properties, "font-style") == "italic" then "Italic" else ""
  bold = if property_of(properties, "font-weight") == "bold" then "Bold" else ""
  if italic != "" or bold != "" then bold .. italic else "Regular"

-- Exsurge.Drawing.ts:117
getFontFilenameForProperties = (properties, url) ->
  url = "{}" if url == nil
  js.replace_literal url, "{}", font_face(properties), false

-- Exsurge.Drawing.ts:182
MarkingPositionHint = { Default: 0, Above: 1, Below: 2 }

-- Exsurge.Drawing.ts:260: TextTypes, in their definition order.
textTypeOrder = { "supertitle", "title", "subtitle", "leftRight", "annotation", "dropCap", "al", "choralSign", "lyric", "translation" }

-- Annotation au-dessus de la lettrine : corps proportionnel à la portée,
-- indépendant de la taille du texte (textscale). Dans le Graduale Romanum
-- 1961, la hauteur de x de l'annotation vaut 0,69 fois l'espacement entre
-- deux lignes de portée (voir docs/agents/annotation.md) ; staffInterval est
-- le demi-espacement, d'où 2,93 = 0,69 × 2 / 0,47 (hauteur de x 0,47 em de la
-- police de texte par défaut). annotationScale (défaut 1) multiplie.
annotationStaffRatio = 2.93

-- Exsurge.Drawing.ts:260
textTypeDefinitions = {
  supertitle: {
    display: "Supertitle"
    defaultSize: (size) -> (size * 7) / 6
    containedInScore: (score) -> score.titles\hasSupertitle!
    getFromScore: (score) -> score.titles.supertitle
  }
  title: {
    display: "Title"
    defaultSize: (size) -> (size * 3) / 2
    containedInScore: (score) -> score.titles\hasTitle!
    getFromScore: (score) -> score.titles.title
  }
  subtitle: {
    display: "Subtitle"
    defaultSize: (size) -> size
    containedInScore: (score) -> score.titles\hasSubtitle!
    getFromScore: (score) -> score.titles.subtitle
  }
  leftRight: {
    display: "Left / Right Text"
    cssClass: "textLeftRight"
    defaultSize: (size) -> size * 0.9
    containedInScore: (score) -> score.titles\hasTextLeft! or score.titles\hasTextRight!
    getFromScore: (score, elem) -> score.titles[elem.extraClass]
    getFromSvgElem: (score, elem) -> score.titles[if elem.classList\contains("textRight") then "textRight" else "textLeft"]
  }
  annotation: {
    display: "Annotation"
    -- Proportionnelle à la portée (staffsize), pas au corps des paroles :
    -- voir annotationStaffRatio.
    size: (ctxt) -> (ctxt.staffInterval or 0/0) * annotationStaffRatio * (ctxt.annotationScale or 1)
    containedInScore: (score) -> js.truthy score.annotation
    getFromScore: (score, elem) ->
      elementIndex = if elem and elem.elementIndex != nil then elem.elementIndex else 0
      score.annotation and (if score.annotation.annotations then score.annotation.annotations[elementIndex + 1] else score.annotation)
    getFromSvgElem: (score, elem) -> error "DOM non porté"
  }
  dropCap: {
    display: "Drop Cap"
    defaultSize: (size, self) -> size * self.dimensions.dropcapscale
    containedInScore: (score) -> js.truthy score.dropCap
    getFromScore: (score) -> score.dropCap
  }
  al: {
    display: "Above Staff"
    cssClass: "aboveLinesText"
    defaultSize: (size) -> size
    containedInScore: (score) -> score.hasAboveLinesText
    getFromScore: (score, elem) ->
      score.notations[elem.notation.notationIndex + 1].alText[elem.alIndex + 1]
    getFromSvgElem: (score, elem) ->
      D.getNeumeFromSvgElem(score, elem).alText[tonumber(elem.getAttribute("al-index") or 0) + 1]
  }
  choralSign: {
    display: "Choral Sign"
    size: (ctxt) -> (ctxt.staffInterval or 0 / 0) * 1.5
    containedInScore: (score) -> false
    getFromScore: (score, elem) -> score.notes[elem.note.elementIndex + 1].choralSign
  }
  lyric: {
    display: "Lyric"
    defaultSize: (size) -> size * 0.9
    containedInScore: (score) -> score.hasLyrics
    getFromScore: (score, elem) -> score.notations[elem.notation.notationIndex + 1].lyrics[elem.lyricIndex + 1]
    getFromSvgElem: (score, elem) ->
      D.getNeumeFromSvgElem(score, elem).lyrics[tonumber(elem.getAttribute("lyric-index") or 0) + 1]
  }
  translation: {
    display: "Translation"
    defaultSize: (size) -> size * 0.75
    containedInScore: (score) -> score.hasTranslations
    getFromScore: (score, elem) -> score.notations[elem.notation.notationIndex + 1].translationText[elem.translationIndex + 1]
    getFromSvgElem: (score, elem) ->
      D.getNeumeFromSvgElem(score, elem).translationText[tonumber(elem.getAttribute("translation-index") or 0) + 1]
  }
}

-- Exsurge.Drawing.ts:362
TextTypes = textTypeDefinitions

TextTypesByClass = {}
for key in *textTypeOrder
  entry = TextTypes[key]
  entry.cssClass = entry.cssClass or key
  entry.key = key
  TextTypesByClass[entry.cssClass] = entry

-- Exsurge.Drawing.ts:377
cssIdentifier = (s) ->
  re1 = R.compile "[^\\w\\-\\u0080-\\uffff]", "g"
  re2 = R.compile "^(-?)(\\d)", ""
  s = R.replace re1, s, (m) ->
    c = m.text
    if c < " " or c == "\x7f"
      "\\" .. string.format("%x", c\byte!) .. " "
    else
      "\\" .. c
  R.replace re2, s, (m) -> m[1] .. "\\3" .. m[2] .. " "

-- Exsurge.Drawing.ts:394
texLength = (length) -> tex.texLengthToStaffIntervals length

-- Exsurge.Drawing.ts:400
NabcDimensions = {
  pointsPerStaffInterval: 1 / texLength("1pt")
  interElementSpace: texLength("0.06927cm")
  largerSpace: texLength("0.10938cm")
  aboveLinesRaise: texLength("0.17351cm")
  aboveLinesHeight: texLength("0.3cm")
  belowLinesHeight: texLength("0.6cm")
  aboveThreshold: 4
  belowThreshold: 1
}

-- Exsurge.Drawing.ts:422
DefaultTrailingSpace = setmetatable { isDefault: true }, {
  __call: (self, ctxt) -> ctxt.staffInterval * ctxt.dimensions.intersyllablespacenotes
}

-- Exsurge.Drawing.ts:433: each name is its own value
glyphNames = {
  "None", "Linea", "AcuteAccent", "GraveAccent", "Circle", "Semicircle"
  "ReversedSemicircle", "Stropha", "StrophaLiquescent", "BeginningAscLiquescent"
  "BeginningDesLiquescent", "CustosDescLong", "CustosDescShort", "CustosLong"
  "CustosShort", "DoClef", "FaClef", "TrebleClef", "TrebleClefSmall"
  "ChiRhoClef", "ChiRhoClefSans", "Flat", "Mora", "Natural", "OriscusAsc"
  "OriscusDes", "OriscusLiquescent", "PodatusLower", "PodatusUpper"
  "PodatusLowerShort", "PodatusUpperShort", "Porrectus1", "Porrectus2"
  "Porrectus3", "Porrectus4", "Porrectus5", "PunctumCavum", "PunctumQuadratum"
  "PunctumQuadratumLiquescent", "PunctumQuadratumAscLiquescent"
  "PunctumQuadratumDesLiquescent", "PunctumInclinatum"
  "PunctumInclinatumAscendens", "PunctumInclinatumDescendens"
  "PunctumInclinatumAuctus", "PunctumInclinatumLiquescent", "Quilisma", "Sharp"
  "TerminatingAscLiquescent", "TerminatingDesLiquescent", "VerticalEpisemaAbove"
  "VerticalEpisemaBelow", "VirgaLong", "VirgaShort", "Virgula"
  "OpenParenthesis", "CloseParenthesis", "UpperBrace"
  "OriscusAscCavum", "OriscusDesCavum", "OriscusLiquescentCavum"
  "PodatusLowerCavum", "PodatusUpperCavum", "PodatusLowerShortCavum"
  "PodatusUpperShortCavum", "Porrectus1Cavum", "Porrectus2Cavum"
  "Porrectus3Cavum", "Porrectus4Cavum", "Porrectus5Cavum"
  "PunctumQuadratumLiquescentCavum", "PunctumQuadratumAscLiquescentCavum"
  "PunctumQuadratumDesLiquescentCavum", "PunctumInclinatumCavum"
  "PunctumInclinatumAscendensCavum", "PunctumInclinatumDescendensCavum"
  "PunctumInclinatumAuctusCavum", "PunctumInclinatumLiquescentCavum"
  "QuilismaCavum", "StrophaCavum", "StrophaLiquescentCavum"
  "TerminatingAscLiquescentCavum", "TerminatingDesLiquescentCavum"
}
GlyphCode = {}
for name in *glyphNames
  GlyphCode[name] = name

-- Exsurge.Drawing.ts:544
porrectusGlyphCode = (interval, hollow) ->
  hollow = false if hollow == nil
  "Porrectus" .. js.numstr(js.jsround(interval * 1000) / 1000) .. (if hollow then "Cavum" else "")

-- Exsurge.Drawing.ts:550
porrectusGlyphs = {}

-- Exsurge.Drawing.ts:555
porrectusGlyph = (glyphId, interval, glyphMultiplier, hollow) ->
  glyph = Glyphs[glyphId]
  return glyph if glyph
  glyph = porrectusGlyphs[glyphId]
  return glyph if glyph
  glyph = porrectusSwash (100 * interval) / glyphMultiplier, porrectusSwashWidth(interval), hollow
  porrectusGlyphs[glyphId] = glyph
  glyph

-- Exsurge.Drawing.ts:568
CavumGlyphCode = {
  BeginningAscLiquescent: "PunctumQuadratumAscLiquescentCavum"
  BeginningDesLiquescent: "PunctumQuadratumDesLiquescentCavum"
  OriscusAsc: "OriscusAscCavum"
  OriscusDes: "OriscusDesCavum"
  OriscusLiquescent: "OriscusLiquescentCavum"
  PodatusLower: "PodatusLowerCavum"
  PodatusUpper: "PodatusUpperCavum"
  PodatusLowerShort: "PodatusLowerShortCavum"
  PodatusUpperShort: "PodatusUpperShortCavum"
  Porrectus1: "Porrectus1Cavum"
  Porrectus2: "Porrectus2Cavum"
  Porrectus3: "Porrectus3Cavum"
  Porrectus4: "Porrectus4Cavum"
  Porrectus5: "Porrectus5Cavum"
  PunctumQuadratum: "PunctumCavum"
  PunctumQuadratumLiquescent: "PunctumQuadratumLiquescentCavum"
  PunctumQuadratumAscLiquescent: "PunctumQuadratumAscLiquescentCavum"
  PunctumQuadratumDesLiquescent: "PunctumQuadratumDesLiquescentCavum"
  PunctumInclinatum: "PunctumInclinatumCavum"
  PunctumInclinatumAscendens: "PunctumInclinatumAscendensCavum"
  PunctumInclinatumDescendens: "PunctumInclinatumDescendensCavum"
  PunctumInclinatumAuctus: "PunctumInclinatumAuctusCavum"
  PunctumInclinatumLiquescent: "PunctumInclinatumLiquescentCavum"
  Quilisma: "QuilismaCavum"
  Stropha: "StrophaCavum"
  StrophaLiquescent: "StrophaLiquescentCavum"
  TerminatingAscLiquescent: "TerminatingAscLiquescentCavum"
  TerminatingDesLiquescent: "TerminatingDesLiquescentCavum"
}

-- Exsurge.Drawing.ts:604
InclinatumGlyphTurn = {
  PunctumInclinatum: 0
  PunctumInclinatumAscendens: 1
  PunctumInclinatumDescendens: -1
  PunctumInclinatumAuctus: 0
  PunctumInclinatumCavum: 0
  PunctumInclinatumAscendensCavum: 1
  PunctumInclinatumDescendensCavum: -1
  PunctumInclinatumAuctusCavum: 0
}

-- Exsurge.Drawing.ts:643
subsForAttributeValues = {}
subsForAttributeValues["&"] = "&amp;"
subsForAttributeValues["<"] = "&lt;"
subsForAttributeValues['"'] = "&quot;"
escapeAttributeValue = (value) ->
  if not js.includes16(value, "&") and not js.includes16(value, "<") and not js.includes16(value, '"')
    value
  else
    re = R.compile [==[[&<"]==], "g"
    R.replace re, value, (m) -> subsForAttributeValues[m.text]

-- Ordered attribute lists: alternating key, value arguments; nil values are
-- left out at serialization, as undefined is in the TS.
A = (...) ->
  t = {}
  i = 1
  while i <= select "#", ...
    t[#t + 1] = { select(i, ...), select(i + 1, ...) }
    i += 2
  t

put = (attrs, key, val) ->
  for entry in *attrs
    if entry[1] == key
      entry[2] = val
      return attrs
  attrs[#attrs + 1] = { key, val }
  attrs

-- Exsurge.Drawing.ts:662 (only the string output is ported)
QuickSvg = {
  ns: "http://www.w3.org/2000/svg"
  xmlns: "http://www.w3.org/2000/xmlns/"
  xlink: "http://www.w3.org/1999/xlink"
}

QuickSvg.hasDOMAccess = -> canAccessDOM

-- Exsurge.Drawing.ts:845
QuickSvg.createFragment = (name, attributes, child) ->
  child = "" if child == nil
  fragment = "<" .. name .. " "
  for entry in *(attributes or {})
    attr = entry[1]
    value = entry[2]
    continue if value == nil
    shown = if type(value) == "string" then escapeAttributeValue(value) else js.jsstring(value)
    fragment = fragment .. attr .. '="' .. shown .. '" '
  fragment .. ">" .. child .. "</" .. name .. ">"

-- Exsurge.Drawing.ts:748
QuickSvg.svgFragmentForGlyph = (glyph, negativeFillColor) ->
  negativeFillColor = "#fff" if negativeFillColor == nil
  src = {}
  for path in *glyph.paths
    hasData = js.truthy path.data
    attrs = A "d", (if hasData then path.data else nil), "fill", (if path.type == "negative" then negativeFillColor else nil)
    src[#src + 1] = QuickSvg.createFragment (if hasData then "path" else "g"), attrs
  table.concat src

-- Exsurge.Drawing.ts:911
joinFragments = (fragments) ->
  joined = ""
  for f in *fragments
    joined = joined .. f
  joined

-- Exsurge.Drawing.ts:936 (fragment only)
SvgOutputs = {
  fragment: {
    method: "createSvgFragment"
    element: (name, attributes, children) ->
      put attributes, "key", nil
      put attributes, "source", nil
      QuickSvg.createFragment name, attributes, children and joinFragments(children)
  }
}

-- Exsurge.Drawing.ts:956
TextMeasuringStrategy = { Svg: 0, Canvas: 1, OpenTypeJS: 2 }

-- Exsurge.Drawing.ts:1054
LyricTieSpecials = { space: nil, undertie: "ut", overtie: "ot", doubletie: "dt" }

-- Exsurge.Drawing.ts:1071
ChantContext = oop.extend nil, {
  init: (self, textMeasuringStrategy) ->
    if textMeasuringStrategy == nil
      textMeasuringStrategy = if QuickSvg.hasDOMAccess! then TextMeasuringStrategy.Canvas else TextMeasuringStrategy.OpenTypeJS
    self.fontDictionary = nil
    self.textMetricsCache = {}
    self.textMetricsCacheSize = 0
    self.fontLoadGeneration = 0
    self.staffLineCount = 4
    self.textMeasuringStrategy = textMeasuringStrategy
    self.getFontFilenameForProperties = getFontFilenameForProperties
    self.defs = {}
    self.defOrder = {}
    self.makeDefs = {}
    -- Dimensions nommées (voir exsurge/dimensions.moon) : les valeurs par
    -- défaut reproduisent exactement les constantes historiques.
    self.dimensions = Dimensions.defaults!

    self.textStyles = {}
    self.textColor = "#000"
    -- Couleur de l'annotation au-dessus de la lettrine quand elle suit les
    -- lignes de portée ; nil garde le noir du style de texte.
    self.annotationColor = nil
    self\setFont "'Palatino Linotype', 'Book Antiqua', Palatino, serif", 16

    self.rubricColor = "#d00"
    self.specialCharProperties = A "font-family", "'Exsurge Characters'", "fill", self.rubricColor, "class", "rubric"
    self.textBeforeSpecialChar = ""
    self.textAfterSpecialChar = "."
    self.specialCharMap = {}
    self.specialCharMap["℣"] = "v"
    self.specialCharMap["℟"] = "r"
    self.specialCharMap["+"] = "+"
    self.specialCharMap["*"] = "*"
    self.specials = {
      ot: "⁀", ut: "‿", dt: "⁀‿"
    }
    self.specials["*"] = "*"
    self.specials["+"] = "†"
    self.specials["-"] = ""
    self.specials["\\"] = "\\"
    self.specials["&"] = "&"
    self.specials["#"] = "#"
    self.specials["_"] = "_"
    self.specials["%"] = "%"
    self.plusProperties = {}
    -- L'astérisque de chœur est un caractère de la police du texte : petit et
    -- en exposant par nature. Gregorio le dessine à la taille des minuscules
    -- et posé sur leur hauteur x ; 150 % et un dy de 0,22 em (de la taille
    -- agrandie) donnent ce rendu, quelle que soit la taille de base.
    self.asteriskProperties = A "font-size", "150%", "dy", "0.22em"
    self.specialCharText = (char) -> self.specialCharMap[char] or char

    self.fontStyleDictionary = {
      b: A "font-weight", "bold"
      i: A "font-style", "italic"
      u: A "text-decoration", "underline"
      ul: A "text-decoration", "underline"
      c: A "fill", self.rubricColor, "class", "rubric"
      sc: A "font-variant", "small-caps"
      tt: A "font-family", "monospace"
      v: A!
      e: A "font-style", "italic", "font-size", "90%"
    }
    self.markupSymbolDictionary = {}
    self.markupSymbolDictionary["*"] = "b"
    self.markupSymbolDictionary["_"] = "i"
    self.markupSymbolDictionary["^"] = "c"
    self.markupSymbolDictionary["%"] = "sc"

    self.textStyles.al.prefix = "<i>"
    self.textStyles.translation.prefix = "<i>"
    self.textStyles.dropCap.padding = self.dimensions.afterinitialshift
    self.textStyles.annotation.padding = self.dimensions.annotationpadding
    self.textStyles.annotation.separation = self.dimensions.annotationseparation

    self.minLedgerSeparation = 0
    self.ledgerLineHeuristic = true
    self.minSpaceAboveStaff = self.dimensions.spaceabovelines
    self.minSpaceBelowStaff = self.dimensions.spacelinestext
    self.spaceBetweenSystems = self.dimensions.spacebetweensystems

    self.glyphPunctumWidth = Glyphs.PunctumQuadratum.bounds.width
    self.glyphPunctumHeight = Glyphs.PunctumQuadratum.bounds.height
    self.inclinatumLeaning = true
    self.maxExtraSpaceInStaffIntervals = self.dimensions.maxextraspace
    self.activeClef = nil

    self.neumeLineColor = "#000"
    self.staffLineColor = "#000"
    self.dividerLineColor = "#000"
    self.negativeFillColor = "#fff"

    self.clefVisibility = "visible"
    self.modeNumberSystem = "roman-majuscule"
    self.dropCapLines = 1
    self.dropCapPosition = "lastbaseline"
    self.dropCapAnchor = "baseline"
    -- Lettrine image : échelle et décalages du dessin (voir DropCapImage),
    -- posés par applyOptions. La boîte de mise en page ne les suit pas.
    self.dropCapImageScale = 1
    self.dropCapImageX = nil
    self.dropCapImageY = nil
    -- Résultat de la dernière mise en page (lu par gabc_engine après le
    -- rendu) : géométrie de l'image dessinée, centre et débordement à gauche.
    -- Un contexte neuf par rendu les remet à zéro.
    self.dropcapGeometry = nil
    self.dropcapCenter = nil
    self.leftOverflow = 0

    self.defaultLanguage = D.defaultLanguage
    self.lyricCentering = "vowel"
    -- Paroles : condensation horizontale des glyphes (0,95–1,05) et
    -- interlettrage en fraction du corps (±0,02). La hauteur et le corps ne
    -- changent pas. Voir docs/agents/lyric-width.md.
    self.lyricWidthScale = 1
    self.lyricLetterSpacing = 0
    -- Annotation au-dessus de la lettrine : facteur de taille de police
    -- (défaut 1). Le centrage et le placement ne changent pas.
    self.annotationScale = 1
    self.italicMeansElision = true
    self.lyricTie = "space"
    self.repeatVerseNumbers = true
    self.firstWordStyle = {}
    self.firstSyllableStyle = {}
    self.firstSyllableInitialStyle = {}
    self.translationCentering = "left"
    self.defaultProtrusionFactor = 1

    self.pixelRatio = 1.0

    self.syllableConnector = "-"
    self.fontLoadTimeout = 3000
    self.scaleDefs = true
    self\setGlyphScaling 1.0 / 16.0

    self.interSyllabicMultiplier = 2.5
    self.accidentalSpaceMultiplier = 2
    self.interVerbalMultiplier = 1
    -- Espaces neumatiques explicites, en multiples d'intraNeumeSpacing (demi-
    -- interligne à interglyphspace 0,5) : « / » vaut une unité, « // » le
    -- double, « /0 » la moitié. Le blanc n'est pas ici : il vaut une note
    -- entière, la largeur d'un punctum (NeumeSpace, gabc.moon). « ! » devant
    -- un espace ne change pas sa largeur, il le rend seulement insécable
    -- (chantline.moon). Ces largeurs restent celles d'exsurge amont : la mise
    -- en page les protège de la compression (chantline.moon,
    -- minimumSpaceBetween) sans les élargir. Voir docs/agents/linebreaking.md.
    self.neumeSpaceMultipliers = { ["/0"]: 0.5, ["/!"]: 1, ["/"]: 1, ["//"]: 2 }

    self.drawGuides = false
    self.drawDebuggingBounds = true
    self.activeNotations = nil
    self.currNotationIndex = -1
    self.minSyllablesLastLine = 0
    self.minNotesLastLine = 0
    self.condensingTolerance = self.dimensions.condensingtolerance
    self.eolCustos = "auto"
    self.lineBreaking = "greedy"
    self.barBreakPreference = 1
    -- Glouton : refuser une coupure qui laisse la ligne étirée au-delà du
    -- plafond staffInterval × maxextraspace, en remontant à une coupure
    -- antérieure (si aucune ne convient, garder la coupure historique).
    -- Voir docs/agents/linebreaking.md.
    self.greedyStretchLimit = true
    -- Veuve finale : le dernier système réduit à un reliquat (une note, un mot
    -- bref) est ramené sur le précédent par compression, ou rééquilibré.
    -- Voir exsurge/chant.moon et docs/agents/linebreaking.md.
    self.avoidFinalWidow = true
    self.widowNeumes = 1
    self.widowWidth = 0.15
    self.widowMaxCompression = 0.5
    -- Justification entre syllabes (voir docs/agents/linebreaking.md) : tous
    -- les écarts entre deux syllabes, y compris à l'intérieur d'un mot, et
    -- les espaces autour des barres sont élastiques ; l'espace est réparti
    -- intégralement sur ces points. Désactivé par défaut : rendu d'exsurge
    -- amont à l'identique. À éviter en mode « optimal », où ces points
    -- entreraient dans les démérrites et changeraient les coupures.
    self.justifyBetweenSyllables = false
    -- Césure à l'intérieur d'une syllabe GABC (option opt-in, défaut false) :
    -- la partie coupée termine la ligne précédente sans note, suivie du tiret ;
    -- le neume reste avec la dernière partie du mot. Voir
    -- docs/agents/linebreaking.md et docs/agents/cesure-intra-syllabe.md.
    self.hyphenateWithinSyllables = false
    -- Tirets de syllabe : par défaut exsurge supprime le connecteur quand
    -- les deux syllabes se touchent ; l'option force le tiret (et l'espace
    -- qu'il occupe), comme Gregorio.
    self.alwaysDrawConnector = false
    -- Seuil du tiret, en multiple de sa largeur naturelle (hyphenWidth) :
    -- en dessous, le tiret ne tient pas et n'est pas dessiné ; les paroles se
    -- rapprochent, le mot se lit d'un bloc. 1 = règle du Graduale Romanum de
    -- 1961 (tiret dessiné dès qu'il a la place, jamais comprimé à rien).
    self.hyphenThreshold = 1
    -- Espace en tête d'un tspan : par défaut il reste dans le texte (les
    -- rendeurs SVG le suppriment) ; l'option le remplace par une abscisse.
    self.explicitSpanSpaces = false
    self.unisonBreakBehavior = "unbreakable"
    self.unbreakableSyllableNotes = 6
    self.unbreakableInitialNotes = 4
    self.unbreakableFinalNotes = 4
    self.finalHyphenDemerits = 0
    self.autoColor = true
    -- Rubriques implicites (« Ps. », « T. P. », « ij. »…) : colorées comme
    -- <c> à la gravure, sans réécriture du GABC. Voir docs/agents/rubrics.md.
    self.rubric_italics = true
    self.useExtraTextOnly = true
    self.noteIdPrefix = "note-"
    self.defIdPrefix = ""
    self.nabcLines = 0
    self.lyricLines = 0
    self.nabcFonts = {}
    self.nabcSize = 8 / NabcDimensions.pointsPerStaffInterval
    self.nabcAlignment = "full"
    self.nabcVisibility = { "visible", "visible" }

    self\insertFontsInDoc!
    self\setMergeAnnotationWithTextLeft true

  -- Exsurge.Drawing.ts:1695
  convertStaffPositionToSymmetric: (self, staffPosition) -> staffPosition - self.staffLineCount
  -- Exsurge.Drawing.ts:1699
  convertSymmetricStaffPosition: (self, staffPositionSymmetric) -> staffPositionSymmetric + self.staffLineCount

  -- Exsurge.Drawing.ts:1709
  getFontForProperties: (self, properties, fontFamily) ->
    properties = {} if properties == nil
    return nil unless self.fontDictionary
    keyWithFontFamily = self.getFontFilenameForProperties properties, fontFamily
    font = self.fontDictionary[keyWithFontFamily] or self.fontDictionary[fontFamily]
    -- Famille sans « {} » (la famille générique « serif » de la police par
    -- défaut) : le dessin du style est rangé sous son nom de variante.
    font or= self.fontDictionary[font_face properties]
    font or self.fontDictionary.Regular

  -- Exsurge.Drawing.ts:1729
  setFont: (self, font, size, baseStyle, fontDictionary) ->
    size = 16 if size == nil
    self.baseTextSize = size
    baseStyle = {} if baseStyle == nil
    for key in *textTypeOrder
      textType = TextTypes[key]
      textStyle = self.textStyles[key]
      unless textStyle
        textStyle = {}
        self.textStyles[key] = textStyle
      if textType.defaultSize
        textStyle.size = textType.defaultSize size, self
      else
        textStyle.size = textType.size self
      textStyle.font = font
      textStyle.color = self.textColor or "#000"
    self.dropCapSizeAtFont = self.textStyles.dropCap and self.textStyles.dropCap.size
    self.setFontDropCapStyle = self.textStyles.dropCap
    self.dropCapSizeManuallySet = false
    self.baseTextStyle = baseStyle
    if fontDictionary
      self.textMeasuringStrategy = TextMeasuringStrategy.OpenTypeJS
      self.fontDictionary = fontDictionary
    self\clearTextCache!

  -- Exsurge.Drawing.ts:1769
  hasDefaultDropCapSize: (self) -> not self.dropCapSizeManuallySet

  -- Exsurge.Drawing.ts:1773
  setRubricColor: (self, color) ->
    self.rubricColor = color
    put self.specialCharProperties, "fill", color
    put self.fontStyleDictionary.c, "fill", color
    self\clearTextCache!

  -- Aligne les accents rouges sur la couleur des lignes de portée : rubriques
  -- <c> (et caractères spéciaux), astérisques de chœur, annotation du mode.
  -- Une seule source, la couleur passée par render_svg.
  setAccentColor: (self, color) ->
    self\setRubricColor color
    put self.asteriskProperties, "fill", color
    self.annotationColor = color

  -- Exsurge.Drawing.ts:1792
  clearTextCache: (self) ->
    self.textMetricsCache = {}
    self.textMetricsCacheSize = 0
    self.fontLoadGeneration = 0
    textStyleVersion += 1

  -- Exsurge.Drawing.ts:1808
  noticeFontChanges: (self) -> nil

  -- Exsurge.Drawing.ts:1816
  getTextMetricsCache: (self, measurer) ->
    if self.textMetricsCacheSize >= 20000
      self\clearTextCache!
    cache = self.textMetricsCache[measurer]
    unless cache
      cache = {}
      self.textMetricsCache[measurer] = cache
    cache

  -- Exsurge.Drawing.ts:1830
  cacheTextMetrics: (self, cache, key, metrics) ->
    cache[key] = metrics
    self.textMetricsCacheSize += 1
    metrics

  -- Exsurge.Drawing.ts:1883
  layoutFontkitText: (self, font, text, smallCaps) ->
    cache = self\getTextMetricsCache font
    key = (if smallCaps then "c" else "-") .. text
    metrics = cache[key]
    unless metrics
      features = { liga: true }
      features.smcp = true if smallCaps
      run = font.layout text, features
      metrics = self\cacheTextMetrics cache, key, { advanceWidth: run.advanceWidth, bbox: run.bbox }
    metrics

  -- Exsurge.Drawing.ts:1911
  measureOpenTypeText: (self, font, text, fontSize, smallCaps) ->
    cache = self\getTextMetricsCache font
    key = js.numstr(fontSize) .. "," .. (if smallCaps then "c" else "-") .. "," .. text
    metrics = cache[key]
    unless metrics
      options = { features: { liga: true } }
      options.features.smcp = true if smallCaps
      path = font.getPath text, 0, 0, fontSize, options
      metrics = self\cacheTextMetrics cache, key, {
        bbox: path\getBoundingBox!
        advanceWidth: font.getAdvanceWidth text, fontSize, options
      }
    metrics

  -- Exsurge.Drawing.ts:1928
  setMergeAnnotationWithTextLeft: (self, merge) ->
    self.mergeAnnotationWithTextLeft = if merge then D.mergeAnnotationWithTextLeft else nil

  -- Exsurge.Drawing.ts:1932
  setScaleDefs: (self, scaleDefs) ->
    scaleDefs = js.truthy scaleDefs
    if self.scaleDefs != scaleDefs
      self.scaleDefs = scaleDefs
      self\setGlyphScaling self.glyphScaling

  -- Exsurge.Drawing.ts:1945
  getSvgClass: (self) ->
    "Exsurge ChantScore" .. (if self.defIdPrefix != "" then " " .. self.defIdPrefix .. "ChantScore" else "")

  -- Exsurge.Drawing.ts:1949
  createStyleCss: (self) ->
    style = {}
    svgSelector = if self.defIdPrefix != "" then "svg.Exsurge." .. cssIdentifier(self.defIdPrefix .. "ChantScore") else "svg.Exsurge"
    for key in *textTypeOrder
      textType = TextTypes[key]
      cssClass = textType.cssClass
      textStyle = self.textStyles[key]
      color, font, size = textStyle.color, textStyle.font, textStyle.size
      size = textType.size self if textType.size
      style[#style + 1] = "#{svgSelector} .#{cssClass}{fill:#{color};font-family:#{font};font-size:#{js.numstr(size)}px;font-kerning:normal}"
    table.concat style

  -- Exsurge.Drawing.ts:1987 (DOM only)
  createStyleNode: (self) -> error "DOM non porté"
  -- Exsurge.Drawing.ts:1993 (DOM only)
  createStyleTree: (self) -> error "DOM non porté"

  -- Exsurge.Drawing.ts:1997
  createStyle: (self) -> "<style>" .. self\createStyleCss! .. "</style>"

  -- Paroles : facteur de largeur et interlettrage. Les valeurs hors de la
  -- plage sûre sont ramenées aux bornes (une échelle négative inverserait le
  -- texte). `bounds` (facultatif, {min, max}) élargit la plage pour la
  -- recherche targetlines ; sans lui, la plage par défaut 0,9–1,1 s'applique
  -- (les deux sens : condensation et dilatation). À poser avant la mise en
  -- page : la largeur du tiret en dépend.
  setLyricWidthScale: (self, scale, bounds) ->
    scale = tonumber scale
    return if scale == nil or scale != scale
    lo, hi = LYRIC_WIDTH_MIN, LYRIC_WIDTH_MAX
    if bounds
      b_lo = tonumber bounds[1]
      b_hi = tonumber bounds[2]
      if b_lo and b_lo == b_lo and b_hi and b_hi == b_hi
        lo, hi = math.min(b_lo, b_hi), math.max(b_lo, b_hi)
        lo = math.max 0.01, lo
        hi = math.max lo, hi
    self.lyricWidthScale = math.max lo, math.min hi, scale

  setLyricLetterSpacing: (self, spacing) ->
    spacing = tonumber spacing
    return if spacing == nil or spacing != spacing
    self.lyricLetterSpacing = math.max -0.02, math.min 0.02, spacing

  -- Annotation : facteur du corps (défaut 1), une valeur positive. Multiplie
  -- la taille des deux lignes ; le placement au-dessus de la lettrine et le
  -- centrage restent ceux de la lettrine. À poser avant la mise en page.
  setAnnotationScale: (self, scale) ->
    scale = tonumber scale
    return if scale == nil or scale != scale or scale <= 0 or scale == math.huge
    self.annotationScale = scale
    if self.textStyles.annotation
      self.textStyles.annotation.size = TextTypes.annotation.size self
    self\clearTextCache!

  -- Exsurge.Drawing.ts:2001
  updateHyphenWidth: (self) ->
    hyphen = D.Lyric.new self, self.syllableConnector, D.LyricType.SingleSyllable
    if self.hyphenWidth != nil and self.hyphenWidth > 0 and self.minLyricWordSpacing != nil and self.minLyricWordSpacing >= 0
      self.minLyricWordSpacingRatio = self.minLyricWordSpacing / self.hyphenWidth
    self.hyphenWidth = hyphen.bounds.width
    ratio = 1
    if self.minLyricWordSpacingRatio != nil and self.minLyricWordSpacingRatio >= 0
      ratio = self.minLyricWordSpacingRatio
    self.minLyricWordSpacing = ratio * self.hyphenWidth

  -- Exsurge.Drawing.ts:2022
  setStaffHeight: (self, staffHeight, glyphMultiplier) ->
    glyphMultiplier = 1 if glyphMultiplier == nil
    self\setGlyphScaling staffHeight / 600, glyphMultiplier

  -- Métriques dérivées de l'interligne et des dimensions nommées.
  applyStaffMetrics: (self) ->
    d = self.dimensions
    -- Comme avant les dimensions : l'interligne suit l'échelle brute, pas le
    -- multiplicateur de glyphes (glyphMultiplier ne joue que sur les dessins).
    self.staffInterval = self.glyphPunctumWidth * self.rawGlyphScaling * d.staffsize
    -- \grechangestaffsize met toute la notation à l'échelle, glyphes compris
    -- (clés, épisèmes et espacements suivent l'interligne) ; le texte des
    -- paroles a son propre facteur (textscale).
    self.glyphScaling = self.rawGlyphScaling * (self.glyphMultiplier or 1) * d.staffsize
    self.staffLineWeight = (math.ceil((5 * self.staffInterval) / 8) / 5) * d.stafflinethickness
    self.neumeLineWeight = self.staffLineWeight
    self.dividerLineWeight = self.neumeLineWeight
    self.episemaLineWeight = self.neumeLineWeight * 1.25
    self.intraNeumeSpacing = self.staffInterval * d.interglyphspace

  -- Exsurge.Drawing.ts:2026
  setGlyphScaling: (self, glyphScaling, glyphMultiplier) ->
    glyphMultiplier = 1 if glyphMultiplier == nil
    self.glyphMultiplier = glyphMultiplier
    self.rawGlyphScaling = glyphScaling
    self.glyphScaling = glyphScaling * glyphMultiplier
    self\applyStaffMetrics!
    self\clearTextCache!
    for key in *textTypeOrder
      textType = TextTypes[key]
      if textType.size and self.textStyles[key]
        self.textStyles[key].size = textType.size self
    for i = 1, #self.makeDefs
      self.makeDefs[i]!
    self\updateHyphenWidth!

  -- Applique une table de dimensions nommées (opts.dimensions) : noms
  -- Gregorio ou du moteur, valeurs avec unité. Les noms et unités inconnus
  -- lèvent une erreur lisible.
  setDimensions: (self, overrides) ->
    Dimensions.apply self, overrides

  -- Recalcule les champs dérivés après un changement de dimensions.
  refreshDimensions: (self) ->
    d = self.dimensions
    self.minSpaceAboveStaff = d.spaceabovelines
    self.minSpaceBelowStaff = d.spacelinestext
    self.spaceBetweenSystems = d.spacebetweensystems
    self.maxExtraSpaceInStaffIntervals = d.maxextraspace
    self.condensingTolerance = d.condensingtolerance
    self.textStyles.dropCap.padding = d.afterinitialshift
    self.textStyles.annotation.padding = d.annotationpadding
    self.textStyles.annotation.separation = d.annotationseparation
    -- dropcapscale ne règle que la lettrine, et pas une taille fixée par
    -- l'hôte après setFont (dropCapSizeManuallySet ou taille différente).
    dropCapStyle = self.textStyles.dropCap
    if dropCapStyle and self.baseTextSize and not self.dropCapSizeManuallySet and
        (self.dropCapSizeAtFont == nil or dropCapStyle.size == self.dropCapSizeAtFont)
      dropCapStyle.size = self.baseTextSize * d.dropcapscale
      self.dropCapSizeAtFont = dropCapStyle.size
    self\setGlyphScaling self.rawGlyphScaling or self.glyphScaling, self.glyphMultiplier or 1

  -- Exsurge.Drawing.ts:2058
  calculateHeightFromStaffPosition: (self, staffPosition) -> -staffPosition * self.staffInterval

  -- Exsurge.Drawing.ts:2062 (DOM only)
  insertFontsInDoc: (self) -> nil

  -- Exsurge.Drawing.ts:2080
  findNextNeume: (self) ->
    error "findNextNeume() called without a valid currNotationIndex set" if self.currNotationIndex == nil
    i = self.currNotationIndex + 1
    while i < #self.notations
      notation = self.notations[i + 1]
      if notation.isNeume and not notation.hasNoWidth
        return notation
      i += 1
    nil

  -- Exsurge.Drawing.ts:2093 (canvas only)
  makeCanvasIfNeeded: (self) -> error "canvas non porté"
  -- Exsurge.Drawing.ts:2100 (canvas only)
  setCanvasSize: (self, width, height, scale) -> error "canvas non porté"
  -- Exsurge.Drawing.ts:1843 (canvas only)
  measureCanvasText: (self, font, text) -> error "canvas non porté"
  -- Exsurge.Drawing.ts:1865 (DOM only)
  measureSvgText: (self, node) -> error "DOM non porté"
}

-- Ordered attribute helpers
ordered_get = (attrs, key) ->
  for entry in *attrs
    return entry[2] if entry[1] == key
  nil

-- Object.assign({}, ...dicts) for ordered property lists
merge_property_dicts = (dicts) ->
  out = {}
  seen = {}
  for dict in *dicts
    continue unless dict
    for pair in *dict
      key, value = pair[1], pair[2]
      unless seen[key]
        seen[key] = true
        out[#out + 1] = { key, value }
      else
        for entry in *out
          if entry[1] == key
            entry[2] = value
            break
  out

-- replace count items at 0-based start with items, returning what was removed
splice_replace = (arr, start, count, items) ->
  removed = {}
  for i = 1, count
    removed[#removed + 1] = table.remove arr, start + 1
  for i = #items, 1, -1
    table.insert arr, start + 1, items[i]
  removed

copy_props = (props) ->
  out = {}
  for entry in *props
    out[#out + 1] = { entry[1], entry[2] }
  out

remove_prop = (props, key) ->
  for i = #props, 1, -1
    if props[i][1] == key
      table.remove props, i

-- Drawing.ts:2131
ChantLayoutElement = oop.extend nil, {
  init: (self) ->
    self.bounds = Rect.new!
    self.origin = Point.new 0, 0
    self.selected = false
    self.highlighted = false
  draw: (self) -> error "ChantLayout Elements must implement draw(ctxt)"
  createSvgNode: (self) -> error "ChantLayout Elements must implement createSvgNode(ctxt)"
  createSvgFragment: (self) -> error "ChantLayout Elements must implement createSvgFragment(ctxt)"
}

-- Drawing.ts:2167
SvgShape = oop.extend ChantLayoutElement, {
  createSvgNode: (self, ctxt) -> error "DOM non porté"
  createSvgFragment: (self, ctxt) -> QuickSvg.createFragment self.svgTag, self\getSvgProps(ctxt)
}

-- Drawing.ts:2185
VerticalLineVisualizer = oop.extend SvgShape, {
  svgTag: "rect"
  getSvgProps: (self, ctxt) ->
    style = self\lineStyle ctxt
    A "x", self.bounds.x, "y", self.bounds.y, "width", style.weight,
      "height", self.bounds.height, "fill", style.color, "class", style.cssClass
}

-- Drawing.ts:2215
neumeLineStyle = (ctxt) -> { weight: ctxt.neumeLineWeight, color: ctxt.neumeLineColor, cssClass: "neumeLine" }

-- Drawing.ts:2221
DividerLineVisualizer = oop.extend VerticalLineVisualizer, {
  init: (self, ctxt, staffPosition0, staffPosition1, divider) ->
    ChantLayoutElement.init self
    self.divider = divider
    y0 = ctxt\calculateHeightFromStaffPosition staffPosition0
    y1 = ctxt\calculateHeightFromStaffPosition staffPosition1
    if y0 > y1
      temp = y0
      y0 = y1
      y1 = temp
    self.bounds.x = 0
    self.bounds.y = y0
    self.bounds.width = ctxt.dividerLineWeight
    self.bounds.height = y1 - y0
    self.origin.x = self.bounds.width / 2
    self.origin.y = y0

  lineStyle: (self, ctxt) ->
    { weight: ctxt.dividerLineWeight, color: ctxt.dividerLineColor, cssClass: "dividerLine" }

  getSvgProps: (self, ctxt) ->
    props = VerticalLineVisualizer.getSvgProps self, ctxt
    if self.divider
      cls = ordered_get props, "class"
      cls = cls .. " selected" if self.divider.selected
      put props, "class", cls
      put props, "source-index", self.divider.sourceIndex
      put props, "element-index", self.divider.elementIndex
      put props, "source", self.divider
    props
}

-- Drawing.ts:2268
NeumeLineVisualizer = oop.extend VerticalLineVisualizer, {
  init: (self, ctxt, note0, note1, hanging) ->
    ChantLayoutElement.init self
    staffPosition0 = note0.staffPosition
    staffPosition1 = nil
    if type(note1) == "number"
      staffPosition1 = note1
    elseif note1
      staffPosition1 = note1.staffPosition
    else
      staffPosition1 = note0.staffPosition + 4
    upperNote = note0
    lowerNote = if type(note1) == "table" then note1 else nil
    if staffPosition0 < staffPosition1
      temp = staffPosition0
      staffPosition0 = staffPosition1
      staffPosition1 = temp
      upperNote, lowerNote = lowerNote, upperNote
    if hanging and staffPosition0 - staffPosition1 > 4
      staffPosition1 = staffPosition0 - 4
    y0 = ctxt\calculateHeightFromStaffPosition staffPosition0
    y1 = 0
    if hanging
      queue = if upperNote and lowerNote then stemQueue(lowerNote, upperNote) else nil
      extendStem = false
      if queue == nil
        extendStem = math.abs(staffPosition0) % 2 == 1 and staffPosition1 > -3
      else
        extendStem = queue == ledgerLines.StemQueue.OnSpaceAboveBottomLine
      if staffPosition0 - staffPosition1 == 1 and extendStem
        staffPosition1 -= 1
      y1 += (ctxt.glyphPunctumHeight * ctxt.glyphScaling) / 2.2
    y1 += ctxt\calculateHeightFromStaffPosition staffPosition1
    self.bounds.x = 0
    self.bounds.y = y0
    self.bounds.width = ctxt.neumeLineWeight
    self.bounds.height = y1 - y0
    self.origin.x = 0
    self.origin.y = 0
  lineStyle: (self, ctxt) -> neumeLineStyle ctxt
}

-- Drawing.ts:2344
NeumeBeamVisualizer = oop.extend SvgShape, {
  svgTag: "polygon"
  init: (self, ctxt, x0, x1, staffPosition0, staffPosition1, yOffset) ->
    ChantLayoutElement.init self
    yOffset = 0 if yOffset == nil
    y0 = ctxt\calculateHeightFromStaffPosition staffPosition0
    y1 = ctxt\calculateHeightFromStaffPosition staffPosition1
    if y0 == y1 and x0 == x1
      y0 -= ctxt.staffInterval / 2
      x0 -= ctxt.staffInterval * 2 / 3
    self.bounds.x = x0
    self.bounds.y = y0 + (yOffset * ctxt.neumeLineWeight * 6)
    self.bounds.width = x1 - x0
    self.bounds.height = y1 - y0
    self.origin.x = 0
    self.origin.y = 0
  getPoints: (self, ctxt) ->
    lineHeight = ctxt.neumeLineWeight * 3
    {
      x0: self.bounds.x - ctxt.neumeLineWeight / 2
      x1: self.bounds.x + self.bounds.width + ctxt.neumeLineWeight / 2
      y0: self.bounds.y
      y1: self.bounds.y + self.bounds.height
      height: lineHeight
    }
  getSvgProps: (self, ctxt) ->
    p = self\getPoints ctxt
    points = js.numstr(p.x0) .. "," .. js.numstr(p.y0 + p.height / 2) .. " " ..
      js.numstr(p.x0) .. "," .. js.numstr(p.y0 - p.height / 2) .. " " ..
      js.numstr(p.x1) .. "," .. js.numstr(p.y1 - p.height / 2) .. " " ..
      js.numstr(p.x1) .. "," .. js.numstr(p.y1 + p.height / 2)
    A "points", points, "fill", ctxt.neumeLineColor, "class", "neumeBeam"
}

-- Drawing.ts:2413
VirgaLineVisualizer = oop.extend VerticalLineVisualizer, {
  init: (self, ctxt, note, fusedShift) ->
    ChantLayoutElement.init self
    fusedShift = 0 if fusedShift == nil
    staffPosition = note.staffPosition
    y0 = ctxt\calculateHeightFromStaffPosition staffPosition
    queue = stemQueue note, note, math.min(fusedShift, 0)
    long = false
    if queue == nil
      long = math.abs(js.jsmod(staffPosition, 2)) != 0
    elseif fusedShift == -1
      long = queue == ledgerLines.StemQueue.OnSpaceAboveBottomLine
    elseif fusedShift < 0
      long = queue == ledgerLines.StemQueue.OnBottomLine or queue == ledgerLines.StemQueue.OnLineAboveBottomLine
    else
      long = queue == ledgerLines.StemQueue.OnLineAboveBottomLine
    y1 = nil
    if not long then y1 = y0 + ctxt.staffInterval * 1.8
    else y1 = y0 + ctxt.staffInterval * 2.7
    self.bounds.x = 0
    self.bounds.y = y0
    self.bounds.width = ctxt.neumeLineWeight
    self.bounds.height = y1 - y0
    self.origin.x = 0
    self.origin.y = 0
  lineStyle: (self, ctxt) -> neumeLineStyle ctxt
}

-- Drawing.ts:2460
LineaVisualizer = oop.extend ChantLayoutElement, {
  init: (self, ctxt, note, bar) ->
    ChantLayoutElement.init self
    bar = false if bar == nil
    staffPosition = note.staffPosition
    if bar
      punctumHeight = Glyphs.PunctumQuadratum.bounds.height * ctxt.glyphScaling
      barHeight = punctumHeight * 0.75
      overhang = punctumHeight / 4
      self.bar = { y: overhang, height: barHeight }
      self.bounds.x = 0
      self.bounds.y = ctxt\calculateHeightFromStaffPosition(staffPosition) - barHeight / 2 - overhang
      self.bounds.width = Glyphs.PunctumQuadratum.bounds.width * ctxt.glyphScaling * 2.4 + ctxt.neumeLineWeight * 2
      self.bounds.height = barHeight + overhang * 2
      self.origin.x = ctxt.neumeLineWeight
      self.origin.y = 0
      return
    self.bar = nil
    y0 = ctxt\calculateHeightFromStaffPosition(staffPosition) - note.origin.y
    y1 = y0 + note.bounds.height
    self.bounds.x = 0
    self.bounds.y = y0
    self.bounds.width = ctxt.neumeLineWeight * 5 + note.bounds.width
    self.bounds.height = y1 - y0
    self.origin.x = ctxt.neumeLineWeight * 2.5
    self.origin.y = 0

  getRects: (self, ctxt) ->
    rects = {}
    for x in *{ self.bounds.x, self.bounds.x + self.bounds.width - ctxt.neumeLineWeight }
      rects[#rects + 1] = { x: x, y: self.bounds.y, width: ctxt.neumeLineWeight, height: self.bounds.height }
    if self.bar
      rects[#rects + 1] = {
        x: self.bounds.x + ctxt.neumeLineWeight
        y: self.bounds.y + self.bar.y
        width: self.bounds.width - ctxt.neumeLineWeight * 2
        height: self.bar.height
      }
    rects

  getSvgProps: (self, ctxt, rect) ->
    A "x", rect.x, "y", rect.y, "width", rect.width, "height", rect.height,
      "fill", ctxt.neumeLineColor, "class", "neumeLine"

  createSvgFragment: (self, ctxt) ->
    parts = {}
    for rect in *self\getRects(ctxt)
      parts[#parts + 1] = QuickSvg.createFragment "rect", self\getSvgProps(ctxt, rect)
    QuickSvg.createFragment "g", nil, table.concat(parts)
}

-- Drawing.ts:2568
porrectusGlyphCodeRegex = R.compile [[^Porrectus([\d.]+)(Cavum)?$]], ""
quoteRegex = R.compile [==["]]==], "g"

-- Drawing.ts:2570
GlyphVisualizer = oop.extend ChantLayoutElement, {
  init: (self, ctxt, glyphCode, glyph) ->
    ChantLayoutElement.init self
    self.scale = 1
    self.glyph = nil
    self\setGlyph ctxt, glyphCode, glyph

  setGlyph: (self, ctxt, glyphCode, ownGlyph) ->
    if glyphCode == nil or glyphCode == ""
      glyphCode = GlyphCode.None
    swash = nil
    if js.startswith16 glyphCode, "Porrectus"
      swash = R.exec_at porrectusGlyphCodeRegex, glyphCode, 0
    glyphId = nil
    if swash and ctxt.glyphMultiplier != 1
      glyphId = "Porrectus" .. swash[1] .. "x" .. js.numstr(ctxt.glyphMultiplier) .. (swash[2] or "")
    else
      glyphId = glyphCode
    if self.glyphId != glyphId
      self.glyphCode = glyphCode
      self.glyphId = glyphId
      glyph = ownGlyph
      unless glyph
        if swash
          glyph = porrectusGlyph glyphId, tonumber(swash[1]), ctxt.glyphMultiplier, js.truthy(swash[2])
        else
          glyph = Glyphs[glyphCode]
      self.glyph = glyph
      self.porrectusNoteDiff = if swash then tonumber(swash[1]) else 0
      if ctxt.defs[glyphId] == nil
        getDefProps = ->
          attrs = A "id", ctxt.defIdPrefix .. glyphId, "class", "glyph"
          if ctxt.scaleDefs == true
            put attrs, "transform", "scale(" .. js.numstr(ctxt.glyphScaling) .. ")"
          attrs
        ctxt.defOrder[#ctxt.defOrder + 1] = glyphId
        makeDef = ->
          ctxt.defs[glyphId] = QuickSvg.createFragment "g", getDefProps!,
            QuickSvg.svgFragmentForGlyph(glyph, ctxt.negativeFillColor)
        makeDef!
        ctxt.makeDefs[#ctxt.makeDefs + 1] = makeDef
      self.align = glyph.align
    glyphScaling = ctxt.glyphScaling * self.scale
    self.origin.x = self.glyph.origin.x * glyphScaling
    self.origin.y = self.glyph.origin.y * glyphScaling
    self.bounds.x = 0
    self.bounds.y = -self.origin.y
    self.bounds.width = self.glyph.bounds.width * glyphScaling
    self.bounds.height = self.glyph.bounds.height * glyphScaling

  setStaffPosition: (self, ctxt, staffPosition) ->
    self.bounds.y = ctxt\calculateHeightFromStaffPosition(staffPosition) - self.origin.y

  getSvgAttributes: (self, ctxt, source) ->
    className = ""
    if self.porrectusNoteDiff != 0
      notes = source.neume.notes
      noteIndex = js.arr_indexof notes, source
      nextNote = notes[noteIndex + 2]
      if source.selected
        className = if nextNote.selected then "selected" else "selectedA"
      else
        className = if nextNote.selected then "selectedB" else ""
    else
      isSelected = source and (source.selected or (source.model and source.model.selected))
      className = if isSelected then "selected" else ""
    result = A "xlink:href", "#" .. ctxt.defIdPrefix .. self.glyphId, "class", className
    if source
      put result, "source-index", source.sourceIndex
      put result, "element-index", source.elementIndex
      if source.noteIndex != nil
        put result, "class", (ordered_get result, "class") .. " note"
        put result, "id", ctxt.noteIdPrefix .. js.numstr(source.noteIndex + 1)
        if source.neume
          glyphCode = source.glyphVisualizer.glyphCode
          if self.porrectusNoteDiff != 0
            put result, "class", (ordered_get result, "class") .. " porrectus porrectus-start"
          elseif glyphCode == "None"
            put result, "class", (ordered_get result, "class") .. " porrectus porrectus-end"
    if ctxt.scaleDefs == true
      x = self.bounds.x + self.origin.x
      y = self.bounds.y + self.origin.y
      scaleTransform = nil
      if self.scale != 1
        scaleTransform = "scale(" .. js.numstr(self.scale) .. ")"
        x /= self.scale
        y /= self.scale
      put result, "x", x
      put result, "y", y
      put result, "transform", scaleTransform if scaleTransform
    else
      glyphScaling = ctxt.glyphScaling * self.scale
      put result, "x", (self.bounds.x + self.origin.x) / glyphScaling
      put result, "y", (self.bounds.y + self.origin.y) / glyphScaling
      put result, "transform", "scale(" .. js.numstr(glyphScaling) .. "," .. js.numstr(glyphScaling) .. ")"
    result

  createSvgFragment: (self, ctxt, source) ->
    QuickSvg.createFragment "use", self\getSvgAttributes(ctxt, source)
}

-- Drawing.ts:2786 (NABC fonts are not ported; these keep the hooks)
__nabcFonts = setmetatable {}, __mode: "k"
__nabcFontNames = {}
nabcFont = (font) ->
  drawn = __nabcFonts[font]
  unless drawn
    count = (__nabcFontNames[font.name] or 0) + 1
    __nabcFontNames[font.name] = count
    drawn = { id: (if count > 1 then "#{font.name}-#{count}" else font.name), glyphs: {} }
    __nabcFonts[font] = drawn
  drawn

-- Drawing.ts:2797
nabcGlyph = (font, name) ->
  glyphs = nabcFont(font).glyphs
  unless glyphs[name] != nil
    width, height, depth, data = font.glyphs[name][1], font.glyphs[name][2], font.glyphs[name][3], font.glyphs[name][4]
    glyphs[name] = {
      paths: { { type: "positive", data: data } }
      bounds: { x: 0, y: -height, width: width, height: height + depth }
      origin: { x: 0, y: height }
    }
  glyphs[name]

-- Drawing.ts:2817
NabcNeumes = oop.extend ChantLayoutElement, {
  init: (self, ctxt, items, voice, font, phantom) ->
    ChantLayoutElement.init self
    self.voice = voice
    self.phantom = phantom or false
    self.xOffset = 0
    unit = (ctxt.nabcSize * ctxt.staffInterval) / font.unitsPerEm
    self.unit = unit
    layout = nabc.layoutNabc items, font, {
      interElementSpace: (NabcDimensions.interElementSpace * ctxt.staffInterval) / unit
      largerSpace: (NabcDimensions.largerSpace * ctxt.staffInterval) / unit
      alignment: ctxt.nabcAlignment
      errorWidth: font.unitsPerEm * 0.6 * 2
    }
    self.layout = layout
    fontId = nabcFont(font).id
    self.glyphs = {}
    unless self.phantom
      for placed in *layout.glyphs
        id = "Nabc-#{fontId}-#{nabc.glyphNameOfNabc placed.name}"
        glyph = nabcGlyph font, placed.name
        visualizer = GlyphVisualizer.new ctxt, id, glyph
        visualizer.scale = unit / ctxt.glyphScaling
        visualizer\setGlyph ctxt, id, glyph
        visualizer.bounds.x = placed.x * unit
        self.glyphs[#self.glyphs + 1] = visualizer
    right = layout.width
    for placed in *layout.glyphs
      right = math.max right, placed.x + font.glyphs[placed.name][1]
    self.bounds.x = layout.left * unit
    self.bounds.width = (right - layout.left) * unit
    self.bounds.height = (layout.height + layout.depth) * unit
    self\setBaseline 0

  moveBy: (self, dx) ->
    self.xOffset += dx
    self.bounds.x += dx
    for glyph in *self.glyphs
      glyph.bounds.x += dx

  setBaseline: (self, baseline) ->
    self.baseline = baseline
    self.bounds.y = baseline - self.layout.height * self.unit
    for i = 1, #self.glyphs
      visualizer = self.glyphs[i]
      visualizer.bounds.y = baseline - self.layout.glyphs[i].y * self.unit - visualizer.origin.y

  errorAttributes: (self, ctxt, x) ->
    family = R.replace quoteRegex, ctxt.textStyles.lyric.font, "'"
    A "class", "nabcError", "x", self.xOffset + x * self.unit, "y", self.baseline,
      "font-family", family,
      "font-size", 0.6 * ctxt.nabcSize * ctxt.staffInterval,
      "fill", ctxt.neumeLineColor

  getSvgAttributes: (self) -> A "class", "nabc nabc-" .. (self.voice + 1)

  createSvgFragment: (self, ctxt) ->
    inner = {}
    for glyph in *self.glyphs
      inner[#inner + 1] = glyph\createSvgFragment ctxt
    for x in *self.layout.errors
      inner[#inner + 1] = QuickSvg.createFragment "text", self\errorAttributes(ctxt, x), "ERR"
    QuickSvg.createFragment "g", self\getSvgAttributes!, table.concat(inner)
}

-- Drawing.ts:2934
BraceVisualizer = oop.extend ChantLayoutElement, {
  getSvgPathProps: (self, ctxt) ->
    A "d", self\generatePathString!, "stroke", ctxt.neumeLineColor,
      "stroke-width", js.numstr(ctxt.staffLineWeight) .. "px",
      "fill", "none", "class", "brace"

  createSvgFragment: (self, ctxt) ->
    fragment = QuickSvg.createFragment "path", self\getSvgPathProps(ctxt)
    if self.accent
      fragment = fragment .. self.accent\createSvgFragment(ctxt)
      return QuickSvg.createFragment "g", A("class", "accentedBrace"), fragment
    fragment
}

-- Drawing.ts:3006
RoundBraceVisualizer = oop.extend BraceVisualizer, {
  init: (self, ctxt, x1, x2, y, isAbove) ->
    ChantLayoutElement.init self
    self.ignoreBounds = true
    if x1 > x2
      temp = x1
      x1 = x2
      x2 = temp
    self.isAbove = isAbove
    self.braceHeight = (3 * ctxt.staffInterval) / 2
    self.bounds = Rect.new x1, (if isAbove then y - self.braceHeight else y), x2 - x1, self.braceHeight
    self.origin.x = 0
    self.origin.y = 0

  getPathPoints: (self) ->
    x1 = self.bounds.x
    x2 = self.bounds\right!
    width = self.bounds.width
    dx = width / 6
    dy = self.bounds.height
    y = nil
    if self.isAbove
      y = self.bounds\bottom!
      dy = -dy
    else
      y = self.bounds.y
    cx1 = x1 + dx
    cy = y + dy
    cx2 = x2 - dx
    { :x1, :x2, :y, :cx1, :cx2, :cy }

  generatePathString: (self) ->
    p = self\getPathPoints!
    dp = 2
    "M " .. js.tofixed(p.x1, dp) .. " " .. js.tofixed(p.y, dp) ..
      " C " .. js.tofixed(p.cx1, dp) .. " " .. js.tofixed(p.cy, dp) ..
      " " .. js.tofixed(p.cx2, dp) .. " " .. js.tofixed(p.cy, dp) ..
      " " .. js.tofixed(p.x2, dp) .. " " .. js.tofixed(p.y, dp)
}

-- Drawing.ts:3083
CurlyBraceVisualizer = oop.extend BraceVisualizer, {
  init: (self, ctxt, x1, x2, y, isAbove, addAcuteAccent) ->
    ChantLayoutElement.init self
    isAbove = true if isAbove == nil
    addAcuteAccent = false if addAcuteAccent == nil
    if x1 > x2
      temp = x1
      x1 = x2
      x2 = temp
    self.isAbove = isAbove
    self.braceHeight = ctxt.staffInterval / 2
    y -= self.braceHeight if isAbove
    self.braceBounds = Rect.new x1, y, x2 - x1, self.braceHeight
    bounds = self.braceBounds\clone!
    if addAcuteAccent and isAbove
      self.accent = GlyphVisualizer.new ctxt, GlyphCode.AcuteAccent
      self.accent.bounds.x += bounds.x + (x2 - x1) / 2
      self.accent.bounds.y += bounds.y - ctxt.staffInterval / 4
      bounds\union self.accent.bounds
    self.bounds = bounds
    self.origin.x = 0
    self.origin.y = 0

  generatePathString: (self) ->
    q = 0.6
    x1 = self.braceBounds.x
    x2 = self.braceBounds\right!
    width = self.braceBounds.width
    y = nil
    h = nil
    if self.isAbove
      y = self.braceBounds\bottom!
      h = -self.braceHeight
    else
      y = self.braceBounds.y
      h = self.braceHeight
    qy1 = y + q * h
    qx2 = x1 + 0.25 * width
    qy2 = y + (1 - q) * h
    tx1 = x1 + 0.5 * width
    ty1 = y + h
    qy3 = y + q * h
    qx4 = x1 + 0.75 * width
    qy4 = y + (1 - q) * h
    dp = 2
    "M " .. js.tofixed(x1, dp) .. " " .. js.tofixed(y, dp) ..
      " Q " .. js.tofixed(x1, dp) .. " " .. js.tofixed(qy1, dp) ..
      " " .. js.tofixed(qx2, dp) .. " " .. js.tofixed(qy2, dp) ..
      " T " .. js.tofixed(tx1, dp) .. " " .. js.tofixed(ty1, dp) ..
      " M " .. js.tofixed(x2, dp) .. " " .. js.tofixed(y, dp) ..
      " Q " .. js.tofixed(x2, dp) .. " " .. js.tofixed(qy3, dp) ..
      " " .. js.tofixed(qx4, dp) .. " " .. js.tofixed(qy4, dp) ..
      " T " .. js.tofixed(tx1, dp) .. " " .. js.tofixed(ty1, dp)
}

-- Drawing.ts:3222
TextSpan = oop.extend nil, {
  init: (self, text, propertyArray, activeTags, index, extraProps) ->
    propertyArray = {} if propertyArray == nil
    index = 0 if index == nil
    self.text = text
    self.propertyArray = propertyArray
    self.activeTags = activeTags or {}
    self.index = index
    self.newLineSet = false
    if extraProps
      if extraProps.xOffset != nil then self.xOffset = extraProps.xOffset
      if extraProps.newLine != nil
        self.newLine = extraProps.newLine
        self.newLineSet = true

  mergedProperties: (self) ->
    if self.propertiesVersion != textStyleVersion
      self.propertiesVersion = textStyleVersion
      self.cachedProperties = merge_property_dicts self.propertyArray
      self.cachedCss = nil
    self.cachedProperties

  properties: (self) ->
    result = {}
    for pair in *self\mergedProperties!
      result[#result + 1] = { pair[1], pair[2] }
    if self.xOffset != nil
      result[#result + 1] = { "xOffset", self.xOffset }
    if self.newLineSet
      result[#result + 1] = { "newLine", self.newLine }
    result

  getCss: (self) ->
    if self.cachedCss == nil
      self.cachedCss = getCssForProperties self\mergedProperties!
    css = self.cachedCss
    if js.truthy self.xOffset
      css = css .. "xOffset: " .. js.jsstring(self.xOffset) .. ";"
    if js.truthy self.newLine
      css = css .. "newLine: " .. js.jsstring(self.newLine) .. ";"
    css

  clone: (self) ->
    result = getmetatable(self).new self.text, self.propertyArray, self.activeTags, self.index
    result.xOffset = self.xOffset if self.xOffset != nil
    if self.newLineSet
      result.newLine = self.newLine
      result.newLineSet = true
    result.wrappedSpace = self.wrappedSpace if self.wrappedSpace != nil
    result
}

-- Drawing.ts:3314
MarkupStackFrame = oop.extend nil, {
  init: (self, tagName, startIndex, propertyArray, symbol) ->
    propertyArray = {} if propertyArray == nil
    self.tagName = tagName
    self.startIndex = startIndex
    self.propertyArray = propertyArray
    self.symbol = symbol if js.truthy(symbol)
}

MarkupStackFrame.createStackFrame = (ctxt, tagName, startIndex, extraProperties, symbol) ->
  extraProperties = {} if extraProperties == nil
  symbol = "" if symbol == nil
  MarkupStackFrame.new tagName, startIndex,
    { ctxt.fontStyleDictionary[tagName], extraProperties }, symbol

-- Drawing.ts:3350
subsForTspans = {}
subsForTspans["&"] = "&amp;"
subsForTspans["<"] = "&lt;"
subsForTspans[">"] = "&gt;"

-- Drawing.ts:3219
parseNewLine = (newLine) -> js.parseint newLine

-- Drawing.ts:3389
markupRegexSource = [==[(<br\/?>)|<v>([\s\S]*?)(?:<\/v>|$)|(\*)(?=\s*\*|[^*]*(?:$|<v>))|(\+)|<sp>(?:(~)|(')?([ao]e|[æœaeiouy]))<\/sp>|<sp>([arv])\/<\/sp>\.?|([arv])\/\.|([℣℟])\.?|(?:([*_^%])|<(\/)?([bceiuv]|ul|sc|tt|font)(?:\s+(?:family="([^"]+)"|fill="([^"]+)"|class="([^"]+)"))*>)(?=(?:(.+?)(?:\11|<\/\13>))?)|<sp>([^<]*?)<\/sp>]==] .. "|(" .. gabcEscapes.escapedSource .. ")"
-- Drawing.ts:3391
markupRegex = R.compile markupRegexSource, "gi"

-- Drawing.ts:3397
vTagRegex = R.compile [===[\{greextra\}\{([^}]*)\}|\{?(\\?')?(?:\\([ao]e|æœaeiouy))\}?|\\'\{?([æœaeiouy])\}?|\\([a-z@]+)\*?((?:\s*(?:\[[^\]]*\]|\{(?:[^{}]|\{[^{}]*\})*\}))*)|\\([&%$#_{}])|[{}]]===], "gi"

-- Drawing.ts:3400
capitalTagRegex = R.compile [==[^<\/?[a-z]*[A-Z]|<\/[a-z]*[A-Z][a-z]*>$]==], ""

-- Drawing.ts:3404
greextraCommands = {
  grecross: "Cross"
  grealtcross: "Cross.alt"
  gredagger: "Dagger"
  greheightstar: "StarHeight"
  gresixstar: "StarSix"
  grestar: "StarSix"
  gothrbar: "RWithBarGoth"
  gothvbar: "VWithBarGoth"
}

-- Drawing.ts:3417
texCommandsWithoutText = R.compile [==[^(?:gre|[hv]space$|[hv]skip$|kern$|rule$|[hv]?phantom$|color$|label$|(?:set|addto)length$)]==], "i"

greextraNameRegex = R.compile [==[^greextra$]==], "i"
braceArgsRegex = R.compile [==[\{([^{}]*)\}]==], ""
whitespaceRunRegex = R.compile "\\s+", "g"
whitespaceOnlyRegex = R.compile [==[^\s+$]==], ""
breakRegex = R.compile "\\s+|$", "g"
tspanEscapeRegex = R.compile [==[[&<>]]==], "g"
nonSpaceAsteriskRegex = R.compile [==[[^\s*]]==], ""

escapeForTspan = (v) ->
  str = js.jsstring v
  R.replace tspanEscapeRegex, str, (m) -> subsForTspans[m.text]

-- Déplacement vertical d'un dy SVG, en unités utilisateur, pour une taille de
-- police donnée (em et % sont relatifs à cette taille).
dyOffset = (dy, fontSize) ->
  value, unit = js.jsstring(dy)\match "^%s*([%-%d%.]+)%s*(%a*)%s*$"
  return 0 unless value
  n = tonumber value
  switch unit
    when "", "px" then n
    when "em" then n * fontSize
    when "%" then n * fontSize / 100
    else 0

-- Drawing.ts:3420
TextElement = oop.extend ChantLayoutElement, {
  init: (self, ctxt, text, fontFamily, fontSize, textAnchor, sourceIndex, sourceGabc, textType, measure) ->
    ChantLayoutElement.init self
    measure = true if measure == nil
    self.bounds.x = 0
    self.bounds.y = 0
    self.bounds.width = 0
    self.bounds.height = 0
    self.origin.x = 0
    self.origin.y = 0
    self.fontFamily = fontFamily
    self.fontSize = fontSize
    self.textAnchor = textAnchor
    self.sourceIndex = sourceIndex
    if sourceGabc != nil
      self.sourceGabc = restoreEscapes sourceGabc
    self.dominantBaseline = "baseline"
    self.textType = textType if textType
    self\generateSpansFromText ctxt, text
    self\recalculateMetrics(ctxt) if measure

  getFromScore: (self, score) -> self.textType.getFromScore score, self

  -- Drawing.ts:3499
  generateSpansFromText: (self, ctxt, text) ->
    text = R.replace whitespaceRunRegex, text, " "
    self.text = ""
    self.spans = {}
    self.wrappedSpans = nil

    if text == "*" or text == "+" or text == "†"
      properties = nil
      if text == "*" then properties = { ctxt.asteriskProperties }
      elseif text == "+" then properties = { ctxt.plusProperties }
      text = js.jsor ctxt.specialCharText(text), text
      self.spans[1] = TextSpan.new text, properties
      return

    markupStack = {}
    spanStartIndex = 0
    newLineInNextSpan = 0

    closeSpan = (spanText, index, extraProperties) ->
      return if spanText == "" and not self.dropCap
      self.text = self.text .. spanText
      properties = {}
      for frame in *markupStack
        for d in *frame.propertyArray
          properties[#properties + 1] = d
      properties[#properties + 1] = extraProperties if extraProperties
      tags = {}
      for frame in *markupStack
        tags[#tags + 1] = frame.tagName
      span = TextSpan.new spanText, properties, tags, index
      self.spans[#self.spans + 1] = span
      if newLineInNextSpan != 0
        span.newLine = newLineInNextSpan
        span.newLineSet = true
        newLineInNextSpan = 0

    closeCurrentSpan = (index) -> closeSpan js.substring16(text, spanStartIndex, index), spanStartIndex

    openedAsterisk = false
    last = 0
    while true
      m = R.exec_at markupRegex, text, last
      break unless m
      newLine = m[1]
      vTag = m[2]
      asterisk = m[3]
      plus = m[4]
      tilde = m[5]
      accent = m[6]
      vowelLigature = m[7]
      specialChar = m[8]
      specialChar2 = m[9]
      specialChar3 = m[10]
      markupSymbol = m[11]
      closingTag = m[12]
      tagName = m[13]
      family = m[14]
      fill = m[15]
      cssClass = m[16]
      enclosedText = m[17]
      special = m[18]
      escaped = m[19]
      specialChar = specialChar or specialChar2 or specialChar3
      if capitalTagRegex and R.test(capitalTagRegex, m.text)
        last = m.index + 1
        continue
      if newLine
        if m.index > spanStartIndex
          closeCurrentSpan m.index
        newLineInNextSpan += 1
      elseif vTag
        closeCurrentSpan m.index
        vLast = 0
        iOffset = 0
        while true
          vMatch = R.exec_at vTagRegex, vTag, vLast
          break unless vMatch
          if vLast < vMatch.index
            closeSpan js.slice16(vTag, vLast, vMatch.index), m.index + vLast + iOffset
            iOffset = 3
          greextra = vMatch[1]
          vaccent = vMatch[2]
          diphthong = vMatch[3]
          accentedVowel = vMatch[4]
          command = vMatch[5]
          args = vMatch[6]
          vescaped = vMatch[7]
          char = ""
          adjusted = false
          braceIndex = -1
          if diphthong
            char = makeLigature diphthong
            char = addAccent char if vaccent
            closeSpan char, m.index + vMatch.index + iOffset
          elseif accentedVowel
            closeSpan addAccent(accentedVowel), m.index + vMatch.index + iOffset
          elseif vescaped
            closeSpan vescaped, m.index + vMatch.index + iOffset
          else
            if command
              if R.test greextraNameRegex, command
                bm = R.exec_at braceArgsRegex, args, 0
                greextra = bm and bm[1] or nil
              else
                greextra = greextraCommands[js.lower command]
              braceIndex = js.indexof16 args, "{", 0
              adjusted = not greextra and braceIndex >= 0 and not R.test(texCommandsWithoutText, command)
            char = greextra and greextraGlyphs[greextra] or nil
            if char
              closeSpan char, m.index + vMatch.index + iOffset, A("font-family", "greextra")
          vLast = vMatch.endpos
          vLast -= js.length16(args) - braceIndex if adjusted
          iOffset = 3
        if vLast < js.length16 vTag
          closeSpan js.slice16(vTag, vLast), m.index + vLast + iOffset
      elseif asterisk
        closeCurrentSpan m.index
        if #markupStack > 0 and markupStack[#markupStack].symbol == asterisk
          table.remove markupStack
        else
          closeSpan js.jsor(ctxt.specialCharText(asterisk), "*"), m.index, ctxt.asteriskProperties
      elseif plus
        closeCurrentSpan m.index
        closeSpan js.jsor(ctxt.specialCharText(plus), "+"), m.index, ctxt.plusProperties
      elseif tilde
        closeCurrentSpan m.index
        closeSpan "∼", m.index
      elseif vowelLigature
        vowel = makeLigature vowelLigature
        vowel = addAccent vowel if accent
        closeCurrentSpan m.index
        closeSpan vowel, m.index
      elseif specialChar
        closeCurrentSpan m.index
        closeSpan ctxt.textBeforeSpecialChar .. ctxt.specialCharText(specialChar) .. ctxt.textAfterSpecialChar,
          m.index, ctxt.specialCharProperties
      elseif escaped
        closeCurrentSpan m.index
        closeSpan unescapeText(escaped), m.index
      elseif special != nil
        closeCurrentSpan m.index
        specialText = if ctxt.specials[special] != nil then ctxt.specials[special] else special
        if specialText == "*"
          closeSpan js.jsor(ctxt.specialCharText("*"), "*"), m.index, ctxt.asteriskProperties
        elseif specialText == "+"
          closeSpan js.jsor(ctxt.specialCharText("+"), "+"), m.index, ctxt.plusProperties
        else
          closeSpan specialText, m.index
      else
        if markupSymbol == "*"
          if enclosedText and R.test(nonSpaceAsteriskRegex, enclosedText)
            openedAsterisk = true
          elseif openedAsterisk
            openedAsterisk = false
          else
            last = m.endpos
            continue
        if markupSymbol
          tagName = ctxt.markupSymbolDictionary[markupSymbol]
          if #markupStack > 0 and markupStack[#markupStack].tagName == tagName and
              markupStack[#markupStack].symbol == markupSymbol
            closingTag = true
        if #markupStack > 0 and markupStack[#markupStack].tagName == tagName
          closeCurrentSpan m.index
          table.remove markupStack if closingTag
        else
          closeCurrentSpan m.index
          if closingTag
            found = -1
            for i = 1, #markupStack
              if markupStack[i].tagName == tagName
                found = i
                break
            table.remove markupStack, found if found > 0
          else
            extraProperties = A()
            put extraProperties, "font-family", family if family
            put extraProperties, "fill", fill if fill
            put extraProperties, "class", cssClass if cssClass
            markupStack[#markupStack + 1] = MarkupStackFrame.createStackFrame ctxt, tagName, m.index, extraProperties, markupSymbol
      last = m.endpos
      spanStartIndex = m.index + js.length16 m.text

    if spanStartIndex < js.length16(text) or #self.spans == 0
      closeSpan js.slice16(text, spanStartIndex), spanStartIndex

  -- Drawing.ts:3759
  fontSizeForProperties: (self, ctxt, properties) ->
    properties = {} if properties == nil
    size = ordered_get properties, "font-size"
    return self.fontSize(ctxt) * (self.resize or 1) if size == nil
    fontSize = js.parsefloat size
    fontSize = self.fontSize(ctxt) if not fontSize
    if type(size) == "string" and js.endswith16(size, "%")
      fontSize *= self.fontSize(ctxt) / 100
    fontSize * (self.resize or 1)

  -- Drawing.ts:3770
  lineSpacing: (self, ctxt) ->
    if self.textType and ctxt.textStyles[self.textType.key].lineHeight != nil
      ctxt.textStyles[self.textType.key].lineHeight
    else
      1.1

  -- Drawing.ts:3778
  lineBreakHeight: (self, ctxt, span, properties) ->
    properties = span\mergedProperties! if properties == nil
    self\lineSpacing(ctxt) * self\fontSizeForProperties(ctxt, properties) * (parseNewLine(span.newLine) or 1)

  -- Drawing.ts:3786
  getCanvasFontForProperties: (self, ctxt, properties) ->
    properties = {} if properties == nil
    font = ""
    font = font .. "italic " if ordered_get(properties, "font-style") == "italic"
    font = font .. "small-caps " if ordered_get(properties, "font-variant") == "small-caps"
    font = font .. "bold " if ordered_get(properties, "font-weight") == "bold"
    font = font .. js.numstr(self\fontSizeForProperties(ctxt, properties)) .. "px "
    font .. (ordered_get(properties, "font-family") or self.fontFamily(ctxt))

  -- Drawing.ts:3796
  measureSubstringBBox: (self, ctxt, length) -> self\measureSubstring ctxt, length, true

  -- Paroles : seuls les éléments de texte lyrique portent la condensation et
  -- l'interlettrage ; notes, rubriques et annotations au-dessus de la portée
  -- ne sont jamais touchées.
  isLyricText: (self) -> self.textType == TextTypes.lyric

  lyricScale: (self, ctxt) ->
    if self\isLyricText! then (ctxt.lyricWidthScale or 1) else 1

  -- Interlettrage en unités utilisateur : fraction du corps des paroles,
  -- réduite comme le texte quand la ligne est comprimée (resize).
  lyricSpacing: (self, ctxt) ->
    unless self\isLyricText!
      return 0
    (ctxt.lyricLetterSpacing or 0) * self.fontSize(ctxt) * (self.resize or 1)

  -- Mesure d'un fragment de span, sans gestion de ligne ni de coupure :
  -- métriques du dessin choisi, puis condensation et interlettrage des
  -- paroles. La même fonction sert à la mesure et à la largeur forcée du SVG.
  measureSpanText: (self, ctxt, span, text) ->
    properties = span\mergedProperties!
    font = ctxt\getFontForProperties properties, (ordered_get(properties, "font-family") or self.fontFamily(ctxt))
    smallCaps = ordered_get(properties, "font-variant") == "small-caps"
    spanFontSize = self\fontSizeForProperties ctxt, properties
    metrics = nil
    unless font.getPath
      run = ctxt\layoutFontkitText font, text, smallCaps
      multiplier = spanFontSize / font.unitsPerEm
      metrics = {
        width: run.advanceWidth * multiplier
        minX: run.bbox.minX * multiplier
        y: -run.bbox.maxY * multiplier
        height: run.bbox.height * multiplier
      }
    else
      measured = ctxt\measureOpenTypeText font, text, spanFontSize, smallCaps
      metrics = {
        width: measured.advanceWidth
        minX: measured.bbox.x1
        y: measured.bbox.y1
        height: measured.bbox.y2 - measured.bbox.y1
      }
    scale = self\lyricScale ctxt
    spacing = self\lyricSpacing ctxt
    if scale != 1 or spacing != 0
      -- La condensation porte sur la largeur ; la hauteur et la ligne de
      -- base restent celles de la police. L'interlettrage s'ajoute après
      -- chaque caractère, une fois la condensation appliquée.
      metrics.width = metrics.width * scale + #js.chars(text) * spacing
      metrics.minX = metrics.minX * scale
    metrics

  -- Drawing.ts:3811
  measureSubstring: (self, ctxt, length, returnBBox, lastLineOnly, strategy) ->
    returnBBox = false if returnBBox == nil
    lastLineOnly = false if lastLineOnly == nil
    strategy = ctxt.textMeasuringStrategy if strategy == nil
    return 0 if length == 0
    length = math.huge if not length
    lines = nil
    if length < 0
      lines = -length
      length = math.huge
    width = 0
    widths = {}
    newLineSpans = { self.spans[1] }
    subStringLength = 0
    fontSize = self.fontSize(ctxt) * (self.resize or 1)
    baseline = 0
    bbox = Rect.new 0, 0, 0, 0
    for i = 1, #self.spans
      span = self.spans[i]
      myText = js.slice16 span.text, 0, length - subStringLength
      if js.truthy span.newLine
        baseline += self\lineBreakHeight ctxt, span
        if not lines and self.rightAligned == true and length == math.huge
          newLineSpans[#newLineSpans].xOffset = self.firstLineMaxWidth - width
          newLineSpans[#newLineSpans + 1] = span
        else
          if lines
            lines -= 1
            break if lines == 0
        widths[#widths + 1] = width
        width = 0
      if strategy == TextMeasuringStrategy.Canvas
        error "canvas non porté"
      elseif strategy == TextMeasuringStrategy.OpenTypeJS and ctxt.fontDictionary
        metrics = self\measureSpanText ctxt, span, myText
        bbox\unionWith width + metrics.minX, baseline + metrics.y,
          metrics.width - metrics.minX, metrics.height
        width += metrics.width
        if js.isa self, D.DropCap
          width -= metrics.minX
      elseif strategy == TextMeasuringStrategy.Svg
        error "DOM non porté"
      subStringLength += js.length16 myText
      break if subStringLength == length
    if not lines and js.truthy(width) and #newLineSpans > 0 and self.rightAligned == true and length == math.huge
      newLineSpans[#newLineSpans].xOffset = self.firstLineMaxWidth - width
    unless lastLineOnly
      width = js.jsmax width, unpack(widths)
    if returnBBox == true
      return { width: width, height: bbox.height, x: bbox.x, y: bbox.y }
    width

  -- Drawing.ts:3969
  getLines: (self) ->
    lines = {}
    index = 0
    textIndex = 0
    for i = 1, #self.spans
      span = self.spans[i]
      if i == 1 or js.truthy(span.newLine)
        if span.newLine == true
          textIndex += js.length16(span.wrappedSpace or " ")
        lines[#lines + 1] = { start: index, end: index, textStart: textIndex, xOffset: span.xOffset or 0 }
      index += js.length16 span.text
      textIndex += js.length16 span.text
      lines[#lines].end = index
    lines

  -- Drawing.ts:3986
  unwrap: (self) ->
    wrapped = self.wrappedSpans
    return unless wrapped
    for i = #wrapped, 1, -1
      splice_replace self.spans, wrapped[i].index, wrapped[i].count, wrapped[i].spans
    self.wrappedSpans = nil

  -- Drawing.ts:3994
  recalculateMetrics: (self, ctxt, resetNewLines) ->
    resetNewLines = true if resetNewLines == nil
    if resetNewLines
      self.maxWidth = nil
      self.firstLineMaxWidth = nil
      self.rightAligned = nil
      self.resize = nil
      self.numLines = nil
      self\unwrap!
      for span in *self.spans
        span.xOffset = nil
    self.bounds.x = 0
    self.bounds.y = 0
    self.origin.x = 0
    bbox = self\measureSubstringBBox ctxt
    self.bounds.width = bbox.width
    self.bounds.height = bbox.height
    self.origin.y = -bbox.y
    self.origin.x = -bbox.x
    num = 1
    for span in *self.spans
      num += (if span.newLine then (parseNewLine(span.newLine) or 1) else 0)
    self.numLines = num

  -- Drawing.ts:4042
  setMaxWidth: (self, ctxt, maxWidth, firstLineMaxWidth) ->
    firstLineMaxWidth = maxWidth if firstLineMaxWidth == nil
    if self.wrappedSpans
      self\recalculateMetrics ctxt
    if self.bounds.width > maxWidth
      self.maxWidth = maxWidth
      percentage = maxWidth / self.bounds.width
      if js.isa(self, D.Lyric) and percentage >= 0.85
        self.resize = percentage
        self.needsLayout = true
      else
        firstLineMaxWidth = maxWidth if firstLineMaxWidth < 0
        self.firstLineMaxWidth = firstLineMaxWidth
        matches = {}
        last = 0
        while true
          m = R.exec_at breakRegex, self.text, last
          break unless m
          break if #matches > 0 and m.index <= matches[#matches].index
          matches[#matches + 1] = { index: m.index, text: m.text, forced: false }
          if m.endpos == m.index
            last = m.index + 1
          else
            last = m.endpos
        table.remove matches, 1 if #matches > 1 and matches[1].index == 0
        if #matches > 1 and
            matches[#matches - 1].index + js.length16(matches[#matches - 1].text) == js.length16(self.text)
          table.remove matches
        position = 0
        for i = 1, #self.spans
          span = self.spans[i]
          if i > 1 and js.truthy(span.newLine)
            j = 1
            while j <= #matches and matches[j].index + js.length16(matches[j].text) < position
              j += 1
            if matches[j] and matches[j].index <= position
              matches[j].forced = true
            else
              table.insert matches, j, { index: position, text: "", forced: true }
          position += js.length16 span.text
        max = firstLineMaxWidth
        lineStart = 0
        removed = 0
        while lineStart < #matches
          lineEnd = lineStart
          while lineEnd < #matches - 1 and not matches[lineEnd + 1].forced
            lineEnd += 1
          index = self\findFirstMatchWiderThan ctxt, matches, lineStart + 1, max, removed, lineEnd + 1
          if index > lineEnd
            max = maxWidth
            lineStart = lineEnd + 1
            continue
          lastMatch = matches[index]
          match = matches[index + 1]
          breakStart = lastMatch.index - removed
          breakEnd = breakStart + js.length16 lastMatch.text
          spanIndex = 0
          length = 0
          while spanIndex < #self.spans - 1 and length + js.length16(self.spans[spanIndex + 1].text) <= breakStart
            spanIndex += 1
            length += js.length16 self.spans[spanIndex].text
          splitSpan = self.spans[spanIndex + 1]
          textLeft = js.slice16 splitSpan.text, 0, breakStart - length
          endIndex = spanIndex
          while endIndex < #self.spans - 1 and length + js.length16(self.spans[endIndex + 1].text) < breakEnd
            endIndex += 1
            length += js.length16 self.spans[endIndex].text
          endSpan = self.spans[endIndex + 1]
          nextSpan = self.spans[endIndex + 2]
          textRight = js.slice16 endSpan.text, breakEnd - length
          newSpans = {}
          self.rightAligned = max == firstLineMaxWidth and firstLineMaxWidth != maxWidth
          removed += js.length16 lastMatch.text
          if textLeft != ""
            extra = nil
            if splitSpan.newLineSet
              extra = { newLine: splitSpan.newLine }
            left = TextSpan.new textLeft, splitSpan.propertyArray, splitSpan.activeTags, nil, extra
            left.wrappedSpace = splitSpan.wrappedSpace if splitSpan.wrappedSpace != nil
            newSpans[#newSpans + 1] = left
          if textRight != ""
            right = TextSpan.new textRight, endSpan.propertyArray, endSpan.activeTags, nil, { newLine: true }
            right.wrappedSpace = lastMatch.text
            newSpans[#newSpans + 1] = right
          elseif nextSpan
            nxt = nextSpan\clone!
            nxt.newLine = true
            nxt.newLineSet = true
            nxt.wrappedSpace = lastMatch.text
            newSpans[#newSpans + 1] = nxt
            endIndex += 1
          removedSpans = splice_replace self.spans, spanIndex, endIndex - spanIndex + 1, newSpans
          self.wrappedSpans = self.wrappedSpans or {}
          self.wrappedSpans[#self.wrappedSpans + 1] = {
            index: spanIndex, count: #newSpans, spans: removedSpans
          }
          self.needsLayout = true
          max = maxWidth
          if match.index == js.length16(self.text) or self\measureSubstring(ctxt) <= maxWidth
            break
          lineStart = index
        self\recalculateMetrics ctxt, false

  -- Drawing.ts:4217
  -- (start, endp and the returned index are 0-based, like the TS)
  findFirstMatchWiderThan: (self, ctxt, matches, start, max, removed, endp) ->
    removed = 0 if removed == nil
    endp = #matches if endp == nil
    isWider = (i) -> self\measureSubstring(ctxt, matches[i + 1].index - removed, false, true) > max
    low = start
    high = start
    step = 1
    while high < endp and not isWider(high)
      low = high + 1
      high += step
      step *= 2
    high = math.min high, endp
    while low < high
      mid = math.floor (low + high) / 2
      if isWider(mid)
        high = mid
      else
        low = mid + 1
    low

  -- Drawing.ts:4249
  getCssClasses: (self) -> (if self.textType then self.textType.cssClass else "") or ""

  -- Drawing.ts:4253
  getExtraStyleProperties: (self, ctxt) -> ctxt.baseTextStyle or {}

  -- Drawing.ts:4306
  getSvgProps: (self, ctxt) ->
    options = A "source-index", self.sourceIndex, "x", self.bounds.x, "y", self.bounds.y,
      "class", js.trim16(self\getCssClasses!), "text-anchor", self.textAnchor
    spacing = ctxt and self\lyricSpacing(ctxt)
    if spacing and spacing != 0
      put options, "letter-spacing", js.numstr(spacing)
    options

  -- Drawing.ts:4317
  getSpanOptions: (self, span, ctxt, useStyleObject) ->
    useStyleObject = false if useStyleObject == nil
    properties = span\mergedProperties!
    options = A "source-index", span.index, "class", (ordered_get properties, "class"),
      "style", (if useStyleObject then span\properties! else span\getCss!)
    -- dy est un attribut SVG, pas une propriété CSS : il sort du style et se
    -- pose sur le tspan (descente de l'astérisque vers la hauteur x).
    dy = ordered_get properties, "dy"
    put options, "dy", dy if dy
    if js.truthy span.newLine
      xOffset = span.xOffset or 0
      put options, "dy", js.numstr(self\lineSpacing(ctxt) * (parseNewLine(span.newLine) or 1)) .. "em"
      put options, "x", self.bounds.x + xOffset
    elseif js.truthy span.xOffset
      put options, "x", self.bounds.x + span.xOffset
    if js.truthy span.textLength
      put options, "textLength", span.textLength
      put options, "lengthAdjust", "spacingAndGlyphs"
      put options, "y", self.bounds.y
    if js.truthy self.resize
      put options, "font-size", self\fontSizeForProperties(ctxt, properties)
      if ordered_get(properties, "font-size")
        style = copy_props span\properties!
        remove_prop style, "font-size"
        put options, "style", (if useStyleObject then style else getCssForProperties(style))
    options

  -- Drawing.ts:4434
  createSvgFragment: (self, ctxt) ->
    spans = {}
    position = 0
    firstLine = true
    -- dy est relatif et se cumule sur les tspans suivants : on tient la
    -- descente courante et on ne pose sur chaque tspan que l'écart avec elle,
    -- pour que la descente de l'astérisque ne déplace pas la syllabe suivante.
    lineShift = 0
    currentShift = 0
    for span in *self.spans
      options = self\getSpanOptions span, ctxt
      -- Un tspan réduit à des espaces disparaît au rendu SVG (les espaces de
      -- bord sont repliés) : préserver l'espace garde l'écart entre une
      -- rubrique et le signe suivant (« Omnes : ℟. »).
      put options, "xml:space", "preserve" if R.test whitespaceOnlyRegex, span.text
      properties = span\mergedProperties!
      fontSize = self\fontSizeForProperties ctxt, properties
      desired = lineShift
      if js.truthy span.newLine
        lineShift += self\lineSpacing(ctxt) * fontSize * (parseNewLine(span.newLine) or 1)
        desired = lineShift
      else
        dy = ordered_get properties, "dy"
        desired += dyOffset dy, fontSize if dy
      if math.abs(desired - currentShift) > 1e-9
        put options, "dy", js.numstr((desired - currentShift) / fontSize) .. "em"
      else
        remove_prop options, "dy"
      currentShift = desired
      text = span.text
      -- Un espace en tête de tspan disparaît au rendu (MuPDF, librsvg) :
      -- on le retire du texte et on pose le tspan à l'abscisse qu'il occupe,
      -- pour que « Ps. » et « Can » ne se collent pas. Seule la première
      -- ligne est traitée : les suivantes ont déjà leur dy/x de continuation.
      if ctxt.explicitSpanSpaces and firstLine and self.textAnchor == "start" and
          position > 0 and not js.truthy(span.newLine)
        leading = text\match "^ +"
        if leading and text\match "[^ ]"
          put options, "x", self.bounds.x + self\measureSubstring(ctxt, position + #leading)
          text = text\sub #leading + 1
      -- Condensation des paroles : la largeur du tspan est forcée à sa mesure
      -- condensée, ce qui condense les glyphes (spacingAndGlyphs) sans toucher
      -- à leur hauteur ni à la ligne de base. Un textLength déjà posé (tiret
      -- de syllabe) est déjà à l'échelle et garde la priorité.
      if self\isLyricText! and text != "" and not js.truthy(span.textLength) and
          ((ctxt.lyricWidthScale or 1) != 1 or (ctxt.lyricLetterSpacing or 0) != 0)
        spanWidth = self\measureSpanText(ctxt, span, text).width
        put options, "textLength", js.numstr(spanWidth)
        put options, "lengthAdjust", "spacingAndGlyphs"
      spans[#spans + 1] = QuickSvg.createFragment "tspan", options, escapeForTspan(text)
      position += js.length16 span.text
      firstLine = false if js.truthy span.newLine
    options = self\getSvgProps(ctxt)
    extraStyleProperties = self\getExtraStyleProperties ctxt
    put options, "style", getCssForProperties(extraStyleProperties)
    if #extraStyleProperties > 0
      cls = ordered_get extraStyleProperties, "class"
      put options, "class", cls .. " " .. ordered_get(options, "class") if cls
    if ctxt.setFontFamilyAttributes
      put options, "font-size", self.fontSize(ctxt)
    QuickSvg.createFragment "text", options, table.concat(spans)
}

-- Drawing.ts:4462
LyricType = {
  SingleSyllable: 0
  BeginningSyllable: 1
  MiddleSyllable: 2
  EndingSyllable: 3
  Directive: 4
}

-- Drawing.ts:4473
LyricArray = {}

LyricArray.getLeft = (lyricArray) ->
  return 0 / 0 if #lyricArray == 0
  x = 1.7976931348623157e308
  for lyric in *lyricArray
    if lyric
      x = math.min x, lyric\getLeft!
  x

LyricArray.getRight = (lyricArray, presumeConnectorNeeded, lessProtrusion) ->
  return 0 / 0 if #lyricArray == 0
  x = -math.huge
  for l in *lyricArray
    if l
      extra = 0
      if presumeConnectorNeeded and l\allowsConnector! and not l.preventConnector and not l.needsConnector
        extra = l\getConnectorWidth!
      less = if lessProtrusion then (l.protrusionWidth or 0) else 0
      x = math.max x, l.notation.bounds.x + l.bounds.x + l.bounds.width + extra - less
  x

LyricArray.hasOnlyOneLyric = (lyricArray) ->
  n = 0
  for l in *lyricArray
    n += 1 if l.originalText
  n == 1

LyricArray.indexOfLyric = (lyricArray) ->
  for i = 1, #lyricArray
    return i - 1 if lyricArray[i].originalText
  -1

LyricArray.mergeIn = (lyricArray, newLyrics) ->
  for i = 1, #newLyrics
    if newLyrics[i].originalText or not lyricArray[i]
      lyricArray[i] = newLyrics[i]

LyricArray.mergeInArray = (lyricArray, notations) ->
  for notation in *notations
    LyricArray.mergeIn lyricArray, notation.lyrics

LyricArray.alignVerseNumbers = (ctxt, lyricArray) ->
  any = false
  for lyric in *lyricArray
    any = true if lyric\shownVerseNumber!
  return unless any
  numbered = {}
  rights = {}
  for lyric in *lyricArray
    numbered[#numbered + 1] = lyric if lyric\shownVerseNumber!
    if lyric.text != "" or lyric\shownVerseNumber!
      rights[#rights + 1] = lyric.bounds.x
  right = js.jsmin(unpack(rights)) - ctxt.minLyricWordSpacing
  for lyric in *numbered
    lyric.verseNumberX = right - lyric\shownVerseNumber!.bounds.width - lyric.bounds.x

LyricArray.setNotation = (lyricArray, notation) ->
  notation.lyrics = lyricArray
  for lyric in *lyricArray
    lyric.notation = notation

-- helpers for Lyric.recalculateMetrics
letterRegex = R.compile [==[[a-záéíóúýäëïöüÿàèìòùỳāēīōūȳăĕĭŏŭ]]==], "i"
letterRunRegex = R.compile [==[[a-z]+]==], "i"
dropCapStartRegex = R.compile [==[^(?:<\/?[^>]+>)*.?(?:<\/[^>]+>)*]==], ""

-- Préfixe de césure intra-syllabe : fragment de parole dessiné seul en fin de
-- ligne, suivi du tiret, sans notation ni neume.
HyphenPrefix = oop.extend TextElement, {
  init: (self, ctxt, spans, text, sourceIndex) ->
    TextElement.init self, ctxt, "",
      ((c) -> c.textStyles.lyric.font),
      ((c) -> c.textStyles.lyric.size),
      "start", sourceIndex, text, TextTypes.lyric, false
    self.text = text
    self.spans = spans
    self.originalText = text
    self.sourceIndex = sourceIndex
    self\recalculateMetrics ctxt
}

-- Découpe une liste de spans à un offset UTF-16 et renvoie les clones de la
-- tranche [startIdx, endIdx).
sliceSpans = (spans, startIdx, endIdx) ->
  out = {}
  pos = 0
  for span in *spans
    len = js.length16 span.text
    s = math.max startIdx, pos
    e = math.min endIdx, pos + len
    if e > s
      piece = js.slice16 span.text, s - pos, e - pos
      if piece != ""
        clone = span\clone!
        clone.text = piece
        clone.newLine = nil
        clone.newLineSet = nil
        clone.textLength = nil
        clone.xOffset = nil
        out[#out + 1] = clone
    pos += len
  out

-- Span déjà rempli (couleur explicite, <c>, signe ℣.) : ne pas recolorer.
spanHasFill = (span) ->
  for entry in *span\mergedProperties!
    return true if entry[1] == "fill"
  false

-- Signe de verset en tête de span : caractère littéral (℣, ℟, Ɽ) ou forme
-- réduite par le parseur (« V. », « R. ») avec la police des caractères
-- spéciaux.
isVerseSignSpan = (ctxt, span) ->
  text = span.text
  return false unless text and text != ""
  return true if rubrics.verseSign text
  -- Le parseur peut rendre ℣/℟ en « V./R. » (ou « v./r. », specialCharMap).
  first = js.charat16 text, 0
  return false unless first == "V" or first == "R" or first == "v" or first == "r"
  props = span\mergedProperties!
  for pair in *ctxt.specialCharProperties
    if pair[1] == "font-family"
      for prop in *props
        return true if prop[1] == "font-family" and prop[2] == pair[2]
  false

-- Drawing.ts:4556
Lyric = oop.extend TextElement, {
  init: (self, ctxt, text, lyricType, notation, notations, sourceIndex, openStyles, measure) ->
    openStyles = "" if openStyles == nil
    measure = true if measure == nil
    TextElement.init self, ctxt, (ctxt.textStyles.lyric.prefix or "") .. openStyles .. text,
      ((c) -> c.textStyles.lyric.font),
      ((c) -> c.textStyles.lyric.size),
      "start", sourceIndex, text, TextTypes.lyric, false
    self.originalText = text
    if openStyles != ""
      self.openStyles = openStyles
      self\shiftSpansPastOpenStyles!
    if lyricType == nil or lyricType == ""
      self.lyricType = LyricType.SingleSyllable
    else
      self.lyricType = lyricType
    -- Texte sans note (barre, groupe vide) : jamais chanté, donc rubrique
    -- possible quelle que soit sa forme. Voir rubrics.moon.
    self.textOnly = not (notation and notation.isNeume)
    self\applyRubricColor ctxt
    self.notation = notation
    self.notations = notations
    self.centerStartIndex = -1
    self.centerLength = js.length16 text
    self.needsConnector = false
    self.preventConnector = false
    self.widthWithoutConnector = 0
    self.connectorWidth = 0
    self.defaultConnectorWidth = 0
    self.language = nil
    self.verseNumberX = 0
    if self\allowsConnector!
      self.connectorSpan = TextSpan.new ctxt.syllableConnector
    self\recalculateMetrics(ctxt) if measure

  allowsConnector: (self) ->
    self.lyricType == LyricType.BeginningSyllable or self.lyricType == LyricType.MiddleSyllable

  -- Offsets UTF-16 des frontières latines où une césure intra-syllabe est
  -- permise : syllabe de mot ordinaire, sans élision, directive, `|`, tiret
  -- forcé, prohibition ni lettrine ; frontière située avant la voyelle
  -- centrée (le neume reste avec la partie droite).
  intraSyllableCandidates: (self) ->
    return {} unless self.originalText and self.originalText != ""
    t = self.lyricType
    unless t == LyricType.SingleSyllable or t == LyricType.BeginningSyllable or
        t == LyricType.MiddleSyllable or t == LyricType.EndingSyllable
      return {}
    return {} if self.elidesToNext or self.forceConnector or self.preventConnector or self.dropCap
    return {} if self.intraSyllableSplit
    return {} if self.originalText\find "|", 1, true
    return {} if self.originalText\match "<e>" or self.originalText\match "</e>"
    if self.notation and self.notation.lyrics and #self.notation.lyrics > 1
      return {}
    for span in *self.spans or {}
      if span.activeTags
        for tag in *span.activeTags
          return {} if tag == "e"
    textLength = js.length16 self.text
    out = {}
    for off in *latin.hyphenationPoints self.text
      if off > 0 and off < textLength
        if self.centerStartIndex >= 0
          out[#out + 1] = off if off <= self.centerStartIndex
        else
          -- La césure précède la voyelle centrée de la partie droite : le
          -- suffixe doit contenir une voyelle (c'est elle qui sera centrée).
          suffix = js.slice16 self.text, off
          found = false
          for c in *latin.chars_of suffix
            if latin.is_vowel c
              found = true
              break
          out[#out + 1] = off if found
    out

  -- Applique la césure à l'offset donné : crée le préfixe (spans coupés +
  -- tiret) et remplace la lyric par son suffixe jusqu'à restauration.
  applyHyphenSplit: (self, ctxt, offset) ->
    unless self.unsplitSpans
      saved = {}
      for span in *self.spans
        continue if span == self.connectorSpan
        saved[#saved + 1] = span
      self.unsplitSpans = saved
      self.unsplitText = self.text
      self.unsplitCenterStartIndex = self.centerStartIndex
    saved = self.unsplitSpans
    savedText = self.unsplitText
    prefixSpans = sliceSpans saved, 0, offset
    suffixSpans = sliceSpans saved, offset, js.length16(savedText)
    prefixText = js.slice16 savedText, 0, offset
    suffixText = js.slice16 savedText, offset
    hyphenSpan = TextSpan.new ctxt.syllableConnector
    if #prefixSpans > 0
      hyphenSpan.propertyArray = prefixSpans[#prefixSpans].propertyArray
    prefixSpans[#prefixSpans + 1] = hyphenSpan
    prefix = HyphenPrefix.new ctxt, prefixSpans, prefixText, self.sourceIndex
    self.intraSyllableSplit = offset
    self.spans = suffixSpans
    self.text = suffixText
    self.centerStartIndex -= offset if self.centerStartIndex >= 0
    self\recalculateMetrics ctxt, false
    self.needsLayout = false
    prefix

  revertHyphenSplit: (self, ctxt) ->
    return unless self.unsplitSpans
    self.spans = self.unsplitSpans
    self.text = self.unsplitText
    self.centerStartIndex = self.unsplitCenterStartIndex if self.unsplitCenterStartIndex != nil
    self.unsplitSpans = nil
    self.unsplitText = nil
    self.unsplitCenterStartIndex = nil
    self.intraSyllableSplit = nil
    self\recalculateMetrics ctxt, false
    self.needsLayout = false

  setForceConnector: (self, force) -> self.forceConnector = force and self\allowsConnector!
  setPreventConnector: (self, prevent) -> self.preventConnector = prevent and self\allowsConnector!

  setNeedsConnector: (self, needs, width) ->
    if (needs == true or self.forceConnector) and not self.preventConnector
      self.needsConnector = true
      if width != nil
        self\setConnectorWidth width
      else
        self.bounds.width = self.widthWithoutConnector + self\getConnectorWidth!
      if #self.spans > 0 and self.spans[#self.spans] != self.connectorSpan
        self.spans[#self.spans + 1] = self.connectorSpan
    else
      self\clearConnectorWidth!
      self.needsConnector = false
      self.bounds.width = self.widthWithoutConnector
      span = table.remove self.spans
      if span and span != self.connectorSpan
        self.spans[#self.spans + 1] = span

  setConnectorWidth: (self, width) ->
    self.connectorWidth = width
    self.connectorSpan.textLength = width
    if self.needsConnector
      self.bounds.width = self.widthWithoutConnector + self\getConnectorWidth!

  clearConnectorWidth: (self) ->
    self.connectorWidth = 0
    if self.connectorSpan and js.truthy(self.connectorSpan.textLength)
      self.connectorSpan.textLength = 0

  resetConnector: (self) ->
    needs = js.truthy(self.forceConnector) and not self.preventConnector
    if self.needsConnector == needs and not js.truthy(self.connectorWidth) and self.bounds.width == self.widthWithoutConnector
      return
    last = self.spans[#self.spans]
    self.needsConnector = needs
    if self.needsConnector
      if last and last != self.connectorSpan
        self.spans[#self.spans + 1] = self.connectorSpan
    elseif last and last == self.connectorSpan
      table.remove self.spans
    self\clearConnectorWidth!
    self.bounds.width = self.widthWithoutConnector

  getConnectorWidth: (self) ->
    if js.truthy self.connectorWidth then self.connectorWidth else self.defaultConnectorWidth
  getLeft: (self) -> self.notation.bounds.x + self\leftOffset!
  leftOffset: (self) -> self.bounds.x + (if self\shownVerseNumber! then math.min(0, self.verseNumberX) else 0)

  shownVerseNumber: (self) ->
    (if self.dropCap then nil else self.verseNumber) or self.repeatedVerseNumber

  getRepeatedVerseNumber: (self, ctxt) ->
    if self.verseNumberInEffect and not self.verseNumberCopy
      self.verseNumberCopy = self.verseNumberInEffect\copy ctxt
    self.verseNumberCopy

  placeVerseNumber: (self) ->
    verseNumber = self\shownVerseNumber!
    if verseNumber
      verseNumber.bounds.x = self.bounds.x + self.verseNumberX
      verseNumber.bounds.y = self.bounds.y
    verseNumber

  getRight: (self) -> self.notation.bounds.x + self.bounds.x + self.bounds.width

  -- Drawing.ts:4821
  recalculateMetrics: (self, ctxt, resetNewLines) ->
    resetNewLines = true if resetNewLines == nil
    self\setNeedsConnector!
    TextElement.recalculateMetrics self, ctxt, resetNewLines
    self.verseNumber\recalculateMetrics(ctxt) if self.verseNumber
    self.verseNumberCopy\recalculateMetrics(ctxt) if self.verseNumberCopy
    self.widthWithoutConnector = self.bounds.width
    self\clearConnectorWidth!
    self.defaultConnectorWidth = ctxt.hyphenWidth
    activeLanguage = self.language or ctxt.defaultLanguage
    offset = self.widthWithoutConnector / 2
    x1 = nil
    x2 = nil
    vowelSegmentWidth = self.widthWithoutConnector
    lines = self\getLines!
    lineAt = (index) ->
      result = lines[1]
      for line in *lines
        result = line if line.textStart <= index
      result
    measure = (line, index) ->
      line.xOffset + (if index <= line.start then 0 else self\measureSubstring(ctxt, index, false, true))
    measureOnLine = (index, length) ->
      line = lineAt index
      start = math.min line.end, line.start + index - line.textStart
      { measure(line, start), measure(line, math.min(line.end, start + length)) }
    if self.centerStartIndex >= 0 and (self.centerStartIndex >= js.length16(self.text) or
        self.centerLength < 0 or self.centerStartIndex + self.centerLength > js.length16(self.text))
      self.centerStartIndex = -1
    vowelStart = nil
    if js.length16(self.text) == 0
      if self.dropCap and self.originalText
        offset = ctxt.hyphenWidth / 2
        vowelSegmentWidth = ctxt.hyphenWidth
    elseif self.centerStartIndex >= 0
      vowelStart = self.centerStartIndex
      points = measureOnLine self.centerStartIndex, self.centerLength
      x1, x2 = points[1], points[2]
      offset = (x1 + x2) / 2
      vowelSegmentWidth = x2 - x1
    else
      if self.lyricType != LyricType.Directive
        startIndex = js.lastindexof16(self.text, " ") + 1
        if startIndex > 0 and not R.test(letterRegex, js.slice16(self.text, startIndex))
          startIndex = 0
        textStartIndex = startIndex
        elisions = {}
        index = 0
        for span in *self.spans
          endIndex = index + js.length16 span.text
          if js.arr_includes(span.activeTags, "e") and endIndex > startIndex
            if index <= startIndex
              startIndex = endIndex
            else
              elisions[#elisions + 1] = { index: index, endIndex: endIndex }
          index = endIndex
        ignore = {}
        for range in *elisions
          ignore[#ignore + 1] = { index: range.index - startIndex, endIndex: range.endIndex - startIndex }
        result = nil
        if ctxt.lyricCentering == "syllable"
          result = { found: true, startIndex: 0, length: js.length16(self.text) }
        elseif ctxt.lyricCentering == "firstletter"
          first = js.chars(self.text)[1]
          result = { found: true, startIndex: 0, length: js.length16(first) }
        else
          result = activeLanguage\findVowelSegment self.text, startIndex, ignore
        if result.found != true
          startIndex = textStartIndex
          match = R.exec_at letterRunRegex, js.slice16(self.text, startIndex), 0
          if match
            result.startIndex = startIndex + match.index
            result.length = js.length16 match.text
          else
            result.startIndex = startIndex
            result.length = js.length16(self.text) - startIndex
        vowelStart = result.startIndex
        points = measureOnLine result.startIndex, result.length
        x1, x2 = points[1], points[2]
        offset = (x1 + x2) / 2
        vowelSegmentWidth = x2 - x1
    self.vowelSegmentStart = vowelStart
    self.vowelSegmentWidth = vowelSegmentWidth
    self.protrusionWidth = 0
    protrusionIndex = if self.protrusion then math.max(0, self.protrusion.textIndex - (if self.dropCap then 1 else 0)) else 0
    if self.protrusion and protrusionIndex < js.length16(self.text) and
        not (self\allowsConnector! and not self.preventConnector)
      factor = self.protrusion.factor
      factor = ctxt.defaultProtrusionFactor if factor == nil
      line = lineAt protrusionIndex
      lineIndex = js.arr_indexof lines, line
      before = {}
      for i = 1, lineIndex
        b = lines[i]
        before[#before + 1] = measure b, b.end
      offsets = {}
      for each in *lines
        offsets[#offsets + 1] = each.xOffset
      start = js.jsmax(measureOnLine(protrusionIndex, 0)[1], unpack(before)) - js.jsmin(unpack(offsets))
      self.protrusionWidth = js.jsmax(0, math.min(1, factor)) * (self.widthWithoutConnector - start)
    self.bounds.x = -offset
    self.bounds.y = 0
    self.origin.x = offset

  -- Drawing.ts:4995
  generateDropCap: (self, ctxt) ->
    return self.dropCap if self.dropCap
    self\unwrap!
    if ordered_get(self.spans[1]\mergedProperties!, "font-family") == ordered_get(ctxt.specialCharProperties, "font-family")
      return nil
    dropCapSpan = self.spans[1]\clone!
    first = js.charat16 dropCapSpan.text, 0
    dropCapSpan.text = unicode.upper first
    dropCapLowerCase = unicode.lower dropCapSpan.text
    return nil if dropCapSpan.text == dropCapLowerCase
    if js.arr_includes dropCapSpan.activeTags, "sc"
      dropCapSpan.text = dropCapLowerCase
    dropCap = (if ctxt.dropCapImage then D.DropCapImage else D.DropCap).new ctxt, "", self.sourceIndex
    self.dropCap = dropCap
    dropCap.spans = { dropCapSpan }
    m = R.exec_at dropCapStartRegex, self.sourceGabc, 0
    dropCapSourceGabcLength = js.length16 m.text
    dropCap.sourceGabc = js.slice16 self.sourceGabc, 0, dropCapSourceGabcLength
    self.sourceIndex = (self.sourceIndex or 0 / 0) + js.length16(dropCap.sourceGabc)
    self.sourceGabc = js.slice16 self.sourceGabc, dropCapSourceGabcLength
    self.spans[1].text = js.slice16 self.spans[1].text, 1
    self.text = js.slice16 self.text, 1
    self.centerStartIndex -= 1
    dropCap

  removeDropCap: (self, ctxt) ->
    return unless self.dropCap
    self\setFirstWordStyles ctxt, nil
    self.sourceIndex = (self.sourceIndex or 0 / 0) - js.length16(self.dropCap.sourceGabc)
    self.sourceGabc = self.dropCap.sourceGabc .. self.sourceGabc
    self.centerStartIndex += 1
    self.dropCap = nil
    self\generateLyricSpans ctxt

  generateLyricSpans: (self, ctxt) ->
    self\generateSpansFromText ctxt, (ctxt.textStyles.lyric.prefix or "") .. (self.openStyles or "") .. self.originalText
    self\shiftSpansPastOpenStyles!
    self\applyRubricColor ctxt

  -- Numéro de verset qui suit immédiatement un signe ℣./℟. (« ℣. 2. Qui »,
  -- « ℟. ij. ») : rubrique comme le signe, coloré avec lui dans la police des
  -- paroles ; le texte chanté du même span (« Qui ») reste noir. Un span déjà
  -- rempli (<c>, signe) n'est pas retouché. Voir exsurge/rubrics.moon.
  applyVerseNumberColor: (self, ctxt) ->
    out = {}
    i = 1
    while i <= #self.spans
      span = self.spans[i]
      out[#out + 1] = span
      nextSpan = self.spans[i + 1]
      if nextSpan and isVerseSignSpan(ctxt, span) and not spanHasFill(nextSpan)
        length = rubrics.verseNumberLength nextSpan.text
        if length and length > 0
          properties = {}
          for dict in *nextSpan.propertyArray
            properties[#properties + 1] = dict
          properties[#properties + 1] = A "fill", ctxt.rubricColor, "class", "rubric"
          prefix = nextSpan\clone!
          prefix.text = js.slice16 nextSpan.text, 0, length
          prefix.propertyArray = properties
          prefix.propertiesVersion = nil
          out[#out + 1] = prefix
          if length < js.length16 nextSpan.text
            suffix = nextSpan\clone!
            suffix.text = js.slice16 nextSpan.text, length
            suffix.index = nextSpan.index + length
            out[#out + 1] = suffix
          i += 1
      i += 1
    self.spans = out

  -- Rubriques (« Ps. », « T. P. », « ij. », « Non repetitur. »…) : on colore à
  -- la gravure les passages italiques qui forment une rubrique entière, sans
  -- toucher au texte ni à l'italique du transcripteur. Les paroles chantées de
  -- la même syllabe restent noires ; un <c> explicite (déjà rempli) n'est pas
  -- recoloré. Voir exsurge/rubrics.moon et docs/agents/rubrics.md.
  applyRubricColor: (self, ctxt) ->
    return if ctxt.rubric_italics == false
    self\applyVerseNumberColor ctxt
    items = {}
    for span in *self.spans
      props = span\mergedProperties!
      items[#items + 1] = {
        span: span
        text: span.text
        italic: property_of(props, "font-style") == "italic"
        filled: property_of(props, "fill") != nil
      }
    ranges = rubrics.ranges items, self.textOnly
    return if #ranges == 0
    spans = {}
    position = 0
    index = 1
    for item in *items
      span = item.span
      spanEnd = position + js.length16 span.text
      while index <= #ranges and spanEnd > ranges[index].end
        index += 1
      if index <= #ranges and position >= ranges[index].start and spanEnd <= ranges[index].end and
          js.length16(span.text) > 0 and not item.filled
        properties = {}
        for dict in *span.propertyArray
          properties[#properties + 1] = dict
        properties[#properties + 1] = A "fill", ctxt.rubricColor, "class", "rubric"
        span.propertyArray = properties
        span.propertiesVersion = nil
      spans[#spans + 1] = span
      position = spanEnd
    self.spans = spans

  shiftSpansPastOpenStyles: (self) ->
    length = js.length16 self.openStyles or ""
    if length != 0
      for span in *self.spans
        span.index = math.max 0, span.index - length

  -- Drawing.ts:5063
  setFirstWordStyles: (self, ctxt, part) ->
    hasProperties = (style) -> js.truthy(style) and #style > 0
    styles = {}
    initialStyle = nil
    if part
      styles = { ctxt.firstWordStyle }
      if part == "syllable"
        styles[#styles + 1] = ctxt.firstSyllableStyle
        initialStyle = ctxt.firstSyllableInitialStyle
      filtered = {}
      for style in *styles
        filtered[#filtered + 1] = style if hasProperties style
      styles = filtered
      if initialStyle and not hasProperties(initialStyle)
        initialStyle = nil
    applied = self.firstWordStyles or {}
    same = #applied == #styles + 1
    if same
      for i = 1, #styles
        same = false if applied[i] != styles[i]
      same = false if applied[#styles + 1] != initialStyle
    return false if same
    return false if #applied == 0 and #styles == 0 and not initialStyle
    if #applied > 0
      dropCap = self.dropCap
      self.dropCap = nil
      self\generateLyricSpans ctxt
      self.dropCap = dropCap
      if self.dropCap
        self.spans[1].text = js.slice16 self.spans[1].text, 1
        self.text = js.slice16 self.text, 1
    if #styles > 0 or initialStyle
      self.firstWordStyles = {}
      for style in *styles
        self.firstWordStyles[#self.firstWordStyles + 1] = style
      self.firstWordStyles[#self.firstWordStyles + 1] = initialStyle
    else
      self.firstWordStyles = nil
    return true unless self.firstWordStyles
    self\unwrap!
    spans = {}
    for span in *self.spans
      if span == self.connectorSpan
        continue
      propertyArray = {}
      for style in *styles
        propertyArray[#propertyArray + 1] = style
      for dict in *span.propertyArray
        propertyArray[#propertyArray + 1] = dict
      if initialStyle and js.length16(span.text) > 0
        initial = js.chars(span.text)[1]
        initialSpan = span\clone!
        initialSpan.text = initial
        initialSpan.propertyArray = {}
        for style in *styles
          initialSpan.propertyArray[#initialSpan.propertyArray + 1] = style
        initialSpan.propertyArray[#initialSpan.propertyArray + 1] = initialStyle
        for dict in *span.propertyArray
          initialSpan.propertyArray[#initialSpan.propertyArray + 1] = dict
        spans[#spans + 1] = initialSpan
        initialStyle = nil
        continue if js.length16(span.text) == js.length16(initial)
        span = span\clone!
        span.text = js.slice16 span.text, js.length16(initial)
        span.index += js.length16 initial
        span.newLine = nil
        span.newLineSet = false
        span.wrappedSpace = nil
      else
        span = span\clone!
      span.propertyArray = propertyArray
      spans[#spans + 1] = span
    self.spans = spans
    true

  getCssClasses: (self) ->
    classes = if self.lyricType == LyricType.Directive then "directive " else ""
    classes .. TextElement.getCssClasses(self)

  getExtraStyleProperties: (self, ctxt) ->
    props = TextElement.getExtraStyleProperties self, ctxt
    if self.lyricType == LyricType.Directive and ctxt.autoColor == true
      out = copy_props props
      put out, "fill", ctxt.rubricColor
      props = out
    props
}

-- Drawing.ts:5153
VerseNumber = oop.extend TextElement, {
  init: (self, ctxt, text, sourceIndex) ->
    TextElement.init self, ctxt, (ctxt.textStyles.lyric.prefix or "") .. text,
      ((c) -> c.textStyles.lyric.font), ((c) -> c.textStyles.lyric.size),
      "start", sourceIndex, text, TextTypes.lyric
    self.gabcText = text
  copy: (self, ctxt, sourceIndex) -> getmetatable(self).new ctxt, self.gabcText, sourceIndex
  getCssClasses: (self) -> "verseNumber " .. TextElement.getCssClasses(self)
}

-- Drawing.ts:5218
choralSignStaffPosition = (note, positionHint) ->
  staffPosition = 0
  if positionHint == MarkingPositionHint.Below
    offset = -1
    staffPosition = note.staffPosition + 2 * offset
    staffPosition += if js.jsmod(staffPosition, 2) == 0 then 0.3 else 1
  else
    offset = 1
    staffPosition = note.staffPosition + 2 * offset
    staffPosition += if js.jsmod(staffPosition, 2) == 0 then 0.3 else -0.4
  staffPosition

-- Drawing.ts:5182
ChoralSign = oop.extend TextElement, {
  init: (self, ctxt, text, note, sourceIndex) ->
    TextElement.init self, ctxt, (ctxt.textStyles.choralSign.prefix or "") .. text,
      ((c) -> c.textStyles.choralSign.font), TextTypes.choralSign.size,
      "start", sourceIndex, text, TextTypes.choralSign
    self.positionHint = MarkingPositionHint.Default
    self.note = note
  performLayout: (self, ctxt) ->
    self\recalculateMetrics ctxt
    self.bounds.x = self.note.bounds.x + math.max(0, (ctxt.staffInterval - self.bounds.width) / 2)
    self.bounds.y = ctxt\calculateHeightFromStaffPosition(choralSignStaffPosition(self.note, self.positionHint)) + self.origin.y
}

-- Drawing.ts:5239
NabcChoralSign = oop.extend ChantLayoutElement, {
  init: (self, nabcText, note, sourceIndex) ->
    ChantLayoutElement.init self
    self.nabc = nabcText
    self.items = nabc.parseNabc nabcText
    self.note = note
    self.sourceIndex = sourceIndex
    self.positionHint = MarkingPositionHint.Default
  performLayout: (self, ctxt) ->
    font = ctxt.nabcFonts[1]
    self.neumes = if font then NabcNeumes.new(ctxt, self.items, 0, font) else nil
    unless self.neumes
      self.bounds = Rect.new!
      return
    neumes = self.neumes
    neumes\moveBy self.note.bounds.x + math.max(0, (ctxt.staffInterval - neumes.bounds.width) / 2) - neumes.bounds.x
    neumes\setBaseline ctxt\calculateHeightFromStaffPosition(choralSignStaffPosition(self.note, self.positionHint))
    self.bounds = neumes.bounds\clone!
  createSvgFragment: (self, ctxt) -> if self.neumes then self.neumes\createSvgFragment(ctxt) else ""
}

-- Drawing.ts:5289
AboveLinesText = oop.extend TextElement, {
  init: (self, ctxt, text, notation, sourceIndex) ->
    TextElement.init self, ctxt, (ctxt.textStyles.al.prefix or "") .. text,
      ((c) -> c.textStyles.al.font), ((c) -> c.textStyles.al.size),
      "start", sourceIndex, text, TextTypes.al
    self.notation = notation
    self.padding = ctxt.staffInterval / 2
  -- Annotation au-dessus de la portée (<alt>) : jamais chantée, c'est une
  -- rubrique du livre, gravée en rouge comme dans le GR. Voir rubrics.moon.
  getExtraStyleProperties: (self, ctxt) ->
    props = TextElement.getExtraStyleProperties self, ctxt
    if ctxt.rubric_italics != false and rubrics.isRubricText self.text, false
      out = copy_props props
      put out, "fill", ctxt.rubricColor
      props = out
    props
}

-- Drawing.ts:5325
TranslationText = oop.extend TextElement, {
  init: (self, ctxt, text, notation, sourceIndex) ->
    gabcSource = text
    anchor = "start"
    if text == "/"
      text = ""
      anchor = "end"
    else
      text = (ctxt.textStyles.translation.prefix or "") .. text
    TextElement.init self, ctxt, text,
      ((c) -> c.textStyles.translation.font), ((c) -> c.textStyles.translation.size),
      anchor, sourceIndex, gabcSource, TextTypes.translation
    self.notation = notation
    self.padding = ctxt.staffInterval / 2
}

-- Drawing.ts:5368
DropCap = oop.extend TextElement, {
  init: (self, ctxt, text, sourceIndex) ->
    TextElement.init self, ctxt, (ctxt.textStyles.dropCap.prefix or "") .. text,
      ((c) -> c.textStyles.dropCap.font), ((c) -> c.textStyles.dropCap.size),
      "middle", sourceIndex, text, TextTypes.dropCap
    self.fontSize = (c) -> self.sizeForLines or c.textStyles.dropCap.size
    self.padding = ctxt.staffInterval * ctxt.textStyles.dropCap.padding
  measureAtSize: (self, ctxt, size) ->
    if size then self.sizeForLines = size else self.sizeForLines = nil
    self\recalculateMetrics ctxt
  fitBoundsToLetter: (self, ctxt) ->
    strategy = ctxt.textMeasuringStrategy
    span = self.spans[1]
    return unless span and (strategy == TextMeasuringStrategy.Svg or strategy == TextMeasuringStrategy.Canvas)
    h = self.fontSize(ctxt) * 0.7
    self.origin.y = h
    self.bounds.height = h
  getExtraStyleProperties: (self, ctxt) ->
    properties = TextElement.getExtraStyleProperties self, ctxt
    return properties unless self.sizeForLines
    out = copy_props properties
    put out, "font-size", js.numstr(self.sizeForLines) .. "px"
    out
  -- Nombre de lignes de portée mises en retrait par la lettrine.
  linesBesideCount: (self, ctxt) ->
    lines = math.floor ctxt.dropCapLines
    lines = 1 unless lines >= 0 and lines < math.huge
    math.max 1, lines
  -- Retrait gauche de la ligne lineIndex (0-based) : la boîte de la lettrine.
  indentForLine: (self, lineIndex) -> self.bounds.width + self.padding * 2
  -- Abscisse du centre de la lettrine par rapport à la page.
  placementX: (self, staffLeft) -> staffLeft / 2
  -- Marge de la première ligne de texte sous la lettrine (centrage).
  paddingLeftFor: (self, staffLeft) -> (staffLeft - self.bounds.width) / 2
  -- La première ligne peut-elle commencer sous la lettrine ?
  textBesideDropCap: false
  -- La taille se règle-t-elle même sur une seule ligne ?
  fitToOneLine: false
}

-- Lettrine image : même boîte et même placement que la lettrine texte, mais
-- le fragment SVG est une image et le retrait de chaque ligne suit le contour
-- du masque. L'image est décodée par l'hôte (gabc_env.load_image) :
-- { width, height, rows, href }, rows étant le masque binaire de l'encre et
-- href l'URL SVG (chemin ou data:image/png;base64,...).

-- Encre d'un pixel de masque (même convention que gabc_dropcap) et bord droit
-- de l'encre d'une ligne.
dropcap_is_ink = (value) ->
  if type(value) == "number"
    return value > 0
  elseif type(value) == "string"
    return value != "" and value != "." and value != " "
  value and true or false

row_rightmost = (row, width) ->
  return 0 unless row
  for x = width, 1, -1
    return x if dropcap_is_ink row[x]
  0

-- Décalage { value, unit } en unités SVG : « staff » en interlignes de portée,
-- « svg » tel quel, « fraction » de la base (largeur ou hauteur dessinée).
resolve_dropcap_offset = (spec, base, staff_interval) ->
  return 0 unless spec
  value = spec.value or 0
  if spec.unit == "fraction"
    return value * (base or 0)
  elseif spec.unit == "svg"
    return value
  value * (staff_interval or 0)

DropCapImage = oop.extend DropCap, {
  init: (self, ctxt, text, sourceIndex) ->
    DropCap.init self, ctxt, text, sourceIndex
    self.image = ctxt.dropCapImage
    width = self.image and self.image.width
    height = self.image and self.image.height
    self.aspect = if width and height and height > 0 then width / height else nil
    self.margin = ctxt.dropCapImageMargin or self.padding
    self.lineIndents = nil
    self.indentsKey = nil
    -- Échelle et décalages du dessin, et le contexte où consigner le
    -- débordement à gauche (updateIndents n'a pas de contexte en argument).
    self.drawScale = ctxt.dropCapImageScale or 1
    self.drawX = ctxt.dropCapImageX
    self.drawY = ctxt.dropCapImageY
    self.staffInterval = ctxt.staffInterval or 0
    self.ctxt = ctxt
  measureAtSize: (self, ctxt, size) ->
    DropCap.measureAtSize self, ctxt, size
    -- Boîte de l'image : du haut du dessin à la ligne de base (origin.y).
    self.bounds.height = self.origin.y
    self.bounds.width = self.bounds.height * self.aspect if self.aspect
    self.indentsKey = nil
  fitBoundsToLetter: (self, ctxt) ->
    DropCap.fitBoundsToLetter self, ctxt
    self.bounds.width = self.bounds.height * self.aspect if self.aspect
    self.indentsKey = nil
  fitToOneLine: true
  textBesideDropCap: true
  linesBesideCount: (self, ctxt) ->
    lines = ctxt.dropCapImageHeight
    unless lines
      lines = math.floor ctxt.dropCapLines
      lines = 1 unless lines >= 0 and lines < math.huge
    math.max 1, (math.ceil lines)
  placementX: (self, staffLeft) -> self.padding + self.bounds.width / 2
  paddingLeftFor: (self, staffLeft) -> 0
  -- Géométrie réellement dessinée : bounds et origin restent ceux de la
  -- boîte ajustée aux lignes ; seuls le dessin et les retraits suivent
  -- l'échelle et les décalages.
  drawnGeometry: (self) ->
    scale = self.drawScale or 1
    height = self.bounds.height * scale
    {
      scale: scale
      width: self.bounds.width * scale
      height: height
      origin: self.origin.y * scale
      left: self.padding +
        resolve_dropcap_offset(self.drawX, self.bounds.width * scale, self.staffInterval)
      yoffset: resolve_dropcap_offset(self.drawY, height, self.staffInterval)
    }
  updateIndents: (self) ->
    geometry = self\drawnGeometry!
    key = table.concat {
      geometry.height, self.linesBeside, self.margin,
      geometry.scale, geometry.left, geometry.yoffset,
    }, "|"
    return if self.indentsKey == key
    self.indentsKey = key
    self.lineIndents = {}
    return unless self.image and self.image.rows and geometry.height > 0
    image_height = self.image.height or #self.image.rows
    return if image_height <= 0
    image_width = self.image.width or (self.image.rows[1] and #self.image.rows[1]) or 0
    image_scale = geometry.height / image_height
    lines = self.linesBeside or 1
    band = image_height / lines
    -- Un décalage y positif descend l'image : les bandes remontent d'autant.
    shift = geometry.yoffset / image_scale
    -- Les systèmes ne sont pas forcément répartis régulièrement dans
    -- l'image : chaque bande est élargie pour qu'une ligne dont l'étendue
    -- franchit une frontière dégage encore l'encre de la bande voisine.
    overlap = band * 0.1
    self.ctxt.leftOverflow = math.max self.ctxt.leftOverflow, -geometry.left
    for band_index = 1, lines
      lower = (band_index - 1) * band - shift - overlap
      upper = band_index * band - shift + overlap
      y0 = math.max(1, math.floor(lower) + 1)
      y1 = math.min(image_height, math.ceil(upper))
      -- Sous la dernière ligne couverte il n'y a plus de bande : garder
      -- toutes les lignes restantes pour que la dernière dégage le bas.
      if band_index == lines
        y1 = image_height
      rightmost = 0
      for y = y0, y1
        x = row_rightmost self.image.rows[y], image_width
        if x > rightmost
          rightmost = x
      if rightmost > 0
        -- Retrait depuis le bord gauche du système : gauche de l'image,
        -- largeur d'encre, marge. Borné à 0 : le texte ne commence jamais
        -- à gauche du cadre.
        self.lineIndents[band_index] = math.max(0,
          geometry.left + rightmost * image_scale + self.margin)
      else
        self.lineIndents[band_index] = 0
  indentForLine: (self, lineIndex) ->
    self\updateIndents!
    self.lineIndents[lineIndex + 1] or 0
  createSvgFragment: (self, ctxt) ->
    return "" unless self.image and self.image.href and self.bounds.width > 0
    geometry = self\drawnGeometry!
    ctxt.leftOverflow = math.max ctxt.leftOverflow, -geometry.left
    ctxt.dropcapCenter = geometry.left + geometry.width / 2
    ctxt.dropcapGeometry = {
      x: geometry.left
      y: self.bounds.y - geometry.origin + geometry.yoffset
      width: geometry.width
      height: geometry.height
    }
    QuickSvg.createFragment "image", A(
      "x", geometry.left,
      "y", self.bounds.y - geometry.origin + geometry.yoffset,
      "width", geometry.width,
      "height", geometry.height,
      "xlink:href", self.image.href,
      "class", "dropCapImage"), ""
}

-- Drawing.ts:5448
TitleTextElement = oop.extend TextElement, {
  init: (self, ctxt, text, fontFamily, fontSize, textAnchor, sourceIndex, sourceGabc, textType, measure) ->
    TextElement.init self, ctxt, text, fontFamily, fontSize, textAnchor, sourceIndex, sourceGabc, textType, measure
}

-- Drawing.ts:5478
CenteredTitle = oop.extend TitleTextElement, {
  init: (self, ctxt, text, key, sourceIndex) ->
    TitleTextElement.init self, ctxt, (ctxt.textStyles[key].prefix or "") .. text,
      ((c) -> c.textStyles[key].font), ((c) -> c.textStyles[key].size),
      "middle", sourceIndex, text, TextTypes[key]
    self.padding = (c) -> (js.parsefloat(c.textStyles[key].padding) or 1) * c.textStyles[key].size / 3
}

Supertitle = oop.extend CenteredTitle, {
  init: (self, ctxt, text, sourceIndex) -> CenteredTitle.init self, ctxt, text, "supertitle", sourceIndex
}
Title = oop.extend CenteredTitle, {
  init: (self, ctxt, text, sourceIndex) -> CenteredTitle.init self, ctxt, text, "title", sourceIndex
}
Subtitle = oop.extend CenteredTitle, {
  init: (self, ctxt, text, sourceIndex) -> CenteredTitle.init self, ctxt, text, "subtitle", sourceIndex
}

-- Drawing.ts:5515
TextLeftRight = oop.extend TitleTextElement, {
  init: (self, ctxt, text, type, sourceIndex) ->
    TitleTextElement.init self, ctxt, (ctxt.textStyles.leftRight.prefix or "") .. text,
      ((c) -> c.textStyles.leftRight.font), ((c) -> c.textStyles.leftRight.size),
      (if type == "textLeft" then "start" else "end"), sourceIndex, text, TextTypes.leftRight, false
    self.extraClass = if type == "textLeft" then "textLeft" else "textRight"
    self.headerKey = if type == "textLeft" then "text-left" else "text-right"
    self.padding = (c) -> (js.parsefloat(c.textStyles.leftRight.padding) or 1) * c.textStyles.leftRight.size / 5
    self\recalculateMetrics ctxt
  getCssClasses: (self) -> self.extraClass .. " " .. TextElement.getCssClasses(self)
}

-- Drawing.ts:5547
Annotation = oop.extend TextElement, {
  -- L'annotation du mode suit la couleur des lignes de portée quand elle est
  -- imposée. La couleur va sur chaque span : MuPDF ne lit pas le style du
  -- <text> extérieur, seulement celui des tspans.
  init: (self, ctxt, text, elementIndex) ->
    TextElement.init self, ctxt, (ctxt.textStyles.annotation.prefix or "") .. text,
      ((c) -> c.textStyles.annotation.font), ((c) -> c.textStyles.annotation.size),
      "middle", nil, text, TextTypes.annotation
    self.elementIndex = elementIndex if type(elementIndex) == "number"
    self.padding = ctxt.staffInterval * ctxt.textStyles.annotation.padding
    self.dominantBaseline = "hanging"
    if ctxt.annotationColor
      for span in *self.spans
        span.propertyArray[#span.propertyArray + 1] = A "fill", ctxt.annotationColor
      -- Les métriques ont déjà mis les propriétés en cache : invalider.
      ctxt\clearTextCache!
  letterBounds: (self, ctxt) ->
    strategy = ctxt.textMeasuringStrategy
    if strategy == TextMeasuringStrategy.OpenTypeJS
      return nil unless ctxt.fontDictionary
    else
      return nil
    if strategy == TextMeasuringStrategy.Svg
      return nil
    { top: -self.origin.y, bottom: self.bounds.height - self.origin.y }
  -- Une ligne d'annotation appartenant à un groupe (Annotations) reçoit ici
  -- le décalage du groupe, que seule updateBounds applique ailleurs ; avec une
  -- lettrine image, elle se centre sur l'image réellement dessinée. Les bounds
  -- sont rendus après le dessin : rien ne change durablement.
  createSvgFragment: (self, ctxt) ->
    x, y = self.bounds.x, self.bounds.y
    group = self.annotationsGroup
    if group
      self.bounds.x = x + group.bounds.x
      self.bounds.y = y + group.bounds.y
    if ctxt.dropcapCenter != nil
      self.bounds.x = ctxt.dropcapCenter
    -- L'annotation peut déborder plus à gauche que la lettrine.
    ctxt.leftOverflow = math.max ctxt.leftOverflow, self.bounds.width / 2 - self.bounds.x
    fragment = TextElement.createSvgFragment self, ctxt
    self.bounds.x = x
    self.bounds.y = y
    fragment
}

-- Drawing.ts:5594
Annotations = oop.extend ChantLayoutElement, {
  init: (self, ctxt, ...) ->
    ChantLayoutElement.init self
    self.annotations = {}
    for i = 1, select "#", ...
      self.annotations[i] = Annotation.new ctxt, select(i, ...), i - 1
    pads = {}
    for annotation in *self.annotations
      pads[#pads + 1] = annotation.padding
      -- Chaque ligne retrouve son groupe au dessin (voir
      -- Annotation.createSvgFragment).
      annotation.annotationsGroup = self
    self.padding = js.jsmax unpack(pads)
  updateBounds: (self, multiplier) ->
    multiplier = 1 if not multiplier
    for annotation in *self.annotations
      annotation.bounds.x += self.bounds.x * multiplier
      annotation.bounds.y += self.bounds.y * multiplier
  recalculateMetrics: (self, ctxt) ->
    self.bounds.x = 0
    self.bounds.y = 0
    self.bounds.width = 0
    self.bounds.height = 0
    self.origin.x = 0
    self.origin.y = 0
    byLetters = not (self.lineHeight or ctxt.textStyles.annotation.lineHeight)
    y = 0
    lettersBottom = 0
    for i = 1, #self.annotations
      annotation = self.annotations[i]
      annotation\recalculateMetrics ctxt
      fontSize = annotation.fontSize(ctxt) * (annotation.resize or 1)
      letters = if byLetters then annotation\letterBounds(ctxt) else nil
      if letters and i > 1
        y = lettersBottom + fontSize * ctxt.textStyles.annotation.separation - letters.top
      self.bounds.width = math.max self.bounds.width, annotation.bounds.width
      annotation.bounds.y += y
      if i == 1
        self.origin.y = annotation.origin.y
      self.bounds.height = math.max self.bounds.height, self.origin.y + y - annotation.origin.y + annotation.bounds.height
      if letters
        lettersBottom = y + letters.bottom
      else
        for span in *annotation.spans
          if span.newLine
            y += annotation\lineBreakHeight ctxt, span
        y += fontSize * (self.lineHeight or annotation\lineSpacing(ctxt))
  createSvgFragment: (self, ctxt) ->
    result = {}
    for annotation in *self.annotations
      result[#result + 1] = annotation\createSvgFragment ctxt
    table.concat result
}

-- Drawing.ts:5736
lastLayoutId = 0
newLayoutId = -> lastLayoutId += 1

-- Drawing.ts:5746
ChantNotationElement = oop.extend ChantLayoutElement, {
  className: "ChantNotationElement"
  init: (self) ->
    ChantLayoutElement.init self
    self.leadingSpace = 0.0
    self.trailingSpace = DefaultTrailingSpace
    self.keepWithNext = false
    self.needsLayout = true
    self.lyrics = {}
    self.score = nil
    self.line = nil
    self.visualizers = {}

  hasLyrics: (self) -> #self.lyrics != 0

  getAllLyricsLeft: (self) ->
    return self.bounds\right! if #self.lyrics == 0
    x = 1.7976931348623157e308
    for lyric in *self.lyrics
      if lyric
        x = math.min x, lyric\leftOffset!
    self.bounds.x + x

  getAllLyricsRight: (self) ->
    return self.bounds.x if #self.lyrics == 0
    x = -math.huge
    for lyric in *self.lyrics
      if lyric
        x = math.max x, lyric.bounds.x + lyric.bounds.width
    self.bounds.x + x

  addVisualizer: (self, element) ->
    unless element.ignoreBounds
      if self.bounds\isEmpty!
        self.bounds = element.bounds\clone!
      else
        self.bounds\union element.bounds
    self.visualizers[#self.visualizers + 1] = element

  prependVisualizer: (self, element) ->
    if self.bounds\isEmpty!
      self.bounds = element.bounds\clone!
    else
      self.bounds\union element.bounds
    table.insert self.visualizers, 1, element

  parsedNabc: (self) ->
    return nil unless self.nabc
    read = self.readNabc
    unless read and #read.nabc == #self.nabc
      same = read != nil
      if same
        for i = 1, #self.nabc
          same = false if read.nabc[i] != self.nabc[i]
      unless same
        copy = {}
        for i = 1, #self.nabc
          copy[i] = self.nabc[i]
        read = { nabc: copy, items: {} }
        for i = 1, #self.nabc
          read.items[i] = nabc.parseNabc self.nabc[i]
        self.readNabc = read
    read.items

  -- Drawing.ts:5922
  performLayout: (self, ctxt) ->
    self.layoutId = newLayoutId!
    if js.is_callable self.trailingSpace
      self.calculatedTrailingSpace = self.trailingSpace ctxt
    else
      self.calculatedTrailingSpace = self.trailingSpace
    self.visualizers = {}
    self.bounds = Rect.new math.huge, math.huge, -math.huge, -math.huge
    for lyric in *self.lyrics
      lyric\recalculateMetrics ctxt
    if self.alText
      for text in *self.alText
        text\recalculateMetrics ctxt
    if self.translationText
      for text in *self.translationText
        text\recalculateMetrics ctxt
    parsed = self\parsedNabc!
    if parsed and #ctxt.nabcFonts > 0
      self.nabcNeumes = {}
      for voice = 1, math.min(2, #parsed)
        items = parsed[voice]
        visibility = ctxt.nabcVisibility[voice] or "visible"
        if #items == 0 or visibility == "invisible"
          self.nabcNeumes[voice] = nil
        else
          font = ctxt.nabcFonts[voice] or ctxt.nabcFonts[1]
          self.nabcNeumes[voice] = NabcNeumes.new ctxt, items, voice - 1, font, visibility == "phantom"
      any = false
      for n in *self.nabcNeumes
        any = true if n
      self.nabcNeumes = nil unless any
    else
      self.nabcNeumes = nil

  resetDependencies: (self) -> nil

  finishLayout: (self, ctxt) ->
    self.bounds.x = 0
    self.layoutTrailingSpace = self.calculatedTrailingSpace
    self\alignLyrics ctxt
    self.needsLayout = false

  alignLyrics: (self, ctxt) ->
    language = (self.lyrics[1] and self.lyrics[1].language) or ctxt.defaultLanguage
    if language.centerNeume
      for lyric in *self.lyrics
        if self.bounds.width + ctxt.staffInterval < lyric.vowelSegmentWidth
          lyric.bounds.x = self.bounds.width / 2 - lyric.origin.x
        else
          lyric.bounds.x = self.origin.x - lyric.origin.x
    else
      for lyric in *self.lyrics
        lyric.bounds.x = self.origin.x - lyric.origin.x
    LyricArray.alignVerseNumbers ctxt, self.lyrics

  getSvgProps: (self) ->
    A "class", "ChantNotationElement " .. (self.cssClass or self.className),
      "transform", "translate(" .. js.numstr(self.bounds.x) .. "," .. js.numstr(0) .. ")"

  createSvgFragment: (self, ctxt) ->
    inner = {}
    for lyric in *self.lyrics
      verseNumber = lyric\placeVerseNumber!
      inner[#inner + 1] = verseNumber\createSvgFragment(ctxt) if verseNumber
      inner[#inner + 1] = lyric\createSvgFragment ctxt
    if self.translationText
      for text in *self.translationText
        inner[#inner + 1] = text\createSvgFragment ctxt
    if self.alText
      for text in *self.alText
        inner[#inner + 1] = text\createSvgFragment ctxt
    if self.nabcNeumes
      for n in *self.nabcNeumes
        if n and not n.phantom
          inner[#inner + 1] = n\createSvgFragment ctxt
    if #self.visualizers > 0
      visualizers = {}
      for visualizer in *self.visualizers
        visualizers[#visualizers + 1] = visualizer\createSvgFragment ctxt, self
      inner[#inner + 1] = QuickSvg.createFragment "g", A("class", "Notations"), table.concat(visualizers)
    QuickSvg.createFragment "g", self\getSvgProps!, table.concat(inner)
}

-- Drawing.ts:6116
connectorSpan = TextSpan.new " • "

-- Drawing.ts:6117
mergeAnnotationWithTextLeft = (... ) ->
  result = {}
  for i = 1, select "#", ...
    spans = select i, ...
    if #result > 0
      if spans and #spans > 0
        result[#result + 1] = connectorSpan
        for span in *spans
          result[#result + 1] = span
    elseif spans and #spans > 0
      for span in *spans
        result[#result + 1] = span
  result
D.mergeAnnotationWithTextLeft = mergeAnnotationWithTextLeft
D.DropCap = DropCap
D.DropCapImage = DropCapImage
D.Lyric = Lyric
D.LyricType = LyricType
D.getNeumeFromSvgElem = (score, elem) -> error "DOM non porté"

return {
  :ChantContext, :QuickSvg, :GlyphCode, :CavumGlyphCode, :InclinatumGlyphTurn
  :TextTypes, :TextTypesByClass, :textTypeOrder, :SvgOutputs, :TextMeasuringStrategy
  :LyricTieSpecials, :MarkingPositionHint, :DefaultTrailingSpace, :NabcDimensions
  :porrectusGlyphCode, :porrectusGlyph, :joinFragments, :A, :put
    :cssIdentifier, :escapeAttributeValue, :getFontFilenameForProperties
  :ChantLayoutElement, :SvgShape, :VerticalLineVisualizer, :DividerLineVisualizer
  :NeumeLineVisualizer, :NeumeBeamVisualizer, :VirgaLineVisualizer, :LineaVisualizer
  :GlyphVisualizer, :NabcNeumes, :BraceVisualizer, :RoundBraceVisualizer, :CurlyBraceVisualizer
  :TextSpan, :MarkupStackFrame, :TextElement, :LyricType, :LyricArray, :Lyric, :HyphenPrefix
  :VerseNumber, :ChoralSign, :NabcChoralSign, :AboveLinesText, :TranslationText, :DropCap, :DropCapImage
  :TitleTextElement, :CenteredTitle, :Supertitle, :Title, :Subtitle, :TextLeftRight
  :Annotation, :Annotations, :ChantNotationElement, :newLayoutId, :choralSignStaffPosition
  :markupRegex, :vTagRegex, :capitalTagRegex
  :LYRIC_WIDTH_MIN, :LYRIC_WIDTH_MAX
}
