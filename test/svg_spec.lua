local gabc = require("exsurge")
local read
read = function(path)
  local f = io.open(path, "rb")
  local data = f:read("*a")
  f:close()
  return data
end
local options = dofile("test/corpus/options.lua")
local names = { }
local p = io.popen("ls -1 test/corpus/*.gabc")
for line in p:lines() do
  local name = line:match("test/corpus/(.*)%.gabc$")
  if name then
    names[#names + 1] = name
  end
end
p:close()
local identical = 0
for _index_0 = 1, #names do
  local _continue_0 = false
  repeat
    local name = names[_index_0]
    local source = read("test/corpus/" .. tostring(name) .. ".gabc")
    local expected = read("test/reference/" .. tostring(name) .. ".svg")
    local opts = options[name] or { }
    local width = opts.width or 400
    local ok, actual = pcall(gabc.render_svg, source, width, opts)
    if not (ok) then
      io.write("ERROR " .. tostring(name) .. ": " .. tostring(actual) .. "\n")
      _continue_0 = true
      break
    end
    if actual == expected then
      identical = identical + 1
    else
      local n = math.min(#actual, #expected)
      local i = 1
      while i <= n and actual:byte(i) == expected:byte(i) do
        i = i + 1
      end
      io.write("DIFF " .. tostring(name) .. " at byte " .. tostring(i) .. ":\n")
      io.write("  ours: " .. tostring(string.format("%q", actual:sub(math.max(1, i - 80), i + 120))) .. "\n")
      io.write("  ref : " .. tostring(string.format("%q", expected:sub(math.max(1, i - 80), i + 120))) .. "\n")
    end
    _continue_0 = true
  until true
  if not _continue_0 then
    break
  end
end
print("svg_spec: " .. tostring(identical) .. "/" .. tostring(#names) .. " identical")
return assert(identical == #names, tostring(#names - identical) .. " corpus cases differ")
