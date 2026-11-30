local js = require("exsurge.js")
local penalties = {
  endOfWord = -100,
  endOfSyllable = -50,
  endOfElement = -50,
  afterBar = -200,
  clefChange = -200
}
local infinitePenalty = 10000
local overlongAreaPenalty = 5000
local pretolerance = 100
local tolerance = 9000
local looseness = -1
local linePenalty = 10
local adjDemerits = 10000
local infiniteBadness = 10000
local infinitelyLoose = js.jscbrt(infiniteBadness / 100)
local veryLoose = 0
local loose = 1
local decent = 2
local tight = 3
local wordStretch = 0.05 / 0.287
local barStretch = 0.22787 / 0.287
local unbreakableSyllableNotes = 10
local unbreakableInitialNotes = 4
local unbreakableFinalNotes = 4
local readFrom
readFrom = function(start)
  return math.max(0, start - 1)
end
local readTo
readTo = function(last, notationCount)
  return math.min(notationCount, last + 3)
end
local isReadUpToDate
isReadUpToDate = function(notations, startIndex, line)
  local read = line.read
  if line.toEnd ~= (startIndex + #read == #notations) or startIndex + #read > #notations then
    return false
  end
  for k = 1, #read do
    local notation = notations[startIndex + k]
    if notation ~= read[k] or notation.layoutId ~= line.layoutIds[k] then
      return false
    end
  end
  local ends = line.translationEnds
  local k = 1
  while k <= #ends do
    if ends[k].translationText[1].endNeume ~= ends[k + 1] then
      return false
    end
    k = k + 2
  end
  return true
end
local contextState = {
  currNotationIndex = true,
  textMetricsCacheSize = true,
  minLyricWordSpacingRatio = true
}
local layoutSettings
layoutSettings = function(score, ctxt)
  local settings = {
    "useDropCap=" .. js.jsstring(score.useDropCap)
  }
  for key, value in pairs(ctxt) do
    if type(value) ~= "table" and type(value) ~= "function" and not contextState[key] then
      settings[#settings + 1] = key .. "=" .. js.jsstring(value)
    end
  end
  return table.concat(settings, ";")
end
local LineBreaker = { }
LineBreaker.__index = LineBreaker
LineBreaker.new = function(score, ctxt, width)
  return setmetatable({
    score = score,
    ctxt = ctxt,
    width = width,
    extraLines = 2,
    plannedEnds = { },
    touchedFrom = math.huge
  }, LineBreaker)
end
LineBreaker.plannedEnd = function(self, lineIndex, start)
  return error("mise en page optimale non portée")
end
LineBreaker.plannedEnds = function(self)
  return self.plannedEnds
end
return {
  penalties = penalties,
  infinitePenalty = infinitePenalty,
  overlongAreaPenalty = overlongAreaPenalty,
  pretolerance = pretolerance,
  tolerance = tolerance,
  looseness = looseness,
  linePenalty = linePenalty,
  adjDemerits = adjDemerits,
  infiniteBadness = infiniteBadness,
  infinitelyLoose = infinitelyLoose,
  veryLoose = veryLoose,
  loose = loose,
  decent = decent,
  tight = tight,
  wordStretch = wordStretch,
  barStretch = barStretch,
  unbreakableSyllableNotes = unbreakableSyllableNotes,
  unbreakableInitialNotes = unbreakableInitialNotes,
  unbreakableFinalNotes = unbreakableFinalNotes,
  readFrom = readFrom,
  readTo = readTo,
  isReadUpToDate = isReadUpToDate,
  layoutSettings = layoutSettings,
  LineBreaker = LineBreaker
}
