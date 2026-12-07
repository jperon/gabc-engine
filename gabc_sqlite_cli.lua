local shquote
shquote = function(s)
  return "'" .. (tostring(s)):gsub("'", "'\\''") .. "'"
end
local sql_quote
sql_quote = function(value)
  if value == nil then
    return "NULL"
  end
  if type(value) == "number" then
    return tostring(value)
  end
  return "'" .. (tostring(value)):gsub("'", "''") .. "'"
end
local parse_all
parse_all = function(out)
  local rows = { }
  local row = { }
  local i = 1
  local n = #out
  local value = nil
  while i <= n do
    local c = out:sub(i, i)
    if c == "'" then
      i = i + 1
      local buf = { }
      while i <= n do
        if out:sub(i, i + 1) == "''" then
          buf[#buf + 1] = "'"
          i = i + 2
        elseif out:sub(i, i) == "'" then
          i = i + 1
          break
        else
          buf[#buf + 1] = out:sub(i, i)
          i = i + 1
        end
      end
      value = table.concat(buf)
    elseif c == "," or c == "\n" or c == "\r" then
      if value ~= nil then
        row[#row + 1] = value
      end
      value = nil
      if c == "\n" and #row > 0 then
        rows[#rows + 1] = row
        row = { }
      end
      i = i + 1
    else
      local j = i
      while j <= n and out:sub(j, j) ~= "," and out:sub(j, j) ~= "\n" and out:sub(j, j) ~= "\r" do
        j = j + 1
      end
      local token = out:sub(i, j - 1)
      if (token:upper()) == "NULL" then
        value = nil
      else
        value = tonumber(token) or token
      end
      i = j
    end
  end
  if value ~= nil then
    row[#row + 1] = value
  end
  if #row > 0 then
    rows[#rows + 1] = row
  end
  return rows
end
local open
open = function(path)
  local run
  run = function(sql)
    local cmd = "sqlite3 -readonly -noheader -cmd '.mode quote' " .. shquote(path) .. " " .. shquote(sql)
    local pipe = io.popen(cmd, "r")
    if not (pipe) then
      return nil, "sqlite3 indisponible"
    end
    local out = pipe:read("*a")
    pipe:close()
    return out, nil
  end
  return {
    prepare = function(_, sql)
      local args = { }
      local rows = nil
      local index = 0
      local stmt = { }
      stmt.reset = function()
        rows = nil
        index = 0
        return true
      end
      stmt.bind = function(_, ...)
        args = {
          ...
        }
        return true
      end
      stmt.step = function()
        if not (rows) then
          local arg_i = 0
          local query
          query, _ = (sql:gsub("%?", function()
            arg_i = arg_i + 1
            return sql_quote(args[arg_i])
          end))
          local out, err = run(query)
          if not (out) then
            return nil, err
          end
          rows = parse_all(out)
        end
        index = index + 1
        return rows[index]
      end
      stmt.close = function()
        return true
      end
      return stmt
    end,
    close = function()
      return true
    end
  }
end
local M = {
  open = open
}
return M
