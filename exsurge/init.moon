-- Public entry point of the port, matching tools/ref/svg.mjs: the fake font is
-- the contract documented in README.md and docs/agents/port.md.
--
-- render_svg returns (svg, lines) where lines is a list of {top, bottom} per
-- ChantLine, in SVG units, for pagination without cutting a staff.

js = require "exsurge.js"
Gabc = require "exsurge.gabc"
Drawing = require "exsurge.drawing"
Chant = require "exsurge.chant"
Text = require "exsurge.text"
Core = require "exsurge.core"
Markings = require "exsurge.markings"
Signs = require "exsurge.signs"
Neumes = require "exsurge.neumes"
Titles = require "exsurge.titles"
LedgerLines = require "exsurge.ledgerlines"

-- The fake font: advanceWidth = 500 * UTF-16 length, bbox {0, 700, 900}.
fakeFont =
  unitsPerEm: 1000
  layout: (text) ->
    { advanceWidth: 500 * js.length16(text), bbox: { minX: 0, maxY: 700, height: 900 } }

-- the options of svg.mjs, applied to the context before the GABC is parsed
applyOptions = (ctxt, opts) ->
  return unless opts
  -- Dimensions nommées (voir exsurge/dimensions.moon) : appliquées en premier,
  -- les options suivantes (lettrine, NABC…) lisent les valeurs recalculées.
  ctxt\setDimensions opts.dimensions if opts.dimensions
  -- Paroles : condensation horizontale et interlettrage, avant tout calcul
  -- de largeur (la largeur du tiret de syllabe en dépend). `lyricWidthScaleBounds`
  -- (facultatif) élargit la plage admise pour la recherche targetlines.
  if opts.lyricWidthScale != nil
    ctxt\setLyricWidthScale opts.lyricWidthScale, opts.lyricWidthScaleBounds
  ctxt\setLyricLetterSpacing opts.lyricLetterSpacing if opts.lyricLetterSpacing != nil
  -- Annotation au-dessus de la lettrine : facteur de taille (défaut 1).
  ctxt\setAnnotationScale opts.annotationScale if opts.annotationScale != nil
  if opts.nabcFont
    ctxt.nabcFonts = { require "exsurge.nabc.#{opts.nabcFont}" }
  ctxt.nabcFonts = opts.nabcFonts if opts.nabcFonts
  ctxt.nabcAlignment = opts.nabcAlignment if opts.nabcAlignment != nil
  ctxt.nabcVisibility = opts.nabcVisibility if opts.nabcVisibility != nil
  ctxt.lineBreaking = opts.lineBreaking if opts.lineBreaking != nil
  ctxt.barBreakPreference = opts.barBreakPreference if opts.barBreakPreference != nil
  -- Glouton sans ligne étalée : refuser une coupure au-delà du plafond
  -- d'étirement (défaut true, voir docs/agents/linebreaking.md).
  ctxt.greedyStretchLimit = opts.greedyStretchLimit if opts.greedyStretchLimit != nil
  -- Justification entre syllabes, bornée (voir docs/agents/linebreaking.md).
  ctxt.justifyBetweenSyllables = opts.justifyBetweenSyllables if opts.justifyBetweenSyllables != nil
  -- Césure intra-syllabe (extension locale, défaut false) : coupe une syllabe
  -- GABC à une frontière latine avant sa voyelle centrée ; le neume reste avec
  -- la partie droite, le préfixe termine la ligne précédente suivi d'un tiret.
  hyph = if opts.hyphenate_within_syllables != nil
    opts.hyphenate_within_syllables
  else
    opts.hyphenateWithinSyllables
  ctxt.hyphenateWithinSyllables = hyph if hyph != nil
  -- Veuve finale (voir docs/agents/linebreaking.md) : activée par défaut,
  -- seuil en neumes ou en largeur relative, compression maximale par espace.
  ctxt.avoidFinalWidow = opts.avoidFinalWidow if opts.avoidFinalWidow != nil
  ctxt.widowNeumes = opts.widowNeumes if opts.widowNeumes != nil
  ctxt.widowWidth = opts.widowWidth if opts.widowWidth != nil
  ctxt.widowMaxCompression = opts.widowMaxCompression if opts.widowMaxCompression != nil
  ctxt.alwaysDrawConnector = opts.alwaysDrawConnector if opts.alwaysDrawConnector != nil
  ctxt.hyphenThreshold = opts.hyphenThreshold if opts.hyphenThreshold != nil
  ctxt.explicitSpanSpaces = opts.explicitSpanSpaces if opts.explicitSpanSpaces != nil
  -- Apparence de l'astérisque de chœur (taille, descente) : {} rétablit le
  -- caractère brut de la police du texte, comme exsurge amont.
  ctxt.asteriskProperties = opts.asteriskProperties if opts.asteriskProperties != nil
  -- Extension locale : la largeur réelle des paroles (astérisque de chœur)
  -- compte dans le bord droit du système et dans les espaces compressibles.
  ctxt.keepLyricsWithinStaffRight = opts.keepLyricsWithinStaffRight if opts.keepLyricsWithinStaffRight != nil
  -- Extension locale : espace minimal « // » avant les barres de division.
  -- Absent = false, soit le rendu d'exsurge amont à l'identique.
  ctxt.minimumDividerSpace = opts.minimumDividerSpace if opts.minimumDividerSpace != nil
  ctxt.unisonBreakBehavior = opts.unisonBreakBehavior if opts.unisonBreakBehavior != nil
  ctxt.unbreakableSyllableNotes = opts.unbreakableSyllableNotes if opts.unbreakableSyllableNotes != nil
  ctxt.unbreakableInitialNotes = opts.unbreakableInitialNotes if opts.unbreakableInitialNotes != nil
  ctxt.unbreakableFinalNotes = opts.unbreakableFinalNotes if opts.unbreakableFinalNotes != nil
  -- Rubriques implicites (« Ps. », « T. P. », « ij. »…) : colorées comme <c>
  -- à la gravure (défaut true), sans réécriture du GABC ; false les laisse
  -- noires. Voir docs/agents/rubrics.md.
  ctxt.rubric_italics = opts.rubric_italics if opts.rubric_italics != nil
  -- Taille des annotations au-dessus de la portée (<alt>) : multiple du corps
  -- des paroles (défaut 1, même corps). Voir docs/agents/rubrics.md.
  if opts.rubricAltScale != nil
    ctxt.rubricAltScale = opts.rubricAltScale
    if ctxt.textStyles.al and ctxt.textStyles.lyric
      ctxt.textStyles.al.size = ctxt.textStyles.lyric.size * opts.rubricAltScale
      ctxt\clearTextCache!
  -- Couleur des lignes de portée et des lignes supplémentaires : source
  -- unique des accents rouges (rubriques <c>, astérisques de chœur,
  -- annotation du mode). Le noir, défaut du contexte, n'est pas réécrit sur
  -- les lignes mais noircit les accents ; sans option, rien ne change.
  if opts.staff_line_color
    color = opts.staff_line_color
    ctxt.staffLineColor = color if color != "#000" and color != "#000000"
    ctxt\setAccentColor color
  -- Couleur de l'annotation seule (« 8 » du mode au-dessus de la lettrine) :
  -- lignes de portée, rubriques et astérisques gardent leur couleur. Après
  -- staff_line_color, elle l'emporte sur l'accent qu'il aurait posé.
  if opts.annotation_color
    ctxt.annotationColor = opts.annotation_color
    ctxt\clearTextCache!
  ctxt.dropCapLines = opts.dropCapLines if opts.dropCapLines != nil
  -- Lettrine image : image déjà décodée par l'hôte ({ width, height, rows,
  -- href }), hauteur facultative en lignes, marge en interlignes de portée,
  -- puis échelle et décalages du dessin ({ value, unit }, voir DropCapImage).
  ctxt.dropCapImage = opts.dropCapImage if opts.dropCapImage
  ctxt.dropCapImageHeight = opts.dropCapImageHeight if opts.dropCapImageHeight
  ctxt.dropCapImageMargin = opts.dropCapImageMargin * ctxt.staffInterval if opts.dropCapImageMargin
  ctxt.dropCapImageScale = opts.dropCapImageScale if opts.dropCapImageScale != nil
  ctxt.dropCapImageX = opts.dropCapImageX if opts.dropCapImageX != nil
  ctxt.dropCapImageY = opts.dropCapImageY if opts.dropCapImageY != nil
  ctxt.modeNumberSystem = opts.mode_number_system if opts.mode_number_system
  ctxt.translationCentering = opts.translationCentering if opts.translationCentering != nil
  ctxt.eolCustos = opts.eolCustos if opts.eolCustos != nil
  ctxt.minSyllablesLastLine = opts.minSyllablesLastLine if opts.minSyllablesLastLine != nil
  ctxt.minNotesLastLine = opts.minNotesLastLine if opts.minNotesLastLine != nil
  ctxt\setStaffHeight opts.staffHeight[1], opts.staffHeight[2] if opts.staffHeight
  if opts.hyphenThird
    ctxt\updateHyphenWidth!
    ctxt.minLyricWordSpacing = ctxt.hyphenWidth / 3

-- Vertical extent of each laid-out ChantLine in SVG coordinates. The line
-- group is translated by line.bounds.y and its content starts at
-- notationBounds.y (local), so the top is the sum of the two.
line_extents = (score) ->
  out = {}
  for line in *score.lines
    nb = line.notationBounds
    top = line.bounds.y + (nb and nb.y or 0)
    height = nb and nb.height or line.bounds.height
    out[#out + 1] = { top: top, bottom: top + height }
  out

-- gabc.render_svg(source, width, opts) -> SVG string, as svg.mjs makes it.
-- opts:
--   font            mesure du texte (contrat {unitsPerEm, layout})
--   font_family     famille CSS/SVG (défaut « Fake »)
--   font_dictionary styles Regular/Italic/Bold/BoldItalic (défaut Regular=font)
--   text_size       taille de base, avant text_scale (défaut 16)
--   text_scale      facteur du réglage « texte » (défaut 1)
--   staff_interval  intervalle de portée à 100 %, en unités SVG
--   note_scale      facteur du réglage « notes » (défaut 1)
--   nabc_scale      facteur du réglage « neumes NABC » (défaut 1)
--   nabcFont        police NABC (« gregall », « gresgmodern », « grelaon »)
--   lineBreaking    « optimal » pour les sauts choisis sur tout le score
--   greedyStretchLimit  en glouton, refuser une coupure qui laisse la ligne
--                   étirée au-delà de staffInterval × maxextraspace et
--                   remonter à une coupure antérieure (défaut true)
--   avoidFinalWidow  évite un dernier système réduit à un reliquat (défaut
--                   true) ; widowNeumes (défaut 1), widowWidth (0.15) et
--                   widowMaxCompression (0.5) en règlent les seuils
--   barBreakPreference  préférence de coupure après une barre : 0 = pénalité
--                   fixe d'exsurge (-200), 1 (défaut) = graduée par type,
--                   au-delà = préférence renforcée (voir
--                   docs/agents/linebreaking.md)
--   justifyBetweenSyllables  points de justification à tous les écarts entre
--                   syllabes (intra-mot compris) et autour des barres,
--                   répartition intégrale de l'espace ; défaut false, à
--                   éviter en mode « optimal »
--   hyphenate_within_syllables  césure à l'intérieur d'une syllabe GABC à une
--                   frontière latine avant sa voyelle centrée (défaut false) ;
--                   le neume reste avec la partie droite, le préfixe terminant
--                   la ligne précédente suivi d'un tiret
--   minimumDividerSpace  espace minimal « // » avant les barres de division
--                   (extension locale, défaut false : rendu amont exact)
--   unisonBreakBehavior  « breakable » rétablit l'ancien comportement (couper
--                   entre deux notes de même hauteur) ; défaut : insécable
--   unbreakableSyllableNotes / unbreakableInitialNotes / unbreakableFinalNotes
--                   seuils de \gresetunbreakablesyllablenotes (défauts 6/4/4)
--   useDropCap, width, relayoutWidths et les réglages de contexte du corpus
--   annotation      texte (ou liste de deux textes) au-dessus de la lettrine
--   mode            mode à écrire au-dessus de la lettrine si annotation est absent
--   mode_modifier, mode_differentia  suffixes du mode (voir Gabc.modeText)
--   mode_number_system  « arabic » pour des chiffres arabes (défaut exsurge : romain)
--   staff_line_color  couleur CSS des lignes de portée et supplémentaires
--   rubric_italics  colorer les rubriques implicites (« Ps. », « T. P. »,
--                   « ij. »…) comme <c>, sans réécrire le GABC (défaut true ;
--                   voir docs/agents/rubrics.md)
--   annotation_color  couleur CSS de l'annotation seule (mode au-dessus de
--                   la lettrine), sans toucher aux lignes ni aux accents
--   dimensions      dimensions nommées, noms GregorioTeX (voir
--                   exsurge/dimensions.moon et docs/agents/dimensions.md)
-- Sans opts, le rendu suit les défauts du port (police factice) ; les
-- dimensions et options nommées permettent de s'en écarter.
place_annotation = (score, ctxt, opts) ->
  return unless opts
  texts = {}
  annotation = opts.annotation
  if type(annotation) == "table"
    for text in *annotation
      texts[#texts + 1] = text if text and text != ""
  elseif annotation and annotation != ""
    texts[#texts + 1] = annotation
  if #texts == 0 and opts.mode and opts.mode != ""
    text = Gabc.modeText ctxt, opts.mode, opts.mode_modifier, opts.mode_differentia
    texts[1] = text if text and text != ""
  return if #texts == 0
  if #texts == 1
    score.annotation = Drawing.Annotation.new ctxt, texts[1]
  else
    score.annotation = Drawing.Annotations.new ctxt, unpack texts

render_svg = (source, width, opts) ->
  ctxt = Drawing.ChantContext.new!
  dictionary = opts and opts.font_dictionary
  font = (opts and opts.font) or (dictionary and dictionary.Regular) or fakeFont
  family = (opts and opts.font_family) or "Fake"
  text_size = (opts and opts.text_size) or 16
  text_scale = (opts and opts.text_scale) or 1
  ctxt\setFont family, text_size * text_scale, {}, dictionary or { Regular: font }
  if opts and opts.staff_interval
    note_scale = opts.note_scale or 1
    ctxt\setGlyphScaling (opts.staff_interval * note_scale) / ctxt.glyphPunctumWidth
  -- nabcSize pilote l'unité des neumes et la taille des messages d'erreur
  -- (drawing.moon) : le multiplier après la création du contexte suffit, le
  -- défaut 1 laisse le rendu de l'oracle inchangé.
  nabc_scale = (opts and opts.nabc_scale) or 1
  ctxt.nabcSize *= nabc_scale
  applyOptions ctxt, opts
  mappings = Gabc.createMappingsFromSource ctxt, source
  score = Chant.ChantScore.new ctxt, mappings, js.truthy(opts and opts.useDropCap)
  place_annotation score, ctxt, opts
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  if opts and opts.relayoutWidths
    for relayoutWidth in *opts.relayoutWidths
      score\performLayout ctxt
      score\layoutChantLines ctxt, relayoutWidth
  svg = score\createSvg ctxt
  -- Résultat de cette mise en page : géométrie de la lettrine dessinée et
  -- débordement à gauche, consommés par gabc_engine après le rendu.
  svg, line_extents(score), {
    dropcap_geometry: ctxt.dropcapGeometry
    left_overflow: ctxt.leftOverflow
  }

return {
  :render_svg
  ChantContext: Drawing.ChantContext
  ChantScore: Chant.ChantScore
  GabcHeader: Gabc.GabcHeader
  createMappingsFromSource: Gabc.createMappingsFromSource
  applyHeader: Gabc.applyHeader
  QuickSvg: Drawing.QuickSvg
  :fakeFont
  :Drawing, :Chant, :Text, :Core, :Markings, :Signs, :Neumes, :Titles, :LedgerLines
  :js
}
