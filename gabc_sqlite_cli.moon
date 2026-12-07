-- Adaptateur SQLite hors KOReader : le binaire `sqlite3` est appelé en
-- sous-processus (io.popen), une requête par `step`. Android interdit le
-- fork, donc ce module n'est utilisé que par le CLI de développement ;
-- KOReader garde l'adaptateur ljsqlite3 de gabc_koreader.
--
-- L'interface est celle de ljsqlite3 : db\prepare(sql) -> stmt avec
-- stmt\reset!, stmt\bind(...), stmt\step! (rang ou nil), stmt\close!.
--
-- Sortie `.mode quote` : depuis sqlite3 3.50.0, le shell échappe les
-- caractères de contrôle en `unistr('…\u000a…')`, ce qui rend les textes
-- faux (GABC multiligne en particulier). `-escape off` rétablit la sortie
-- littérale ; les versions antérieures à 3.50.0 n'ont jamais échappé.
-- Le décodage reste celui de `quote` : chaîne entre apostrophes (apostrophe
-- doublée), nombre nu, NULL, retours à la ligne bruts dans les chaînes.

shquote = (s) ->
  "'" .. (tostring s)\gsub("'", "'\\''") .. "'"

sql_quote = (value) ->
  return "NULL" if value == nil
  return tostring value if type(value) == "number"
  "'" .. (tostring value)\gsub("'", "''") .. "'"

-- `-escape` n'existe qu'à partir de 3.50.0 ; sur les versions antérieures
-- la sortie quote est déjà littérale et l'option serait refusée.
escape_off = nil

has_escape_off = ->
  return escape_off unless escape_off == nil
  escape_off = false
  pipe = io.popen "sqlite3 -escape off :memory: 'select 1' 2>/dev/null", "r"
  if pipe
    out = pipe\read "*a"
    pipe\close!
    escape_off = (out\match "^%s*1%s*$") and true or false
  escape_off

-- Analyse de `.mode quote` : chaînes entre apostrophes (apostrophes
-- doublées), nombres nus et NULL. Un enregistrement peut contenir des
-- retours à la ligne (GABC) : on analyse le flux entier. Une colonne NULL
-- est un trou à sa position, sans décaler les colonnes suivantes.
parse_quote = (out) ->
  rows = {}
  row = {}
  column = 0
  i = 1
  n = #out
  while i <= n
    c = out\sub i, i
    if c == "'"
      i += 1
      buf = {}
      while i <= n
        if out\sub(i, i + 1) == "''"
          buf[#buf + 1] = "'"
          i += 2
        elseif out\sub(i, i) == "'"
          i += 1
          break
        else
          buf[#buf + 1] = out\sub i, i
          i += 1
      column += 1
      row[column] = table.concat buf
    else
      j = i
      while j <= n and out\sub(j, j) != "," and out\sub(j, j) != "\n" and out\sub(j, j) != "\r"
        j += 1
      token = out\sub i, j - 1
      column += 1
      row[column] = if (token\upper!) == "NULL" then nil else (tonumber(token) or token)
      i = j
    c = out\sub i, i
    if c == ","
      i += 1
    elseif c == "\n" or c == "\r"
      i += 1
      i += 1 if c == "\r" and out\sub(i, i) == "\n"
      rows[#rows + 1] = row if column > 0
      row = {}
      column = 0
  rows[#rows + 1] = row if column > 0
  rows

open = (path) ->
  escape = if has_escape_off! then "-escape off " else ""
  run = (sql) ->
    cmd = "sqlite3 -readonly -noheader " .. escape ..
      "-cmd '.mode quote' " .. shquote(path) ..
      " " .. shquote(sql)
    pipe = io.popen cmd, "r"
    return nil, "sqlite3 indisponible" unless pipe
    out = pipe\read "*a"
    pipe\close!
    out, nil

  {
    prepare: (_, sql) ->
      args = {}
      rows = nil
      index = 0
      stmt = {}
      stmt.reset = ->
        rows = nil
        index = 0
        true
      stmt.bind = (_, ...) ->
        args = {...}
        true
      stmt.step = ->
        unless rows
          arg_i = 0
          query, _ = (sql\gsub "%?", ->
            arg_i += 1
            sql_quote args[arg_i])
          out, err = run query
          return nil, err unless out
          rows = parse_quote out
        index += 1
        rows[index]
      stmt.close = -> true
      stmt

    close: -> true
  }

M = { :open }
M
