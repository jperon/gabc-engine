-- Rubriques : texte non chanté mêlé aux paroles (« Ps. », « T. P. », « ij. »,
-- « Non repetitur. », « Hic genuflectitur. »…). Le GABC les balise en
-- italique, mais l'italique sert aussi à des fragments chantés (« vir<i>tú</i>tis »,
-- « o<i>ra</i> pro nobis ») : la détection ne peut donc pas être « tout <i> ».
-- Voir docs/agents/rubrics.md.
--
-- La règle est générique, sans liste d'abréviations : un passage italique isolé
-- (mot entier) est une rubrique s'il a la forme d'une rubrique entière
-- (ponctuation finale . : ; , éventuellement suivie de fermetures, comme dans
-- « (Non repetitur.) ») ou s'il ne porte aucune note (texte attaché à une barre
-- ou à un groupe vide, qui n'est pas chanté). Un fragment accroché à un mot
-- chanté n'est jamais une rubrique.

js = require "exsurge.js"
R = require "exsurge.regex"

tagRegex = R.compile [==[<[^<>]*>]==], "g"
braceRegex = R.compile [==[[{}]]==], "g"
leadingSpaceRegex = R.compile [==[^\s]+]==], ""
trailingSpaceRegex = R.compile [==[\s+$]==], ""
-- Fermetures et espaces qui suivent la ponctuation d'une rubrique :
-- « (Non repetitur.) » finit par « . » avant la parenthèse fermante.
closingRegex = R.compile [==[[\)\]\}\s]+$]==], ""
rubricEndRegex = R.compile [==[[.:;,]$]==], ""
letterRegex = R.compile [==[^[a-záéíóúýäëïöüÿàèìòùỳāēīōūȳăĕĭŏŭ]]==], "i"

-- Signe de verset en tête d'un texte (℣, ℟, Ɽ).
verseSignRegex = R.compile [==[^[℣℟Ɽ]]==], ""
-- Numéro de verset : chiffres arabes ou romains (j compris, forme « ij. »),
-- suivis d'un point, éventuellement précédés d'espaces.
verseNumberRegex = R.compile [==[^\s*(?:\d+|[ivxlcdmj]+)\.]==], "i"

-- Texte balises retirées (`<i>Ps.</i>` -> `Ps.`).
stripTags = (text) -> R.replace tagRegex, text, ""

-- Texte nu d'une rubrique : balises retirées, accolades de centrage retirées
-- (elles disparaissent aussi à la gravure), espaces de bord retirés.
plainRubric = (text) ->
  t = stripTags text
  t = R.replace braceRegex, t, ""
  t = R.replace leadingSpaceRegex, t, ""
  R.replace trailingSpaceRegex, t, ""

-- Vrai si un passage déjà en italique a la forme d'une rubrique entière.
-- `textOnly` : le passage ne porte aucune note (texte attaché à une barre ou à
-- un groupe vide), donc il n'est pas chanté, quelle que soit sa forme.
isRubricText = (text, textOnly) ->
  t = plainRubric text
  return false if t == ""
  return true if textOnly
  t = R.replace closingRegex, t, ""
  R.test rubricEndRegex, t

-- Plages { start, end } (0-based, fin exclue, unités UTF-16 comme les spans) à
-- colorer comme rubrique dans une parole. `items` : spans ordonnés
-- { text, italic, filled } ; `textOnly` : la notation de la parole n'a pas de
-- notes (voir isRubricText).
ranges = (items, textOnly) ->
  full = table.concat [item.text for item in *items]
  out = {}
  position = 0
  i = 1
  while i <= #items
    unless items[i].italic
      position += js.length16 items[i].text
      i += 1
      continue
    start = position
    while i <= #items and items[i].italic
      position += js.length16 items[i].text
      i += 1
    finish = position
    run = js.slice16 full, start, finish
    continue if plainRubric(run) == ""
    -- Mot entier : un fragment accroché à un mot chanté n'est pas une rubrique.
    before = if start > 0 then js.charat16(full, start - 1) else nil
    after = if finish < js.length16(full) then js.charat16(full, finish) else nil
    continue if before and R.test letterRegex, before
    continue if after and R.test(letterRegex, after) and not R.test(rubricEndRegex, plainRubric(run))
    if isRubricText run, textOnly
      out[#out + 1] = { start: start, end: finish }
  out

-- Signe de verset en tête du texte (℣, ℟ ou Ɽ), ou nil.
verseSign = (text) ->
  m = R.exec_at verseSignRegex, text, 0
  m and m.text

-- Longueur du numéro de verset qui suit immédiatement un signe de verset
-- (espaces compris), ou nil : « ℣. 2. », « ℟. ij. ». Le numéro est une
-- rubrique comme le signe et se colore avec lui.
verseNumberLength = (text) ->
  m = R.exec_at verseNumberRegex, text, 0
  m and js.length16 m.text

return { :stripTags, :plainRubric, :isRubricText, :ranges, :verseSign, :verseNumberLength }
