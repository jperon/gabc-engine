local init = require("exsurge.init")
local D = require("exsurge.drawing")
local Gabc = require("exsurge.gabc")
local Chant = require("exsurge.chant")
local read
read = function(path)
  local f = assert(io.open(path, "rb"))
  local data = f:read("*a")
  f:close()
  return data
end
local pure
pure = function()
  return require("gabc_env").set(require("gabc_pure"))
end
local engine
engine = function()
  pure()
  return require("gabc_engine")
end
local context
context = function(size)
  if size == nil then
    size = 16
  end
  local ctxt = D.ChantContext.new()
  ctxt:setFont("Fake", size, { }, {
    Regular = init.fakeFont
  })
  return ctxt
end
local layout
layout = function(ctxt, source, width, useDropCap)
  if useDropCap == nil then
    useDropCap = false
  end
  local mappings = Gabc.createMappingsFromSource(ctxt, source)
  local score = Chant.ChantScore.new(ctxt, mappings, useDropCap)
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, width)
  return score
end
return {
  read = read,
  pure = pure,
  engine = engine,
  context = context,
  layout = layout
}
