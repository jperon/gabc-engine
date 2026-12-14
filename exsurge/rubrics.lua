local js = require("exsurge.js")
local R = require("exsurge.regex")
local abbreviations = {
  "Extra T. P.",
  "T. P.",
  "In fine",
  "Resp.",
  "Ant.",
  "Ps.",
  "ij.",
  "Or.",
  "℣.",
  "℟.",
  "vel"
}
local letterRegex = R.compile([==[^[a-záéíóúýäëïöüÿàèìòùỳāēīōūȳăĕĭŏŭ]]==], "i")
local tagRegex = R.compile([==[<[^<>]*>]==], "g")
local headingRegex = R.compile([==[^[\s*†+]+]==], "")
local stripTags
stripTags = function(text)
  return R.replace(tagRegex, text, "")
end
local headRange
headRange = function(text)
  if text == nil then
    return nil
  end
  if not (type(text) == "string") then
    return nil
  end
  local heading = R.exec_at(headingRegex, text, 0)
  local start
  if heading then
    start = js.length16(heading.text)
  else
    start = 0
  end
  local n = js.length16(text)
  for _index_0 = 1, #abbreviations do
    local abbr = abbreviations[_index_0]
    local len = js.length16(abbr)
    if n - start >= len and js.slice16(text, start, start + len) == abbr then
      local rest = js.slice16(text, start + len)
      if js.length16(rest) == 0 or not R.test(letterRegex, js.charat16(rest, 0)) then
        return {
          start = start,
          ["end"] = start + len
        }
      end
    end
  end
  return nil
end
return {
  abbreviations = abbreviations,
  stripTags = stripTags,
  headRange = headRange
}
