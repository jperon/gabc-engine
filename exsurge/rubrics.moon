-- Rubriques implicites : abréviations latines que le transcripteur balise en
-- italique mais qui ne font pas partie du texte chanté (« Ps. », « T. P. »,
-- « ij. », « Ant. »…). Elles ne sont pas des `Directive` au sens d'exsurge
-- (texte entier `i+j`, `*`, `†` ou nombre), donc elles restaient noires.
-- Voir docs/agents/rubrics.md.
--
-- La détection est volontairement fermée : liste exhaustive, uniquement en
-- tête de parole (après les signes de chœur `*`, `†`, `+` et les espaces),
-- et le caractère suivant doit être une fin de mot. Une abréviation non
-- reconnue reste noire plutôt que de colorer du texte chanté.

js = require "exsurge.js"
R = require "exsurge.regex"

-- Du plus long au plus court : la première correspondance gagne
-- (« Extra T. P. » avant « T. P. »).
abbreviations = {
  "Extra T. P.", "T. P.", "In fine", "Resp.", "Ant.", "Ps.", "ij.", "Or.", "℣.", "℟.", "vel"
}

letterRegex = R.compile [==[^[a-záéíóúýäëïöüÿàèìòùỳāēīōūȳăĕĭŏŭ]]==], "i"
tagRegex = R.compile [==[<[^<>]*>]==], "g"
-- Signes de chœur et espaces qui peuvent précéder la rubrique dans la parole.
headingRegex = R.compile [==[^[\s*†+]+]==], ""

-- Texte balises retirées (`<i>Ps.</i>` -> `Ps.`).
stripTags = (text) -> R.replace tagRegex, text, ""

-- Intervalle { start, end } (0-based, fin exclue, en unités UTF-16 comme les
-- spans) de la rubrique implicite en tête de `text`, ou nil. `text` doit être
-- donné balises retirées.
headRange = (text) ->
  return nil if text == nil
  return nil unless type(text) == "string"
  heading = R.exec_at headingRegex, text, 0
  start = if heading then js.length16(heading.text) else 0
  n = js.length16 text
  for abbr in *abbreviations
    len = js.length16 abbr
    if n - start >= len and js.slice16(text, start, start + len) == abbr
      rest = js.slice16 text, start + len
      if js.length16(rest) == 0 or not R.test(letterRegex, js.charat16(rest, 0))
        return { start: start, end: start + len }
  nil

return { :abbreviations, :stripTags, :headRange }
