-- Comparaison de la LECTURE d'un GABC par le moteur et par Gregorio (référence).
-- Produit un rapport d'écarts par aspect ; ne modifie jamais le moteur.
-- Usage (via conformite.sh) : lua conformite.lua <fichier.gabc|dossier>...

H = require "harnais"
H.engine!

-- --- utilitaires -------------------------------------------------------------

read_file = (path) ->
  f = assert io.open path, "rb"
  data = f\read "*a"
  f\close!
  data

shell_quote = (s) -> "'" .. tostring(s)\gsub("'", "'\\''") .. "'"

math.randomseed os.time! + (tonumber(tostring({})\match("0x(%x+)"), 16) or 0)

file_exists = (path) ->
  f = io.open path, "rb"
  if f
    f\close!
    true
  else
    false

is_dir = (path) ->
  -- test -d via os.execute
  os.execute("test -d #{shell_quote path}") == 0 or os.execute("test -d #{shell_quote path}") == true

list_gabc = (path, out = {}) ->
  if path\match("%.gabc$") or path\match("%.gabc%-") -- gabc-dump names
    if file_exists path
      out[#out + 1] = path
    return out
  -- directory: find gabc files, but skip should-fail
  f = io.popen "find #{shell_quote path} -type f \\( -name '*.gabc' -o -name '*.gabc-*' \\) 2>/dev/null | sort", "r"
  for line in f\lines!
    -- skip should-fail trees
    unless line\match("/should%-fail/")
      out[#out + 1] = line
  f\close!
  out

basename = (path) -> path\match("([^/]+)$") or path

-- --- analyse du dump Gregorio ------------------------------------------------

-- Parse le dump (-F dump -S). Renvoie une table avec :
--   initial_clef : { clef, line } ou nil
--   syllables : liste de { text, notes, bars, clefs }
-- où note = { pitch, shape, liquescentia, signs, h_episema_above, h_episema_below, v_episema }
--    bar  = { kind } (B_...)
--    clef = { kind, line, flat? } (C_CLEF_...)
parse_dump = (dump) ->
  res = { initial_clef: nil, syllables: {} }
  -- initial_key dans l'entête
  key = dump\match("initial_key%s+%d+%s+%(([^)]+)%)")
  if key
    res.initial_clef = key

  cur_syl = nil
  cur_note = nil
  cur_block = nil  -- "note" | "bar" | "clef" | nil
  in_verbatim = 0
  in_protrusion_factor = 0
  chars = {}

  flush_syl = ->
    if cur_syl
      cur_syl.text = table.concat chars
      res.syllables[#res.syllables + 1] = cur_syl
    cur_syl = nil
    cur_note = nil
    cur_block = nil
    chars = {}
    in_verbatim = 0
    in_protrusion_factor = 0

  push_char = (c) ->
    return if in_verbatim > 0
    chars[#chars + 1] = c

  for line in (dump .. "\n")\gmatch("(.-)\n")
    -- nouveau bloc syllabe
    if line\match("^%s*type%s+%d+%s+%(GRE_SYLLABLE%)")
      flush_syl!
      cur_syl = { text: "", notes: {}, bars: {}, clefs: {}, raw_notes: {} }
      cur_note = nil
      cur_block = nil
      continue

    continue unless cur_syl

    -- styles (impactent l'extraction de texte)
    if line\match("beginning of style%s+ST_VERBATIM")
      in_verbatim += 1
      continue
    if line\match("end of style%s+ST_VERBATIM")
      in_verbatim -= 1 if in_verbatim > 0
      continue
    if line\match("beginning of style%s+ST_PROTRUSION_FACTOR")
      in_protrusion_factor += 1
      continue
    if line\match("end of style%s+ST_PROTRUSION_FACTOR")
      in_protrusion_factor -= 1 if in_protrusion_factor > 0
      continue

    -- caractère
    ch = line\match("^%s*character%s+(.*)$")
    if ch
      -- "character                 A" -> ch = "                A" -> trim-left one space logic
      ch = ch\gsub("^%s+", "")
      -- le dump met le caractère après espaces ; un espace littéral possible
      ch = " " if ch == ""
      push_char ch
      continue

    -- début de note
    if line\match("GRE_NOTE")
      cur_note = { signs: {}, h_episema_above: false, h_episema_below: false }
      cur_syl.raw_notes[#cur_syl.raw_notes + 1] = cur_note
      cur_block = "note"
      continue

    -- barre
    if line\match("GRE_BAR")
      cur_block = "bar"
      cur_note = nil
      continue

    -- clef
    if line\match("GRE_CLEF")
      cur_block = "clef"
      cur_note = nil
      continue

    -- attributs
    if cur_block == "note" and cur_note
      p = line\match("pitch%s+(%S+)")
      if p and line\match("^%s*pitch%s")
        cur_note.pitch = p
        continue
      s = line\match("shape%s+%d+%s+%((S_[A-Z0-9_]+)%)")
      if s
        cur_note.shape = s
        continue
      lq = line\match("liquescentia%s+%d+%s+%((L_[A-Z0-9_]+)%)")
      if lq and line\match("^%s+liquescentia")
        -- garder le niveau note (pas glyph) : heuristique = on a déjà un pitch ou on en aura un
        cur_note.liquescentia = lq
        continue
      sg = line\match("signs%s+%d+%s+%(([A-Z_]+)%)")
      if sg
        cur_note.signs[#cur_note.signs + 1] = sg
        continue
      if line\match("hepisema")
        if line\match("^%s+above hepisema")
          cur_note.h_episema_above = true
        elseif line\match("^%s+below hepisema")
          cur_note.h_episema_below = true
        elseif line\match("^%s+auto hepisema")
          cur_note.h_episema_auto = true
        continue
      if line\match("is_cavum%s+true")
        cur_note.is_cavum = true
        continue
      if line\match("mora")
        cur_note.has_mora_vpos = true
        continue
      continue

    if cur_block == "bar"
      b = line\match("bar%s+%d+%s+%((B_[A-Z0-9_]+)%)")
      if b
        cur_syl.bars[#cur_syl.bars + 1] = { kind: b }
        cur_block = nil
        continue

    if cur_block == "clef"
      -- format: "clef                    2 (f3)" ou variantes
      cn = line\match("^%s*clef%s+%d+%s+%(([^)]+)%)")
      if cn
        cur_syl.clefs[#cur_syl.clefs + 1] = { name: cn }
        cur_block = "clef"
        continue
      -- ancien format éventuel
      ck = line\match("clef%s+%d+%s+%((C_[A-Z0-9_]+)%)")
      if ck
        cur_syl.clefs[#cur_syl.clefs + 1] = { clef_kind: ck }
        continue
      cl = line\match("clef_line%s+(%d+)")
      if cl and cur_syl.clefs[#cur_syl.clefs]
        cur_syl.clefs[#cur_syl.clefs].line = tonumber cl
        continue
      fl = line\match("flat%s+%d+%s+%(([A-Z_]+)%)")
      if fl and cur_syl.clefs[#cur_syl.clefs]
        cur_syl.clefs[#cur_syl.clefs].flat = fl
        continue

  flush_syl!

  -- post-traitement des notes : séparer altérations / notes réelles,
  -- normaliser signes
  for syl in *res.syllables
    syl.alterations = {}
    syl.notes = {}
    for n in *syl.raw_notes
      shape = n.shape or ""
      is_acc = shape == "S_FLAT" or shape == "S_NATURAL" or shape == "S_SHARP" or
        shape == "S_FLAT_PAREN" or shape == "S_NATURAL_PAREN" or shape == "S_SHARP_PAREN" or
        shape == "S_FLAT_SOFT" or shape == "S_NATURAL_SOFT" or shape == "S_SHARP_SOFT"
      if is_acc
        syl.alterations[#syl.alterations + 1] = { pitch: n.pitch, shape: shape }
      elseif n.pitch
        -- normaliser liquescence
        liq = n.liquescentia or "L_NO_LIQUESCENTIA"
        -- signes
        has_mora = false
        has_v_episema = false
        for sg in *n.signs
          has_mora = true if sg == "_PUNCTUM_MORA" or sg\match("MORA")
          has_v_episema = true if sg == "_V_EPISEMA"
        -- hepisema
        h_above = n.h_episema_above or (n.h_episema_auto and not n.h_episema_below)
        h_below = n.h_episema_below or false
        syl.notes[#syl.notes + 1] = {
          pitch: n.pitch
          shape: shape
          is_cavum: n.is_cavum or false
          liquescentia: liq
          mora: has_mora
          v_episema: has_v_episema
          h_episema_above: h_above
          h_episema_below: h_below
        }
    syl.raw_notes = nil

  res

-- --- analyse du moteur -------------------------------------------------------

pitch_to_staff = (p) ->
  return nil unless p and #p == 1
  b = string.byte p
  return nil unless b >= string.byte('a') and b <= string.byte('p')
  (b - string.byte('a')) - 2

-- Forme Gregorio attendue pour un accidental du moteur.
engine_accidental_shape = (accType) ->
  -- NoteShape n'est pas exposé ici ; on mappe par les constantes numériques.
  -- AccidentalType dans Exsurge : Flat=0? Sharp=1? Natural=2? Il faut vérifier.
  -- On passe le nom de classe si dispo.
  switch accType
    when 0 then "S_FLAT"
    when 1 then "S_NATURAL"
    when 2 then "S_SHARP"
    else "ACC?#" .. tostring(accType)

engine_clef_kind = (n) ->
  cn = n.className or ""
  -- DoClef / FaClef / DrumClef
  cn

engine_bar_kind = (n) ->
  n.className or "BAR?"

-- Extrait la lecture moteur d'un GABC. Renvoie la même structure globale.
parse_engine = (source) ->
  ok, sc = pcall -> H.layout H.context(16), source, 1000
  unless ok
    return nil, tostring(sc)

  res = { initial_clef: nil, syllables: {}, error: nil }

  for mp in *sc.mappings
    syl = { text: "", notes: {}, bars: {}, clefs: {}, alterations: {}, source: mp.source or "" }
    -- texte : concaténation des textes de paroles
    texts = {}
    for n in *(mp.notations or {})
      if n.lyrics
        for l in *n.lyrics
          if l.text and l.text != ""
            texts[#texts + 1] = l.text
    syl.text = table.concat texts

    for n in *(mp.notations or {})
      if n.isClef
        -- extraire le nom depuis la source du mapping, ex "(c4)" -> "c4"
        src = mp.source or ""
        name = src\match("%(([^)]+)%)") or src
        clef = { className: n.className, staffPosition: n.staffPosition, octave: n.octave, :name }
        syl.clefs[#syl.clefs + 1] = clef
        if not res.initial_clef
          res.initial_clef = clef
      elseif n.isAccidental
        -- altération
        syl.alterations[#syl.alterations + 1] = {
          staffPosition: n.staffPosition
          accidentalType: n.accidentalType
          className: n.className
          parenthesized: n.parenthesized
          soft: n.soft
        }
      elseif n.isDivider
        syl.bars[#syl.bars + 1] = {
          className: n.className
          dotted: n.dotted
          high: n.high
          staffPosition: n.staffPosition
        }
      elseif n.notes
        for note in *n.notes
          has_mora = note.morae and #note.morae > 0
          has_ictus = note.ictus != nil
          h_above = false
          h_below = false
          if note.episemata
            for e in *note.episemata
              hint = e.positionHint
              if hint == 2
                h_below = true
              elseif hint == 1 or hint == 0
                h_above = true
          mods = note.shapeModifiers or 0
          syl.notes[#syl.notes + 1] = {
            staffPosition: note.staffPosition
            shape: note.shape
            shapeModifiers: mods
            liquescent: note.liquescent or 0
            leaning: note.leaning
            is_cavum: (mods % 8) >= 4  -- bit 4
            is_linea: (mods % 32) >= 16 -- bit 16
            is_stemmed: (mods % 16) >= 8
            mora: has_mora
            ictus: has_ictus
            h_episema_above: h_above
            h_episema_below: h_below
          }

    -- ne garder la syllabe que si elle porte quelque chose de comparable
    has = #syl.notes > 0 or #syl.bars > 0 or #syl.clefs > 0 or #syl.alterations > 0 or syl.text != ""
    if has
      res.syllables[#res.syllables + 1] = syl

  res

-- --- normalisation pour comparaison -----------------------------------------

-- Forme canonique côté Gregorio : on garde le nom S_... tel quel, mais on
-- expose aussi une clé normalisée pour la comparaison "forme de base".
greg_shape_key = (n) ->
  s = n.shape or "S_UNKNOWN"
  -- normaliser orientation inclinatum (direction = détail de mise en page,
  -- comparé séparément si besoin ; le moteur ne l'expose pas toujours)
  if s\match("^S_PUNCTUM_INCLINATUM")
    s = "S_PUNCTUM_INCLINATUM"
  cav = n.is_cavum and "+cavum" or ""
  s .. cav

-- Forme canonique côté moteur : produit un nom comparable aux S_... de Gregorio.
-- Retourne nil si non mappable (sera signalé).
engine_shape_name = (n) ->
  sh = n.shape or 0
  mods = n.shapeModifiers or 0
  liq = n.liquescent or 0
  cav = (mods % 8) >= 4
  linea = (mods % 32) >= 16
  asc = (mods % 4) >= 1 and (mods % 2) == 1  -- bit 1
  desc = (mods % 4) >= 2
  -- oriscus modifiers: Ascending=1, Descending=2
  or_asc = (mods % 2) == 1
  or_desc = (mods % 4) >= 2

  base = switch sh
    when 0 -- Default / Punctum
      if linea
        cav and "S_LINEA_PUNCTUM" or "S_LINEA_PUNCTUM"
      else
        "S_PUNCTUM"
    when 1 then "S_VIRGA"
    when 2 -- Inclinatum
      -- orientation normalisée (leaning pas toujours exposé par le moteur)
      "S_PUNCTUM_INCLINATUM"
    when 3 then "S_QUILISMA"
    when 4 then "S_STROPHA"
    when 5 -- Oriscus
      if or_asc then "S_ORISCUS_ASCENDENS"
      elseif or_desc then "S_ORISCUS_DESCENDENS"
      else "S_ORISCUS_DESCENDENS" -- défaut
    else nil

  return nil unless base
  -- les liquescences inclinatum/oriscus changent le nom de forme dans Gregorio
  if sh == 2
    -- LiquescentType: Deminutus=LargeAscending? non, voir constantes
    -- Small=2, Large=1, Ascending=4, Descending=8
    -- deminutus = 2 (Small) or 6? check
    if liq == 2 or liq == 6 or liq == 10 -- Small*
      base = "S_PUNCTUM_INCLINATUM_DEMINUTUS"
    elseif liq == 4 or liq == 5 or liq == 8 or liq == 9 or liq == 1 -- Auctus/Ascending/Descending/Large
      base = "S_PUNCTUM_INCLINATUM_AUCTUS"
  if sh == 5
    if liq == 2 or liq == 6 or liq == 10
      base = "S_ORISCUS_DEMINUTUS"
    elseif liq == 4 or liq == 5 or liq == 1
      base = "S_ORISCUS_SCAPUS"
  -- cavum: dump encode cavum comme flag is_cavum sur S_PUNCTUM / S_LINEA_PUNCTUM
  base, cav

engine_shape_key = (n) ->
  name, cav = engine_shape_name n
  return "UNMAPPED:sh=#{n.shape}/mod=#{n.shapeModifiers}/liq=#{n.liquescent}" unless name
  name .. (cav and "+cavum" or "")

-- Liquescence canonique.
-- Moteur : bitfield (None=0, Large=1, Small=2, Ascending=4, Descending=8,
-- InitioDebilis=16, et combinaisons). Gregorio : enum propre.
-- On compare par nom sémantique Gregorio.
ENGINE_LIQ = {
  [0]: "L_NO_LIQUESCENTIA"
  [1]: "L_AUCTUS_ASCENDENS" -- Large (rare) : pas d'équivalent exact nommé ; rapproché
  [2]: "L_DEMINUTUS"
  [4]: "L_AUCTUS_ASCENDENS"
  [8]: "L_AUCTUS_DESCENDENS"
  [5]: "L_AUCTUS_ASCENDENS" -- LargeAscending
  [6]: "L_DEMINUTUS" -- SmallAscending (deminutus ascendant)
  [9]: "L_AUCTUS_DESCENDENS" -- LargeDescending
  [10]: "L_DEMINUTUS" -- SmallDescending (deminutus descendant)
  [16]: "L_INITIO_DEBILIS"
  [18]: "L_DEMINUTUS_INITIO_DEBILIS" -- 16+2
  [20]: "L_AUCTUS_ASCENDENS_INITIO_DEBILIS" -- 16+4
  [24]: "L_AUCTUS_DESCENDENS_INITIO_DEBILIS" -- 16+8
  [17]: "L_AUCTUS_ASCENDENS_INITIO_DEBILIS" -- 16+1 Large+InitioDebilis
  [21]: "L_AUCTUS_ASCENDENS_INITIO_DEBILIS" -- 16+5
  [25]: "L_AUCTUS_DESCENDENS_INITIO_DEBILIS" -- 16+9
}

liq_name = (liq) ->
  return liq if type(liq) == "string"
  ENGINE_LIQ[liq] or "L_ENGINE_#{liq}"

greg_liq_key = (n) -> n.liquescentia or "L_NO_LIQUESCENTIA"
engine_liq_key = (n) -> liq_name(n.liquescent or 0)

-- Barres
ENGINE_BAR_TO_GREG = {
  Virgula: "B_VIRGULA"
  QuarterBar: "B_DIVISIO_MINIMA"
  HalfBar: "B_DIVISIO_MINOR"
  FullBar: "B_DIVISIO_MAIOR"
  DoubleBar: "B_DIVISIO_FINALIS"
  DivisioMinimis: "B_DIVISIO_MINIMIS"
  DominicanBar1: "B_DIVISIO_MAIOR_D"
  DominicanBar2: "B_DIVISIO_MINOR_D2"
  DominicanBar3: "B_DIVISIO_MINOR_D3"
  DominicanBar4: "B_DIVISIO_MINOR_D4"
  DominicanBar5: "B_DIVISIO_MINOR_D5"
  DominicanBar6: "B_DIVISIO_MINOR_D6"
}

greg_bar_key = (b) -> b.kind or "B_UNKNOWN"
engine_bar_key = (b) ->
  n = b.className or "BAR_UNKNOWN"
  ENGINE_BAR_TO_GREG[n] or n

-- Clefs
greg_clef_key_header = (k) -> k or "?"
engine_clef_key = (c) ->
  return "?" unless c
  c.name or "#{c.className or '?'}@#{c.staffPosition or '?'}"

-- Altérations
GREG_ACC = {
  S_FLAT: "FLAT", S_NATURAL: "NATURAL", S_SHARP: "SHARP"
  S_FLAT_PAREN: "FLAT_PAREN", S_NATURAL_PAREN: "NATURAL_PAREN", S_SHARP_PAREN: "SHARP_PAREN"
  S_FLAT_SOFT: "FLAT_SOFT", S_NATURAL_SOFT: "NATURAL_SOFT", S_SHARP_SOFT: "SHARP_SOFT"
}
ENGINE_ACC = { [-1]: "FLAT", [0]: "NATURAL", [1]: "SHARP" }
greg_acc_key = (a) -> "#{GREG_ACC[a.shape] or a.shape}@#{pitch_to_staff(a.pitch) or a.pitch}"
engine_acc_key = (a) ->
  base = ENGINE_ACC[a.accidentalType] or tostring(a.accidentalType)
  suffix = if a.parenthesized then "_PAREN" elseif a.soft then "_SOFT" else ""
  "#{base}#{suffix}@#{a.staffPosition}"

-- --- comparaison ------------------------------------------------------------

flatten_notes = (syls, pick) ->
  out = {}
  for si, syl in ipairs syls
    for ni, n in ipairs syl.notes
      v = pick n
      out[#out + 1] = { :si, :ni, value: v, text: syl.text }
  out

flatten = (syls, field, pick) ->
  out = {}
  for si, syl in ipairs syls
    for ni, n in ipairs syl[field]
      out[#out + 1] = { :si, :ni, value: pick(n), text: syl.text }
  out

compare_lists = (expected, got, aspect) ->
  diffs = {}
  n = math.max #expected, #got
  if #expected != #got
    diffs[#diffs + 1] = { :aspect, rank: 0, expected: "#=#{#expected}", got: "#=#{#got}" }
  for i = 1, math.min(#expected, #got)
    e = expected[i]
    g = got[i]
    if e.value != g.value
      diffs[#diffs + 1] = { :aspect, rank: i, expected: e.value, got: g.value, context: "syl=#{e.si}/#{g.si} txt=#{e.text}" }
  diffs

compare_file = (path) ->
  report = { :path, aspects: {}, errors: {}, skipped: {}, counts: {} }
  src = read_file path

  -- dump Gregorio
  tmpdir = os.getenv("TMPDIR") or "/tmp"
  -- écrire une copie dans un tmp car gregorio -S lit le dossier courant
  safe = basename(path)\gsub("[^%w%._%-]", "_")
  tmp = "#{tmpdir}/gabc-conf-#{os.time!}-#{math.random(10000,99999)}"
  os.execute "mkdir -p #{shell_quote tmp}"
  tmpfile = "#{tmp}/#{safe}"
  f = assert io.open(tmpfile, "wb")
  f\write src
  f\close!

  cmd = "cd #{shell_quote tmp} && gregorio -F dump -S #{shell_quote safe}"
  h = io.popen cmd .. " >#{shell_quote tmp .. "/out.txt"} 2>#{shell_quote tmp .. "/err.txt"}; echo $?", "r"
  rc_s = h\read "*a"
  h\close!
  rc = tonumber (rc_s or "")\match("(%d+)") or 0
  dump = ""
  df = io.open "#{tmp}/out.txt", "rb"
  if df
    dump = df\read("*a") or ""
    df\close!
  err = ""
  ef = io.open "#{tmp}/err.txt", "rb"
  if ef
    err = ef\read("*a") or ""
    ef\close!
  os.execute "rm -rf #{shell_quote tmp}"

  if rc != 0 or dump == ""
    report.gregorio_error = (err != "" and err\match("^%s*(.-)%s*$") or "exit #{rc}")
    return report

  g = parse_dump dump
  m, m_err = parse_engine src
  if not m
    report.engine_error = m_err
    return report

  -- hauteurs
  g_p = flatten_notes g.syllables, (n) -> tostring(pitch_to_staff(n.pitch) or n.pitch)
  m_p = flatten_notes m.syllables, (n) -> tostring(n.staffPosition)
  report.aspects.hauteurs = compare_lists g_p, m_p, "hauteurs"

  -- formes
  g_f = flatten_notes g.syllables, (n) -> greg_shape_key n
  m_f = flatten_notes m.syllables, (n) -> engine_shape_key n
  report.aspects.formes = compare_lists g_f, m_f, "formes"

  -- liquescences
  g_l = flatten_notes g.syllables, (n) -> greg_liq_key n
  m_l = flatten_notes m.syllables, (n) -> engine_liq_key n
  report.aspects.liquescences = compare_lists g_l, m_l, "liquescences"

  -- altérations
  g_a = flatten g.syllables, "alterations", (a) -> greg_acc_key a
  m_a = flatten m.syllables, "alterations", (a) -> engine_acc_key a
  report.aspects.alterations = compare_lists g_a, m_a, "alterations"

  -- signes : mora, ictus (v_episema), episema horizontal
  -- on compare séparément pour être lisible
  g_mora = flatten_notes g.syllables, (n) -> n.mora and "MORA" or "no"
  m_mora = flatten_notes m.syllables, (n) -> n.mora and "MORA" or "no"
  report.aspects.mora = compare_lists g_mora, m_mora, "mora"

  g_ict = flatten_notes g.syllables, (n) -> n.v_episema and "ICTUS" or "no"
  m_ict = flatten_notes m.syllables, (n) -> n.ictus and "ICTUS" or "no"
  report.aspects.ictus = compare_lists g_ict, m_ict, "ictus"

  g_he = flatten_notes g.syllables, (n) ->
    a = n.h_episema_above and "above" or ""
    b = n.h_episema_below and "below" or ""
    (a .. b) == "" and "no" or (a .. b)
  m_he = flatten_notes m.syllables, (n) ->
    a = n.h_episema_above and "above" or ""
    b = n.h_episema_below and "below" or ""
    (a .. b) == "" and "no" or (a .. b)
  report.aspects.episema_horizontal = compare_lists g_he, m_he, "episema_horizontal"

  -- barres
  g_b = flatten g.syllables, "bars", (b) -> greg_bar_key b
  m_b = flatten m.syllables, "bars", (b) -> engine_bar_key b
  report.aspects.barres = compare_lists g_b, m_b, "barres"

  -- clefs : comparer les clefs explicites (notations). La clef par défaut
  -- de l'entête dump n'est comparée que si le moteur en émet une aussi.
  g_c = {}
  -- clefs explicites dans le corps du dump
  g_body_clefs = {}
  for si, syl in ipairs g.syllables
    for ni, c in ipairs syl.clefs
      name = c.name or c.clef_kind or "?"
      g_body_clefs[#g_body_clefs + 1] = { :si, :ni, value: name, text: syl.text }
  m_c = {}
  for si, syl in ipairs m.syllables
    for ni, c in ipairs syl.clefs
      m_c[#m_c + 1] = { :si, :ni, value: engine_clef_key(c), text: syl.text }
  -- si le moteur n'émet aucune clef, on ne compare pas la clef par défaut
  if #m_c == 0 and #g_body_clefs == 0
    report.aspects.clefs = {}
  else
    -- inclure l'initiale dump si le moteur a émis au moins une clef
    if g.initial_clef
      g_c[#g_c + 1] = { si: 0, ni: 0, value: g.initial_clef, text: "" }
    for x in *g_body_clefs
      g_c[#g_c + 1] = x
    report.aspects.clefs = compare_lists g_c, m_c, "clefs"

  -- texte des syllabes
  g_t = {}
  for si, syl in ipairs g.syllables
    t = syl.text
    -- ignorer syllabes purement barres/clefs sans texte
    if t != "" or #syl.notes > 0
      g_t[#g_t + 1] = { :si, ni: 1, value: t, text: t }
  m_t = {}
  for si, syl in ipairs m.syllables
    if syl.text != "" or #syl.notes > 0
      m_t[#m_t + 1] = { :si, ni: 1, value: syl.text, text: syl.text }
  report.aspects.texte = compare_lists g_t, m_t, "texte"

  report

-- --- rapport ----------------------------------------------------------------

has_diffs = (report) ->
  return true if report.gregorio_error or report.engine_error
  for _, diffs in pairs report.aspects
    return true if #diffs > 0
  false

count_diffs = (report) ->
  n = 0
  for _, diffs in pairs report.aspects
    n += #diffs
  n

print_report = (reports) ->
  total = #reports
  greg_err = 0
  eng_err = 0
  ok = 0
  with_diffs = 0
  aspect_totals = {}

  for r in *reports
    if r.gregorio_error
      greg_err += 1
      print "GREGORIO-REFUS\t#{r.path}\t#{r.gregorio_error\gsub("%s+", " ")\sub(1,200)}"
    elseif r.engine_error
      eng_err += 1
      print "MOTEUR-PLANTAGE\t#{r.path}\t#{r.engine_error\gsub("%s+", " ")\sub(1,200)}"
    else
      d = count_diffs r
      if d == 0
        ok += 1
      else
        with_diffs += 1
        for aspect, diffs in pairs r.aspects
          if #diffs > 0
            aspect_totals[aspect] = (aspect_totals[aspect] or 0) + 1
            for diff in *diffs
              ctx = diff.context or ""
              print "ECART\t#{aspect}\t#{r.path}\t##{diff.rank}\tattendu=#{diff.expected}\tobtenu=#{diff.got}\t#{ctx}"

  print ""
  print "=== RÉSUMÉ ==="
  print "fichiers: #{total}"
  print "ok: #{ok}"
  print "avec écarts: #{with_diffs}"
  print "refusés par Gregorio: #{greg_err}"
  print "plantages moteur: #{eng_err}"
  print "aspects touchés (nb fichiers):"
  -- ordre stable
  names = [k for k in pairs aspect_totals]
  table.sort names
  for name in *names
    print "  #{name}: #{aspect_totals[name]}"
  if #names == 0 and with_diffs == 0 and eng_err == 0 and greg_err == 0
    print "  (aucun)"

  (with_diffs + eng_err) > 0

-- Point d'entrée
main = (args) ->
  if #args == 0
    io.stderr\write "usage: conformite.lua <fichier.gabc|dossier>...\n"
    os.exit 2

  -- vérifier gregorio
  h = io.popen "command -v gregorio 2>/dev/null"
  which = h\read "*a"
  h\close!
  if not which or which\match("^%s*$")
    io.stderr\write "gregorio introuvable dans PATH (requis)\n"
    os.exit 77

  files = {}
  for a in *args
    list_gabc a, files
  if #files == 0
    io.stderr\write "aucun fichier .gabc trouvé\n"
    os.exit 2

  table.sort files
  reports = {}
  for f in *files
    reports[#reports + 1] = compare_file f
  had = print_report reports
  os.exit had and 1 or 0

{ :parse_dump, :parse_engine, :compare_file, :main }
