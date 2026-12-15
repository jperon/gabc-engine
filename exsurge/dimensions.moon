-- Dimensions de mise en page nommées, sur le modèle de GregorioTeX
-- (\grechangedim, \grechangestaffsize, \grechangestafflinethickness).
--
-- Unité canonique des longueurs : l'interligne de portée (distance entre deux
-- lignes de la portée), comme les dimensions « scalable » de Gregorio. Les
-- unités TeX sont converties avec la référence de texlengths.moon (un
-- interligne de portée = 267750 sp) : pt, bp, pc, in, cm, mm, dd, cc, ex, sp.
-- Convention locale : « staff », « si » et « em » valent un interligne de
-- portée (em est ici relatif à la portée, pas la taille de police TeX).
--
-- Les dimensions de type « ratio » sont des multiplicateurs sans unité ; une
-- longueur y est lue comme un nombre d'interlignes de référence (1 = valeur
-- actuelle), et « % » comme un pourcentage. Pour une longueur, « % » est un
-- pourcentage de la valeur par défaut.

tex = require "exsurge.texlengths"

defs = {
  -- \grechangestaffsize : facteur de l'interligne de portée.
  staffsize: {
    gregorio: "\\grechangestaffsize"
    default: 1
    kind: "ratio"
    description: "facteur de la taille de portée (interligne)"
  }
  -- \grechangestafflinethickness : facteur de l'épaisseur des lignes.
  stafflinethickness: {
    gregorio: "\\grechangestafflinethickness"
    default: 1
    kind: "ratio"
    description: "facteur de l'épaisseur des lignes de portée et de neume"
  }
  -- interglyphspace : espace entre glyphes d'un même neume.
  interglyphspace: {
    gregorio: "interglyphspace"
    default: 0.5
    kind: "length"
    description: "espace entre glyphes d'un neume (intraNeumeSpacing)"
  }
  -- intersyllablespacenotes : espace minimal entre syllabes d'un même mot.
  -- En positions de portée (staffInterval = demi-interligne) : 2 = 1 interligne,
  -- le blanc minimal relevé dans le Graduale Romanum de 1961 (Gaudete, GR p. 6,
  -- ~0,85 interligne au plus serré, ~1,07 en médiane ; l'ancien 1,25 ne donnait
  -- que 0,625 interligne).
  intersyllablespacenotes: {
    gregorio: "intersyllablespacenotes"
    default: 2
    kind: "length"
    description: "espace entre syllabes d'un même mot (2 = 1 interligne)"
  }
  -- spaceafterlineclef : espace entre la clé de début de ligne et la note.
  spaceafterlineclef: {
    gregorio: "spaceafterlineclef"
    default: tex.texLengthToStaffIntervals "0.23cm"
    kind: "length"
    description: "espace entre la clé de début de ligne et la première note"
  }
  -- interwordspacenotes : espace minimal entre notes de mots différents.
  interwordspacenotes: {
    gregorio: "interwordspacenotes"
    default: 0.5
    kind: "length"
    description: "espace entre mots"
  }
  -- alterationspace : espace entre une altération et le glyphe suivant.
  alterationspace: {
    gregorio: "alterationspace"
    default: 1
    kind: "length"
    description: "espace après une altération (bémol, bécarre)"
  }
  -- spaceabovelines : espace au-dessus de la portée.
  spaceabovelines: {
    gregorio: "spaceabovelines"
    default: 2
    kind: "length"
    description: "espace minimal au-dessus de la portée"
  }
  -- spacelinestext : espace entre la portée et le texte des paroles.
  spacelinestext: {
    gregorio: "spacelinestext"
    default: 1
    kind: "length"
    description: "espace entre la portée et les paroles"
  }
  -- Pas de nom Gregorio : espace ajouté entre deux systèmes.
  spacebetweensystems: {
    gregorio: nil
    default: 1.5
    kind: "length"
    description: "espace ajouté entre deux systèmes"
  }
  -- Pas de nom Gregorio : extension maximale d'une ligne justifiée.
  maxextraspace: {
    gregorio: nil
    default: 0.5
    kind: "length"
    description: "extension maximale d'une ligne justifiée"
  }
  -- afterinitialshift : espace autour de la lettrine.
  afterinitialshift: {
    gregorio: "afterinitialshift"
    default: 1
    kind: "length"
    description: "espace autour de la lettrine"
  }
  -- Pas de nom Gregorio : échelle de la lettrine texte.
  dropcapscale: {
    gregorio: nil
    default: 4
    kind: "ratio"
    description: "taille de la lettrine texte, en multiple de la taille du texte"
  }
  -- Pas de nom Gregorio : marge de l'annotation du mode.
  annotationpadding: {
    gregorio: nil
    default: 1
    kind: "length"
    description: "marge de l'annotation au-dessus de la lettrine"
  }
  -- annotationseparation : espace entre deux lignes d'annotation.
  annotationseparation: {
    gregorio: "annotationseparation"
    default: 0.25
    kind: "length"
    description: "espace entre deux lignes d'annotation"
  }
  -- Pas de nom Gregorio : débord des lignes supplémentaires.
  ledgerlineoverhang: {
    gregorio: nil
    default: 1.0157
    kind: "length"
    description: "débord des lignes supplémentaires"
  }
  -- Pas de nom Gregorio : débord des lignes supplémentaires du custos.
  custosledgerlineoverhang: {
    gregorio: nil
    default: 0.6347
    kind: "length"
    description: "débord des lignes supplémentaires du custos"
  }
  -- Pas de nom Gregorio : part compressible d'un espace de justification.
  condensingtolerance: {
    gregorio: nil
    default: 0.3
    kind: "ratio"
    description: "part compressible d'un espace de justification"
  }
  -- Pas de nom Gregorio : recul du signe de verset (℣., ℟.) vers la barre
  -- ou la clé précédente, en fraction de la largeur du signe. 0 = aucun recul.
  versesignretreat: {
    gregorio: nil
    default: 0.75
    kind: "ratio"
    description: "recul du signe de verset (℣., ℟.) sous la barre précédente, en fraction de sa largeur"
  }
  -- bar@... : espaces autour des barres, en interlignes de portée du moteur.
  -- Valeurs de gregoriotex-gsp-default.tex (base du skip, en cm) ; la
  -- sélection par type de barre est dans exsurge/signs.moon.
  ["bar@virgula"]: {
    gregorio: "bar@virgula"
    default: tex.texLengthToStaffIntervals "0.1823cm"
    kind: "length"
    description: "espace autour d'une virgula (`)"
  }
  ["bar@virgula@short"]: {
    gregorio: "bar@virgula@short"
    default: tex.texLengthToStaffIntervals "0.13cm"
    kind: "length"
    description: "espace autour d'une virgula, notes graves"
  }
  ["bar@virgulaparen"]: {
    gregorio: "bar@virgulaparen"
    default: tex.texLengthToStaffIntervals "0.1823cm"
    kind: "length"
    description: "espace autour d'une virgula entre parenthèses"
  }
  ["bar@virgulaparen@short"]: {
    gregorio: "bar@virgulaparen@short"
    default: tex.texLengthToStaffIntervals "0.13cm"
    kind: "length"
    description: "espace autour d'une virgula parenthésée, notes graves"
  }
  ["bar@minimis"]: {
    gregorio: "bar@minimis"
    default: tex.texLengthToStaffIntervals "0.1823cm"
    kind: "length"
    description: "espace autour d'une divisio minimis (^)"
  }
  ["bar@minimis@short"]: {
    gregorio: "bar@minimis@short"
    default: tex.texLengthToStaffIntervals "0.12cm"
    kind: "length"
    description: "espace autour d'une divisio minimis, notes graves"
  }
  ["bar@minima"]: {
    gregorio: "bar@minima"
    default: tex.texLengthToStaffIntervals "0.1823cm"
    kind: "length"
    description: "espace autour d'une divisio minima (,)"
  }
  ["bar@minima@short"]: {
    gregorio: "bar@minima@short"
    default: tex.texLengthToStaffIntervals "0.12cm"
    kind: "length"
    description: "espace autour d'une divisio minima, notes graves"
  }
  ["bar@minimaparen"]: {
    gregorio: "bar@minimaparen"
    default: tex.texLengthToStaffIntervals "0.1823cm"
    kind: "length"
    description: "espace autour d'une divisio minima entre parenthèses"
  }
  ["bar@minimaparen@short"]: {
    gregorio: "bar@minimaparen@short"
    default: tex.texLengthToStaffIntervals "0.12cm"
    kind: "length"
    description: "espace autour d'une divisio minima parenthésée, notes graves"
  }
  ["bar@minor"]: {
    gregorio: "bar@minor"
    default: tex.texLengthToStaffIntervals "0.1823cm"
    kind: "length"
    description: "espace autour d'une divisio minor (;)"
  }
  ["bar@dominican"]: {
    gregorio: "bar@dominican"
    default: tex.texLengthToStaffIntervals "0.1823cm"
    kind: "length"
    description: "espace autour d'une barre dominicaine"
  }
  ["bar@maior"]: {
    gregorio: "bar@maior"
    default: tex.texLengthToStaffIntervals "0.1823cm"
    kind: "length"
    description: "espace autour d'une divisio maior (:)"
  }
  ["bar@finalis"]: {
    gregorio: "bar@finalis"
    default: tex.texLengthToStaffIntervals "0.1823cm"
    kind: "length"
    description: "espace autour d'une divisio finalis (::) au milieu du chant"
  }
  ["bar@finalfinalis"]: {
    gregorio: "bar@finalfinalis"
    default: tex.texLengthToStaffIntervals "0.29169cm"
    kind: "length"
    description: "espace autour de la divisio finalis finale (::)"
  }
}

trim = (s) -> (s\match "^%s*(.-)%s*$") or s

-- « staff », « si » et « em » sont l'interligne de portée ; la chaîne vide
-- garde l'unité canonique.
is_staff_unit = (unit) ->
  unit == "" or unit == "staff" or unit == "si" or unit == "em"

invalid_value = (name, value) ->
  error "gabc: valeur invalide « #{value} » pour la dimension #{name}", 0

unknown_unit = (name, unit) ->
  error "gabc: unité inconnue « #{unit} » pour la dimension #{name}", 0

-- Valeur d'une dimension : nombre (unité canonique) ou chaîne avec unité.
parse = (name, value, def) ->
  kind = def.kind or "length"
  switch type value
    when "number"
      value
    when "string"
      s = trim value
      pct = s\match "^([+-]?[%d%.%,]+)%s*%%$"
      if pct
        n = tonumber (pct\gsub ",", ".")
        invalid_value name, value unless n
        return if kind == "length" then def.default * n / 100 else n / 100
      num, unit = s\match "^([+-]?[%d%.%,]+)%s*([%a]*)$"
      unless num
        -- Formes TeX étendues : « 10 true pt », « 3pt plus 1pt ».
        converted = tex.texLengthToStaffIntervals s
        return converted if converted
        invalid_value name, value
      n = tonumber (num\gsub ",", ".")
      invalid_value name, value unless n
      unit = unit\lower!
      return n if is_staff_unit unit
      converted = tex.texLengthToStaffIntervals "#{num}#{unit}"
      unknown_unit name, unit unless converted
      converted
    else
      invalid_value name, value

-- Copie des valeurs par défaut.
defaults = ->
  values = {}
  for name, def in pairs defs
    values[name] = def.default
  values

-- Applique des valeurs à un contexte : part des valeurs déjà posées sur
-- ctxt.dimensions (ou des défauts), valide les noms et les unités, puis
-- laisse le contexte recalculer ses métriques.
apply = (ctxt, overrides) ->
  values = defaults!
  if ctxt.dimensions
    for name, value in pairs ctxt.dimensions
      values[name] = value
  if overrides != nil
    unless type(overrides) == "table"
      error "gabc: dimensions doit être une table", 0
    for name, value in pairs overrides
      def = defs[name]
      unless def
        error "gabc: dimension inconnue « #{name} » (voir docs/agents/dimensions.md)", 0
      values[name] = parse name, value, def
  ctxt.dimensions = values
  ctxt\refreshDimensions! if ctxt.refreshDimensions
  values

return { :defs, :defaults, :parse, :apply }
