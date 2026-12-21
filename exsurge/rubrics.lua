local js = require("exsurge.js")
local R = require("exsurge.regex")
local tagRegex = R.compile([==[<[^<>]*>]==], "g")
local braceRegex = R.compile([==[[{}]]==], "g")
local leadingSpaceRegex = R.compile([==[^\s]+]==], "")
local trailingSpaceRegex = R.compile([==[\s+$]==], "")
local closingRegex = R.compile([==[[\)\]\}\s]+$]==], "")
local rubricEndRegex = R.compile([==[[.:;,]$]==], "")
local letterRegex = R.compile([==[^[a-záéíóúýäëïöüÿàèìòùỳāēīōūȳăĕĭŏŭ]]==], "i")
local verseSignRegex = R.compile([==[^[℣℟Ɽ]]==], "")
local verseNumberRegex = R.compile([==[^\s*(?:\d+|[ivxlcdmj]+)\.]==], "i")
local stripTags
stripTags = function(text)
  return R.replace(tagRegex, text, "")
end
local plainRubric
plainRubric = function(text)
  local t = stripTags(text)
  t = R.replace(braceRegex, t, "")
  t = R.replace(leadingSpaceRegex, t, "")
  return R.replace(trailingSpaceRegex, t, "")
end
local isRubricText
isRubricText = function(text, textOnly)
  local t = plainRubric(text)
  if t == "" then
    return false
  end
  if textOnly then
    return true
  end
  t = R.replace(closingRegex, t, "")
  return R.test(rubricEndRegex, t)
end
local ranges
ranges = function(items, textOnly)
  local full = table.concat((function()
    local _accum_0 = { }
    local _len_0 = 1
    for _index_0 = 1, #items do
      local item = items[_index_0]
      _accum_0[_len_0] = item.text
      _len_0 = _len_0 + 1
    end
    return _accum_0
  end)())
  local out = { }
  local position = 0
  local i = 1
  while i <= #items do
    local _continue_0 = false
    repeat
      if not (items[i].italic) then
        position = position + js.length16(items[i].text)
        i = i + 1
        _continue_0 = true
        break
      end
      local start = position
      while i <= #items and items[i].italic do
        position = position + js.length16(items[i].text)
        i = i + 1
      end
      local finish = position
      local run = js.slice16(full, start, finish)
      if plainRubric(run) == "" then
        _continue_0 = true
        break
      end
      local before
      if start > 0 then
        before = js.charat16(full, start - 1)
      else
        before = nil
      end
      local after
      if finish < js.length16(full) then
        after = js.charat16(full, finish)
      else
        after = nil
      end
      if before and R.test(letterRegex, before) then
        _continue_0 = true
        break
      end
      if after and R.test(letterRegex, after) and not R.test(rubricEndRegex, plainRubric(run)) then
        _continue_0 = true
        break
      end
      if isRubricText(run, textOnly) then
        out[#out + 1] = {
          start = start,
          ["end"] = finish
        }
      end
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
  return out
end
local verseSign
verseSign = function(text)
  local m = R.exec_at(verseSignRegex, text, 0)
  return m and m.text
end
local verseNumberLength
verseNumberLength = function(text)
  local m = R.exec_at(verseNumberRegex, text, 0)
  return m and js.length16(m.text)
end
return {
  stripTags = stripTags,
  plainRubric = plainRubric,
  isRubricText = isRubricText,
  ranges = ranges,
  verseSign = verseSign,
  verseNumberLength = verseNumberLength
}
