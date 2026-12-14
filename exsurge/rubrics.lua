local js = require("exsurge.js")
local R = require("exsurge.regex")
local abbreviations = {
  "Extra T. P.",
  "T. P.",
  "In fine",
  "Resp.",
  "Ant.",
  "Ps.",
  "iij.",
  "ij.",
  "Or.",
  "℣.",
  "℟.",
  "vel"
}
local romanRegex = R.compile([==[^[ij]+\.$]==], "")
local jRegex = R.compile([[j]], "g")
local normalizeAbbreviation
normalizeAbbreviation = function(text)
  if R.test(romanRegex, text) then
    return R.replace(jRegex, text, "i")
  else
    return text
  end
end
local abbreviationKeys
do
  local _accum_0 = { }
  local _len_0 = 1
  for _index_0 = 1, #abbreviations do
    local abbr = abbreviations[_index_0]
    _accum_0[_len_0] = normalizeAbbreviation(abbr)
    _len_0 = _len_0 + 1
  end
  abbreviationKeys = _accum_0
end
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
  for k = 1, #abbreviations do
    local abbr = abbreviationKeys[k]
    local len = js.length16(abbr)
    if n - start >= len and normalizeAbbreviation(js.slice16(text, start, start + len)) == abbr then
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
  normalizeAbbreviation = normalizeAbbreviation,
  stripTags = stripTags,
  headRange = headRange
}
