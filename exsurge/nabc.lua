local notPorted
notPorted = function()
  return error("NABC non porté")
end
local parseNabc = notPorted
local layoutNabc = notPorted
local glyphNameOfNabc = notPorted
local nabcFont = notPorted
return {
  parseNabc = parseNabc,
  layoutNabc = layoutNabc,
  glyphNameOfNabc = glyphNameOfNabc,
  nabcFont = nabcFont,
  notPorted = notPorted
}
