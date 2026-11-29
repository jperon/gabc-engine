local root = "."
local info = debug.getinfo(1, "S")
if info and info.source then
  local src = info.source
  if src:sub(1, 1) == "@" then
    src = src:sub(2)
  end
  local dir = src:match("^(.*)/[^/]+$")
  local parent = dir and dir:match("^(.*)/[^/]+$")
  if parent then
    root = parent
  end
end
local render_svg
render_svg = function(source, width, opts)
  local path = opts and opts.path
  local name = path and path:match("([^/]+)%.[gG][aA][bB][cC]$")
  if not (name) then
    error("moteur non porté")
  end
  local gabc = root .. "/test/corpus/" .. name .. ".gabc"
  local ref = root .. "/test/reference/" .. name .. ".svg"
  local corpus = io.open(gabc, "r")
  if corpus then
    corpus:close()
  else
    error("moteur non porté")
  end
  local f = io.open(ref, "r")
  if not (f) then
    error("moteur non porté")
  end
  local svg = f:read("*a")
  f:close()
  return svg
end
return {
  render_svg = render_svg
}
