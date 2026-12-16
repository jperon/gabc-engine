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
local bless = (os.getenv("GABC_BLESS_REFERENCE")) ~= nil
local check
check = function(name, source, expected, width, opts)
  local ok, actual = pcall(gabc.render_svg, source, width, opts)
  if not (ok) then
    io.write("ERROR " .. tostring(name) .. ": " .. tostring(actual) .. "\n")
    return false
  end
  if bless then
    local f = io.open("test/reference/" .. tostring(name) .. ".svg", "wb")
    f:write(actual)
    f:close()
    return true
  end
  if actual == expected then
    return true
  end
  local n = math.min(#actual, #expected)
  local i = 1
  while i <= n and actual:byte(i) == expected:byte(i) do
    i = i + 1
  end
  io.write("DIFF " .. tostring(name) .. " at byte " .. tostring(i) .. ":\n")
  io.write("  ours: " .. tostring(string.format("%q", actual:sub(math.max(1, i - 80), i + 120))) .. "\n")
  io.write("  ref : " .. tostring(string.format("%q", expected:sub(math.max(1, i - 80), i + 120))) .. "\n")
  return false
end
local identical = 0
local total = 0
local oracle_options
oracle_options = function(opts)
  local pinned = { }
  for key, value in pairs(opts) do
    pinned[key] = value
  end
  pinned.unisonBreakBehavior = "breakable"
  pinned.avoidFinalWidow = false
  pinned.greedyStretchLimit = false
  pinned.asteriskProperties = { }
  if not (pinned.lineBreaking == "optimal") then
    pinned.unbreakableSyllableNotes = 0
    pinned.unbreakableInitialNotes = 0
    pinned.unbreakableFinalNotes = 0
  end
  return pinned
end
for _index_0 = 1, #names do
  local name = names[_index_0]
  total = total + 1
  local source = read("test/corpus/" .. tostring(name) .. ".gabc")
  local expected = read("test/reference/" .. tostring(name) .. ".svg")
  local opts = oracle_options(options[name] or { })
  local width = opts.width or 400
  if check(name, source, expected, width, opts) then
    identical = identical + 1
  end
end
local standalone = "offertoire-ad-te-domine"
local standalone_source = read("test/" .. tostring(standalone) .. ".gabc")
local _list_0 = {
  {
    suffix = "",
    opts = { }
  },
  {
    suffix = "-nabc",
    opts = {
      nabcFont = "gregall"
    }
  }
}
for _index_0 = 1, #_list_0 do
  local entry = _list_0[_index_0]
  local name = tostring(standalone) .. tostring(entry.suffix)
  total = total + 1
  local expected = read("test/reference/" .. tostring(name) .. ".svg")
  if check(name, standalone_source, expected, 400, oracle_options(entry.opts)) then
    identical = identical + 1
  end
end
if bless then
  return print("svg_spec: " .. tostring(total) .. " références réécrites depuis le port")
else
  print("svg_spec: " .. tostring(identical) .. "/" .. tostring(total) .. " identical")
  return assert(identical == total, tostring(total - identical) .. " corpus cases differ")
end
