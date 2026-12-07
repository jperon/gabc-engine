-- Adaptateur SQLite hors KOReader : le binaire `sqlite3` est appelé en
-- sous-processus (io.popen), une requête par `step`. Android interdit le
-- fork, donc ce module n'est utilisé que par le CLI de développement ;
-- KOReader garde l'adaptateur ljsqlite3 de gabc_koreader.
--
-- L'interface est celle de ljsqlite3 : db\prepare(sql) -> stmt avec
-- stmt\reset!, stmt\bind(...), stmt\step! (rang ou nil), stmt\close!.

shquote = (s) ->
  "'" .. (tostring s)\gsub("'", "'\\''") .. "'"

sql_quote = (value) ->
  return "NULL" if value == nil
  return tostring value if type(value) == "number"
  "'" .. (tostring value)\gsub("'", "''") .. "'"

-- Analyse de la sortie de `.mode quote` : chaînes entre apostrophes
-- (apostrophes doublées), nombres nus et NULL. Un enregistrement peut
-- contenir des retours à la ligne (GABC) : on analyse le flux entier.
parse_all = (out) ->
  rows = {}
  row = {}
  i = 1
  n = #out
  value = nil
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
      value = table.concat buf
    elseif c == "," or c == "\n" or c == "\r"
      if value != nil
        row[#row + 1] = value
      value = nil
      if c == "\n" and #row > 0
        rows[#rows + 1] = row
        row = {}
      i += 1
    else
      j = i
      while j <= n and out\sub(j, j) != "," and out\sub(j, j) != "\n" and out\sub(j, j) != "\r"
        j += 1
      token = out\sub i, j - 1
      value = if (token\upper!) == "NULL" then nil else tonumber(token) or token
      i = j
  if value != nil
    row[#row + 1] = value
  rows[#rows + 1] = row if #row > 0
  rows

open = (path) ->
  run = (sql) ->
    cmd = "sqlite3 -readonly -noheader -cmd '.mode quote' " .. shquote(path) ..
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
          rows = parse_all out
        index += 1
        rows[index]
      stmt.close = -> true
      stmt

    close: -> true
  }

M = { :open }
M
