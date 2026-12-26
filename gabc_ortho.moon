-- gabc_ortho.moon -- orthographe des livres de 1962 à l'affichage seulement.
--
-- Les sources GregoBase gardent l'orthographe de leur édition (« ejus »,
-- « eúmdem », « cœna »). Ce module convertit le texte au moment du rendu :
-- ni la base, ni le GABC sur disque, ni gabc_norm.text_key ne sont touchés
-- (la recherche dans la base garde donc ses clés).
--
-- Règles (fournies avec la tâche ; à confronter aux éditions de 1962) :
--   a. composés en -jic- (*ejícere* -> *eícere*), puis j -> i ;
--   b. eumdem -> eundem, quemdam -> quendam ; numquam -> nunquam,
--      tamquam -> tanquam, quamquam -> quanquam, umquam -> unquam ;
--   c. préverbes au début du mot (inlumin -> illumin, adpar -> appar,
--      adst -> ast, conlaud -> collaud, subplic -> supplic,
--      obprobri -> opprobri…) ;
--      adsum ne devient assum que devant p ou e (adsúmpsit, adsúmere) ;
--   d. cœl -> cæl, cœn(a/æ…) -> cen, pœnit -> pænit, mœr -> mær,
--      intellig -> intelleg, neglig -> negleg, charit -> carit,
--      sepulchr -> sepulcr, lachrym/lacrym -> lacrim, inclyt -> inclit,
--      syder -> sider, sylv -> silv, hyem -> hiem, quatuor -> quattuor,
--      solenn -> sollemn, redemt -> redempt, temtat -> temptat,
--      contemt -> contempt, (as|con|re|de)sumt -> sumpt,
--      autorit -> auctorit, connubi -> conubi ;
--   e. trémas des hiatus et des noms hébreux : Israël, Michaël, Raphaël,
--      Nicolaë (vocatif), Noë, aër, Ioël, Ismaël, Misaël, poëta, poëma ;
--      Gabriel n'en prend pas : « ie » n'est jamais une ligature ;
--   f. diphtongues restantes : ae -> æ, oe -> œ (áe -> ǽ, óe -> œ́), après les
--      trémas ; œ suivi de U+0301 forme une seule unité accentuée.
--
-- Chaque règle tolère la voyelle accentuée correspondante (á é í ó ú ý, ǽ,
-- œ́) : la comparaison se fait sur une forme canonique d'un octet par caractère.
-- La casse et l'accent aigu sont conservés lors des substitutions.
--
-- Application syllabique : les paroles d'un mot sont réparties sur plusieurs
-- syllabes (une par note). convert_syllables reconstitue le mot, le convertit,
-- puis redistribue caractère par caractère sur les mêmes syllabes : une lettre
-- insérée (quatuor -> quattuor) va dans la syllabe du caractère qui la précède
-- dans la sortie, une lettre supprimée (ejícere -> eícere) disparaît de sa
-- syllabe. Le nombre de syllabes et les notes ne changent jamais.
--
-- Aucune dépendance KOReader, aucun accès disque : module pur, utilisable par
-- le CLI et le rendu.

local *

-- Marqueurs canoniques d'un octet : les règles s'écrivent sur cette forme.
AE = "\1"      -- æ / ǽ
OE = "\2"      -- œ
DIA = "\3"     -- ë (tréma à traiter)
OPAQUE = "\4"  -- autre caractère non latin, jamais apparié

BASE = {}

add_bases = (base, chars) ->
  for c in *chars
    BASE[c] = base

add_bases "a", { "à", "á", "â", "ã", "ä", "å", "ā", "ă" }
add_bases "e", { "è", "é", "ê", "ē", "ĕ" }
add_bases "i", { "ì", "í", "î", "ï", "ī", "ĭ" }
add_bases "o", { "ò", "ó", "ô", "õ", "ö", "ō", "ŏ" }
add_bases "u", { "ù", "ú", "û", "ü", "ū", "ŭ", "ů" }
add_bases "y", { "ý", "ÿ" }
add_bases "c", { "ç" }
add_bases "n", { "ñ" }
-- æ/œ ont un marqueur d'un octet (AE/OE), pas leur forme UTF-8.

-- Voyelles aiguës : l'accent est reporté sur la lettre de remplacement.
-- Chaque entrée : minuscule, majuscule, marqueur canonique de remplacement.
-- œ́ n'a pas de forme précomposée : c'est œ suivi de U+0301.
ACUTE_FORMS = {
  { "á", "Á", "a" }
  { "é", "É", "e" }
  { "í", "Í", "i" }
  { "ó", "Ó", "o" }
  { "ú", "Ú", "u" }
  { "ý", "Ý", "y" }
  { "ǽ", "Ǽ", AE }
  { "œ́", "Œ́", OE }
}

ACUTE_IN = {}
ACUTE_OUT = {}
ACUTE_UP = {}
UPPER_FORMS = {}
for form in *ACUTE_FORMS
  lower, upper, replacement = form[1], form[2], form[3]
  ACUTE_IN[lower] = replacement
  ACUTE_IN[upper] = replacement
  ACUTE_OUT[replacement] = lower
  ACUTE_UP[lower] = upper
  UPPER_FORMS[upper] = true
-- Ligatures et tréma majuscules : pas de minuscule UTF-8 via string.lower.
for c in *{ "Æ", "Œ", "Ë" }
  UPPER_FORMS[c] = true

-- Accent combinant U+0301, rattaché à la voyelle qui le précède.
ACUTE_MARK = "\204\129"
COMPOSE = {
  a: "á", A: "Á", e: "é", E: "É", i: "í", I: "Í"
  o: "ó", O: "Ó", u: "ú", U: "Ú", y: "ý", Y: "Ý"
  ["æ"]: "ǽ", ["Æ"]: "Ǽ", ["œ"]: "œ́", ["Œ"]: "Œ́"
}

-- Formes majuscules que canon_char ne peut pas déduire par string.lower.
CANON_UPPER = {
  ["Æ"]: AE, ["Œ"]: OE, ["Ë"]: DIA, ["Ǽ"]: AE, ["Œ́"]: OE
  ["Á"]: "a", ["É"]: "e", ["Í"]: "i", ["Ó"]: "o", ["Ú"]: "u", ["Ý"]: "y"
}

-- Forme affichable d'un marqueur canonique.
display_char = (canon, upper) ->
  if canon == AE
    upper and "Æ" or "æ"
  elseif canon == OE
    upper and "Œ" or "œ"
  elseif canon == DIA
    upper and "Ë" or "ë"
  elseif upper
    canon\upper!
  else
    canon

is_upper = (raw) -> UPPER_FORMS[raw] or (raw\lower!) != raw

is_letter = (canon) ->
  (canon\match "^[a-z]$") != nil or canon == AE or canon == OE or canon == DIA

-- Forme canonique d'un caractère : un seul octet, minuscule, sans accent.
canon_char = (c) ->
  upper = CANON_UPPER[c]
  return upper if upper
  lower = c\lower!
  return AE if lower == "æ" or lower == "ǽ"
  return OE if lower == "œ" or lower == "œ́"
  return DIA if lower == "ë"
  base = BASE[lower]
  return base if base
  return lower if #lower == 1
  OPAQUE

-- Casse et accent aigu du gabarit reportés sur la lettre de remplacement.
shape = (replacement, template) ->
  upper = is_upper template
  out = display_char replacement, upper
  acute = ACUTE_IN[template]
  if acute and ACUTE_OUT[replacement]
    out = ACUTE_OUT[replacement]
    out = ACUTE_UP[out] or out if upper
  out

insert_raw = (replacement, upper) ->
  display_char replacement, upper

-- Alignement entre l'ancien texte et le remplacement d'une règle : les
-- caractères communs sont ancrés (LCS), puis chaque intervalle entre deux
-- ancres est apparié position par position (substitutions sur place) ; les
-- caractères restants sont insérés ou supprimés. Pour chaque caractère du
-- remplacement : l'indice ancien, ou false quand il est inséré.
lcs_align = (old, new) ->
  n, m = #old, #new
  dp = {}
  for i = 0, n
    dp[i] = {}
    for j = 0, m
      if i == 0 or j == 0
        dp[i][j] = 0
      elseif old[i] == new[j]
        dp[i][j] = dp[i-1][j-1] + 1
      else
        dp[i][j] = math.max dp[i-1][j], dp[i][j-1]
  anchors = {}
  i, j = n, m
  while i > 0 and j > 0
    if old[i] == new[j] and dp[i][j] == dp[i-1][j-1] + 1
      anchors[#anchors + 1] = { i, j }
      i -= 1
      j -= 1
    elseif dp[i-1][j] >= dp[i][j-1]
      i -= 1
    else
      j -= 1
  reversed = {}
  for k = #anchors, 1, -1
    reversed[#reversed + 1] = anchors[k]
  reversed[#reversed + 1] = { n + 1, m + 1 }
  map = {}
  previous_old, previous_new = 0, 0
  for anchor in *reversed
    o, nn = anchor[1], anchor[2]
    gap_old = o - 1 - previous_old
    gap_new = nn - 1 - previous_new
    paired = math.min gap_old, gap_new
    for k = 0, paired - 1
      map[previous_new + 1 + k] = previous_old + 1 + k
    for k = paired, gap_new - 1
      map[previous_new + 1 + k] = false
    map[nn] = o if nn <= m
    previous_old, previous_new = o, nn
  map

plain_of = (tokens) -> table.concat [t.canon for t in *tokens]

span_of = (tokens, first, last) ->
  [tokens[k] for k = first, last]

all_upper = (span) ->
  seen = false
  for token in *span
    continue unless is_letter token.canon
    seen = true
    return false unless is_upper token.raw
  seen

-- Remplacement d'un intervalle : les caractères alignés réutilisent leur
-- unité d'origine, les caractères insérés sont ancrés après la sortie qui les
-- précède (à défaut, avant celle qui les suit).
align_replace = (span, replacement) ->
  old = [t.canon for t in *span]
  new = [replacement\sub(k, k) for k = 1, #replacement]
  map = lcs_align old, new
  upper = all_upper span
  out = {}
  last_unit = nil
  for k = 1, #new
    rc = new[k]
    origin = map[k]
    if origin
      template = span[origin].raw
      unit = span[origin].unit
      raw = if old[origin] == rc then template else shape rc, template
      -- Un caractère déjà inséré par une règle précédente n'a pas d'unité :
      -- il garde son ancre pour ne pas repartir au début du mot.
      if unit
        out[#out + 1] = { unit: unit, raw: raw, canon: rc }
        last_unit = unit
      else
        anchor = span[origin].anchor
        out[#out + 1] = { anchor: anchor, raw: raw, canon: rc }
        last_unit = anchor if anchor
    else
      anchor = last_unit
      unless anchor
        for kk = k + 1, #new
          if map[kk]
            anchor = span[map[kk]].unit
            break
      out[#out + 1] = { anchor: anchor, raw: insert_raw(rc, upper), canon: rc }
  out

replace_span = (tokens, first, last, replacement) ->
  out = {}
  for k = 1, first - 1
    out[#out + 1] = tokens[k]
  for token in *align_replace span_of(tokens, first, last), replacement
    out[#out + 1] = token
  for k = last + 1, #tokens
    out[#out + 1] = tokens[k]
  out

first_letter = (tokens) ->
  for i, token in ipairs tokens
    return i if is_letter token.canon

last_letter = (tokens) ->
  found = nil
  for i, token in ipairs tokens
    found = i if is_letter token.canon
  found

-- Toutes les occurrences littérales, remplacées en une passe.
replace_any = (tokens, pattern, replacement) ->
  plain = plain_of tokens
  ranges = {}
  pos = 1
  while true
    first, last = plain\find pattern, pos, true
    break unless first
    ranges[#ranges + 1] = { first, last }
    pos = last + 1
  return tokens if #ranges == 0
  out = {}
  cursor = 1
  for range in *ranges
    first, last = range[1], range[2]
    for k = cursor, first - 1
      out[#out + 1] = tokens[k]
    for token in *align_replace span_of(tokens, first, last), replacement
      out[#out + 1] = token
    cursor = last + 1
  for k = cursor, #tokens
    out[#out + 1] = tokens[k]
  out

-- Préfixe au début du mot (première lettre).
replace_start = (tokens, pattern, replacement) ->
  first = first_letter tokens
  return tokens unless first
  for k = 0, #pattern - 1
    token = tokens[first + k]
    return tokens unless token and token.canon == pattern\sub(k + 1, k + 1)
  replace_span tokens, first, first + #pattern - 1, replacement

-- Mot entier (le noyau de lettres, ponctuation extérieure ignorée).
replace_whole = (tokens, pattern, replacement) ->
  first = first_letter tokens
  last = last_letter tokens
  return tokens unless first and last
  return tokens unless plain_of(tokens)\sub(first, last) == pattern
  replace_span tokens, first, last, replacement

-- Condition sur le caractère qui suit un motif, à partir de sa position.
replace_cond = (tokens, pattern, allowed, replacement) ->
  plain = plain_of tokens
  pos = 1
  while true
    first = plain\find pattern, pos, true
    break unless first
    last = first + #pattern - 1
    following = tokens[last + 1]
    if following and allowed[following.canon]
      return replace_span tokens, first, last, replacement
    pos = first + 1
  tokens

-- Tréma : seulement sur un e non accentué (ou déjà ë). Un é marque déjà le
-- hiatus et ne doit pas perdre son accent (poéta, Michaélis).
trema_target = (token) ->
  token and (token.raw\lower! == "e" or token.canon == DIA)

replace_trema = (tokens, pattern, replacement) ->
  epos = pattern\find "e", 1, true
  return tokens unless epos
  plain = plain_of tokens
  pos = 1
  while true
    first = plain\find pattern, pos, true
    break unless first
    if trema_target tokens[first + epos - 1]
      return replace_span tokens, first, first + #pattern - 1, replacement
    pos = first + 1
  tokens

replace_start_trema = (tokens, pattern, replacement) ->
  first = first_letter tokens
  return tokens unless first
  for k = 0, #pattern - 1
    token = tokens[first + k]
    return tokens unless token and token.canon == pattern\sub(k + 1, k + 1)
  epos = pattern\find "e", 1, true
  return tokens unless epos and trema_target tokens[first + epos - 1]
  replace_span tokens, first, first + #pattern - 1, replacement

-- Mots où ae/oe est un hiatus (poéta, Michaélis, aër…) : le é de la source y
-- marque le hiatus, pas l'accent de la diphtongue ; il reste sur le e. Ce sont
-- les mots déjà traités par les règles de tréma (TREMA_RULES, plus bas).
is_hiatus = (plain) ->
  for list in *{ TREMA_RULES, START_TREMA_RULES }
    for pair in *list
      return true if plain\sub(1, #pair[1]) == pair[1]
  false

-- f. Diphtongues restantes : ae -> æ, oe -> œ. L'accent du a/o (áes -> ǽs) comme
-- celui du e (saéculum -> sǽculum) est reporté sur la ligature, sauf dans un
-- hiatus (poéta). Les deux lettres doivent être dans la même syllabe :
-- « a|e » coupé par la syllabation est un hiatus de fait.
ligature_rule = (tokens) ->
  plain = plain_of tokens
  i = 1
  while i < #tokens
    first, second = tokens[i], tokens[i + 1]
    -- string.lower ne traite pas le É hors ASCII.
    accented_e = second.raw == "é" or second.raw == "É"
    if (first.canon == "a" or first.canon == "o") and second.canon == "e" and
        (second.raw\lower! == "e" or (accented_e and not is_hiatus plain)) and
        (not first.syllable or not second.syllable or first.syllable == second.syllable)
      replacement = if first.canon == "a" then AE else OE
      tokens = replace_span tokens, i, i + 1, replacement
      if accented_e
        ligature = tokens[i]
        tokens[i] = {
          unit: ligature.unit
          anchor: ligature.anchor
          raw: shape(replacement, second.raw)
          canon: replacement
        }
    i += 1
  tokens

-- a. (ab|ad|con|de|e|in|ob|pro|re|sub|tra)jic -> \1ic
COMPOUND_PREFIXES = { "ab", "ad", "con", "de", "e", "in", "ob", "pro", "re", "sub", "tra" }

replace_compound = (tokens) ->
  first = first_letter tokens
  return tokens unless first
  plain = plain_of tokens
  best = nil
  for prefix in *COMPOUND_PREFIXES
    if plain\sub(first, first + #prefix - 1) == prefix and
        plain\sub(first + #prefix, first + #prefix + 2) == "jic"
      best = prefix if not best or #prefix > #best
  return tokens unless best
  replace_span tokens, first, first + #best + 2, best .. "ic"

-- Marqueurs de motif : ~ œ, ^ æ, ! ë.
expand = (pattern) ->
  ((pattern\gsub "~", OE)\gsub "%^", AE)\gsub "!", DIA

START_RULES = {
  { "inpossib", "impossib" }
  { "inprob", "improb" }
  { "inmacul", "immacul" }
  { "inmortal", "immortal" }
  { "inmund", "immund" }
  { "inmutab", "immutab" }
  { "inplor", "implor" }
  { "inple", "imple" }
  { "inpon", "impon" }
  { "inlumin", "illumin" }
  { "inlust", "illust" }
  { "inrid", "irrid" }
  { "inrog", "irrog" }
  { "inrump", "irrump" }
  { "adpropinqu", "appropinqu" }
  { "adnunti", "annunti" }
  { "adpar", "appar" }
  { "adpet", "appet" }
  { "adpon", "appon" }
  { "adlig", "allig" }
  { "adloqu", "alloqu" }
  { "adrid", "arrid" }
  { "adrog", "arrog" }
  { "adscend", "ascend" }
  { "adscrib", "ascrib" }
  { "adspect", "aspect" }
  { "adspic", "aspic" }
  { "adsist", "assist" }
  { "adst", "ast" }
  { "adtend", "attend" }
  { "adtribu", "attribu" }
  { "conlaud", "collaud" }
  { "conlig", "collig" }
  { "conloc", "colloc" }
  { "conloqu", "colloqu" }
  { "conmend", "commend" }
  { "conmemor", "commemor" }
  { "subplic", "supplic" }
  { "subport", "support" }
  { "obprobri", "opprobri" }
}

ANY_RULES = {
  { "eumdem", "eundem" }
  { "eamdem", "eandem" }
  { "eorumdem", "eorundem" }
  { "earumdem", "earundem" }
  { "quemdam", "quendam" }
  { "quamdam", "quandam" }
  { "quorumdam", "quorundam" }
  { "quarumdam", "quarundam" }
  { "numquam", "nunquam" }
  { "tamquam", "tanquam" }
  { "quamquam", "quanquam" }
  { "umquam", "unquam" }
  { "charissim", "carissim" }
  { "charit", "carit" }
  { "intellig", "intelleg" }
  { "neglig", "negleg" }
  { "c~l", "c^l" }
  { "p~nit", "p^nit" }
  { "m~r", "m^r" }
  { "sepulchr", "sepulcr" }
  { "lachrym", "lacrim" }
  { "lacrym", "lacrim" }
  { "inclyt", "inclit" }
  { "syder", "sider" }
  { "sylv", "silv" }
  { "hyem", "hiem" }
  { "solenn", "sollemn" }
  { "redemt", "redempt" }
  { "temtat", "temptat" }
  { "contemt", "contempt" }
  { "sumt", "sumpt" }
  { "autorit", "auctorit" }
  { "connubi", "conubi" }
}

-- Hiatus : tréma sur la seconde voyelle, avant toute ligature.
TREMA_RULES = {
  { "israel", "isra!l" }
  { "michael", "micha!l" }
  { "raphael", "rapha!l" }
  { "nicolae", "nicola!" }
  { "ioel", "io!l" }
  { "ismael", "isma!l" }
  { "misael", "misa!l" }
  { "noe", "no!" }
  { "poeta", "po!ta" }
  { "poema", "po!ma" }
}

-- « aer » n'est un hiatus qu'en tête de mot : quaerere, haeresis gardent
-- leur diphtongue.
START_TREMA_RULES = {
  { "aer", "a!r" }
}

start_rule = (pattern, replacement) ->
  (tokens) -> replace_start tokens, pattern, replacement

start_trema_rule = (pattern, replacement) ->
  expanded_pattern, expanded_replacement = expand(pattern), expand(replacement)
  (tokens) -> replace_start_trema tokens, expanded_pattern, expanded_replacement

trema_rule = (pattern, replacement) ->
  expanded_pattern, expanded_replacement = expand(pattern), expand(replacement)
  (tokens) -> replace_trema tokens, expanded_pattern, expanded_replacement

any_rule = (pattern, replacement) ->
  (tokens) -> replace_any tokens, expand(pattern), expand(replacement)

RULES = {
  replace_compound
  (tokens) -> replace_any tokens, "j", "i"
}

for pair in *TREMA_RULES
  RULES[#RULES + 1] = trema_rule pair[1], pair[2]

for pair in *START_TREMA_RULES
  RULES[#RULES + 1] = start_trema_rule pair[1], pair[2]

-- La ligature passe avant les règles ~/^ pour que « coeli » -> cœli -> cæli.
RULES[#RULES + 1] = ligature_rule

for pair in *START_RULES
  RULES[#RULES + 1] = start_rule pair[1], pair[2]

for pair in *ANY_RULES
  RULES[#RULES + 1] = any_rule pair[1], pair[2]

RULES[#RULES + 1] = (tokens) -> replace_cond tokens, "c" .. OE .. "n", { a: true, i: true, [AE]: true }, "cen"
RULES[#RULES + 1] = (tokens) -> replace_cond tokens, "adsum", { p: true, e: true }, "assum"
RULES[#RULES + 1] = (tokens) -> replace_whole tokens, "quatuor", "quattuor"

-- Une unité est un caractère convertible ou un fragment opaque (balise,
-- traduction, commentaire) conservé tel quel.
-- Longueur UTF-8 d'après le premier octet.
char_length = (byte) ->
  if byte < 0x80 then 1
  elseif byte < 0xE0 then 2
  elseif byte < 0xF0 then 3
  else 4

parse_units = (text, syllable) ->
  units = {}
  i = 1
  n = #text
  while i <= n
    c = text\sub i, i
    if c == "$"
      units[#units + 1] = { kind: "tag", raw: text\sub(i, math.min(i + 1, n)), syllable: syllable }
      i += 2
    elseif c == "<"
      close = text\find ">", i, true
      if close
        tag = text\sub i, close
        name = tag\match "^<([%w]+)"
        if name and (not tag\match "^</") and
            (name == "alt" or name == "sp" or name == "v")
          ending = text\find "</" .. name .. ">", close + 1, true
          if ending
            tag = text\sub i, ending + #name + 2
            close = ending + #name + 2
        units[#units + 1] = { kind: "tag", raw: tag, syllable: syllable }
        i = close + 1
      else
        units[#units + 1] = { kind: "char", raw: c, syllable: syllable }
        i += 1
    elseif c == "["
      close = text\find "]", i + 1, true
      close = n unless close
      units[#units + 1] = { kind: "tag", raw: text\sub(i, close), syllable: syllable }
      i = close + 1
    elseif c == "%"
      close = text\find "\n", i, true
      close = (close or (n + 1)) - 1
      units[#units + 1] = { kind: "tag", raw: text\sub(i, close), syllable: syllable }
      i = close + 1
    else
      length = char_length text\byte i
      chunk = text\sub i, math.min(i + length - 1, n)
      -- œ (ou une voyelle) suivie de U+0301 : une seule unité accentuée.
      if text\sub(i + length, i + length + 1) == ACUTE_MARK and COMPOSE[chunk]
        chunk = COMPOSE[chunk]
        length += 2
      units[#units + 1] = { kind: "char", raw: chunk, syllable: syllable }
      i += length
  units

-- Convertit une liste d'unités en gardant pour chaque sortie la syllabe de son
-- origine (ou de l'ancre pour un caractère inséré).
convert_units = (units) ->
  sequence = {}
  for index, unit in ipairs units
    if unit.kind == "char"
      sequence[#sequence + 1] = { unit: index, raw: unit.raw, canon: canon_char(unit.raw), syllable: unit.syllable }
  return units if #sequence == 0
  for rule in *RULES
    sequence = rule sequence

  assigned = {}
  inserted = {}
  for token in *sequence
    if token.unit
      assigned[token.unit] = token.raw
    else
      anchor = token.anchor or 0
      inserted[anchor] = inserted[anchor] or {}
      table.insert inserted[anchor], token.raw

  out = {}
  first_syllable = if #units > 0 then units[1].syllable else 1
  for raw in *inserted[0] or {}
    out[#out + 1] = { kind: "char", raw: raw, syllable: first_syllable }
  for index, unit in ipairs units
    if unit.kind == "tag"
      out[#out + 1] = unit
    else
      raw = assigned[index]
      if raw and raw != ""
        out[#out + 1] = { kind: "char", raw: raw, syllable: unit.syllable }
      for extra in *inserted[index] or {}
        out[#out + 1] = { kind: "char", raw: extra, syllable: unit.syllable }
  out

-- Conversion d'un mot simple (éventuellement balisé) : convert_word("Ejus")
-- donne "Eius", convert_word("cœléstis") donne "cæléstis".
convert_word = (word) ->
  units = convert_units parse_units (tostring word), 1
  table.concat [u.raw for u in *units]

-- Conversion d'un mot réparti sur plusieurs syllabes : même nombre de
-- syllabes en sortie, chaque lettre reste dans sa syllabe d'origine.
convert_parts = (texts) ->
  units = {}
  for syllable, text in ipairs texts
    for unit in *parse_units text, syllable
      units[#units + 1] = unit
  units = convert_units units
  by_syllable = {}
  for unit in *units
    by_syllable[unit.syllable] = (by_syllable[unit.syllable] or "") .. unit.raw
  result = {}
  for k = 1, #texts
    result[#result + 1] = by_syllable[k] or ""
  result

-- `|` sépare les versets d'une même syllabe ; ils sont convertis séparément.
split_verses = (text) ->
  parts = {}
  current = {}
  i = 1
  n = #text
  while i <= n
    c = text\sub i, i
    if c == "$"
      current[#current + 1] = text\sub(i, math.min(i + 1, n))
      i += 2
    elseif c == "<" or c == "["
      closing = if c == "<" then ">" else "]"
      close = text\find closing, i + 1, true
      close = n unless close
      current[#current + 1] = text\sub(i, close)
      i = close + 1
    elseif c == "|"
      parts[#parts + 1] = table.concat current
      current = {}
      i += 1
    else
      current[#current + 1] = c
      i += 1
  parts[#parts + 1] = table.concat current
  parts

convert_syllables = (texts) ->
  return texts if #texts == 0
  parts = [split_verses text for text in *texts]
  max_verse = 1
  for verse in *parts
    max_verse = math.max max_verse, #verse
  for verse = 1, max_verse
    indexes = {}
    for k = 1, #texts
      indexes[#indexes + 1] = k if parts[k][verse] != nil
    continue if #indexes == 0
    raw = [parts[k][verse] for k in *indexes]
    converted = convert_parts raw
    for j, k in ipairs indexes
      parts[k][verse] = converted[j]
  [table.concat(p, "|") for p in *parts]

-- Fin de la première ligne %% : en-tête conservé tel quel, corps converti.
split_body = (source) ->
  pos = 1
  while pos <= #source
    newline = source\find "\n", pos, true
    stop = newline or (#source + 1)
    line = source\sub pos, stop - 1
    if line\match "^[ \t]*%%+[ \t\r]*$"
      return source\sub(1, stop), source\sub(stop + 1)
    break unless newline
    pos = newline + 1
  nil, source

-- Fin du groupe de notes ouvert en i (même découpage qu'exsurge : le premier
-- « ) » non échappé par $).
close_group = (body, i) ->
  n = #body
  k = i + 1
  while k <= n
    c = body\sub k, k
    if c == "$"
      k += 2
      continue
    return k if c == ")"
    k += 1
  n

convert_body = (body) ->
  out = {}
  word = {}
  pending = {}
  i = 1
  n = #body

  flush = ->
    return if #word == 0
    texts = [syllable.text for syllable in *word]
    converted = convert_syllables texts
    for k, syllable in ipairs word
      out[#out + 1] = converted[k]
      out[#out + 1] = syllable.group
    word = {}

  while i <= n
    c = body\sub i, i
    if c == "%"
      newline = body\find "\n", i, true
      stop = newline or (n + 1)
      pending[#pending + 1] = body\sub i, stop - 1
      i = stop
    elseif c == "$"
      pending[#pending + 1] = body\sub i, math.min(i + 1, n)
      i += 2
    elseif c == "("
      close = close_group body, i
      group = body\sub i, close
      word[#word + 1] = { text: table.concat(pending), group: group }
      pending = {}
      i = close + 1
      -- Les balises fermantes collées au groupe restent après lui.
      tail = ""
      while true
        tag = body\match "^</[a-z]+>", i
        break unless tag
        tail = tail .. tag
        i += #tag
      word[#word].group = group .. tail
      space = body\match "^%s+", i
      if space or i > n
        flush!
        if space
          out[#out + 1] = space
          i += #space
    else
      pending[#pending + 1] = c
      i += 1
  flush!
  if #pending > 0
    out[#out + 1] = table.concat pending
  table.concat out

-- Applique la conversion au GABC : en-tête (avant %%) intact, corps converti.
apply = (source) ->
  prefix, body = split_body (tostring source)
  if prefix
    prefix .. convert_body(body)
  else
    convert_body body

M = {
  :convert_word
  :convert_syllables
  :apply
  :canon_char
  :split_verses
}

return M
