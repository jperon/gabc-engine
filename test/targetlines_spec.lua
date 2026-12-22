package.path = "./?.lua;./?/init.lua;" .. package.path
local Engine = require("gabc_engine")
require("gabc_env").set(require("gabc_pure"))
local E = require("exsurge.init")
local read
read = function(path)
  local f = assert(io.open(path, "rb"))
  local data = f:read("*a")
  f:close()
  return data
end
local source = read("test/corpus/puer-natus-est-optimal.gabc")
local width = 500
local render
render = function(opts)
  local svg, lines, err = Engine.render(source, width, opts)
  assert(svg, "rendu impossible : " .. tostring(err))
  return svg, lines
end
assert(table.concat(Engine.normalize_targetlines(3), ",") == "3")
assert(table.concat(Engine.normalize_targetlines({
  4,
  3,
  4
}), ",") == "4,3")
assert(Engine.normalize_targetlines({ }) == nil)
local lo, hi = Engine.targetlines_bounds({ })
assert(lo == 0.94 and hi == 1.03, "bornes par défaut : " .. tostring(lo) .. "–" .. tostring(hi))
local fake_render
fake_render = function(count_for)
  return function(scale)
    local count = count_for(scale)
    local lines = { }
    for i = 1, count do
      lines[i] = { }
    end
    return "svg", lines
  end
end
local condense
condense = function(scale)
  if scale >= 0.97 then
    return 6
  elseif scale >= 0.95 then
    return 5
  else
    return 4
  end
end
local _, lines, scale, achieved, used = Engine.search_targetlines((fake_render(condense)), {
  5
}, 1.0, 0.94, 1.03, 12)
assert(achieved and #lines == 5, "recherche basse : cible non atteinte")
assert(scale >= 0.95 and scale < 0.97, "recherche basse : échelle " .. tostring(scale))
assert(used <= 12, "recherche basse : " .. tostring(used) .. " passes")
local expand
expand = function(scale)
  if scale > 1.01 then
    return 8
  else
    return 7
  end
end
_, lines, scale, achieved = Engine.search_targetlines((fake_render(expand)), {
  8
}, 1.0, 0.94, 1.03, 12)
assert(achieved and #lines == 8, "recherche haute : cible non atteinte")
assert(scale > 1.01 and scale <= 1.03, "recherche haute : échelle " .. tostring(scale))
local prefer
prefer = function(scale)
  if scale >= 0.99 then
    return 6
  elseif scale >= 0.95 then
    return 5
  else
    return 4
  end
end
_, lines, scale, achieved = Engine.search_targetlines((fake_render(prefer)), {
  5
}, 1.0, 0.9, 1.1, 12)
assert(achieved and #lines == 5, "préférence : cible non atteinte")
assert(scale > 0.98 and scale < 0.99, "préférence : échelle " .. tostring(scale) .. ", pas la plus proche de 1")
_, lines, scale, achieved = Engine.search_targetlines((fake_render(expand)), {
  9,
  7
}, 1.0, 0.94, 1.03, 12)
assert(achieved and #lines == 7 and scale == 1.0, "liste : seconde cible non prise")
local passes
_, lines, scale, achieved, passes = Engine.search_targetlines((fake_render(condense)), {
  5
}, 1.0, 0.94, 1.03, 12, 0.96)
assert(achieved and #lines == 5, "graine : cible non atteinte")
assert(scale == 0.96, "graine non retenue : " .. tostring(scale))
assert(passes == 2, "graine : " .. tostring(passes) .. " passes")
local plainSvg, plainLines, plainScale, plainAchieved, plainPasses = Engine.search_targetlines((fake_render(condense)), {
  5
}, 1.0, 0.94, 1.03, 12)
local _list_0 = {
  0.99,
  2.0
}
for _index_0 = 1, #_list_0 do
  local seed = _list_0[_index_0]
  local seededSvg, seededLines, seededScale, seededAchieved, seededPasses = Engine.search_targetlines((fake_render(condense)), {
    5
  }, 1.0, 0.94, 1.03, 12, seed)
  assert(seededSvg == plainSvg and #seededLines == #plainLines, "graine " .. tostring(seed) .. " : SVG changé")
  assert(seededScale == plainScale and seededAchieved == plainAchieved and seededPasses == plainPasses, "graine " .. tostring(seed) .. " : résultat changé")
end
_, lines, scale, achieved = Engine.search_targetlines((fake_render(expand)), {
  9
}, 1.0, 0.94, 1.03, 12)
assert(not achieved and #lines == 7 and scale == 1.0, "aucune cible : repli incorrect")
local baseSvg, baseLines = render({ })
local baseCount = #baseLines
assert(baseCount == 6, "fixture changée : " .. tostring(baseCount) .. " systèmes")
assert(Engine.line_count == baseCount, "line_count non exposé")
assert(Engine.lyric_width_scale == 1, "échelle par défaut non exposée")
assert(not Engine.targetlines_achieved, "cible atteinte sans targetlines")
assert((render({ })) == baseSvg, "le rendu sans option a changé")
local targetSvg, targetLines = render({
  targetlines = baseCount - 1
})
assert(#targetLines == baseCount - 1, "cible non atteinte")
assert(Engine.targetlines_achieved, "cible atteinte non signalée")
assert(Engine.line_count == baseCount - 1, "line_count faux")
scale = Engine.lyric_width_scale
assert(scale < 1 and scale >= 0.94 and scale <= 1.03, "échelle hors bornes : " .. tostring(scale))
assert(targetSvg == (render({
  lyricWidthScale = scale
})), "le rendu ciblé n'est pas le rendu à l'échelle retenue")
local againSvg = render({
  targetlines = baseCount - 1
})
assert(againSvg == targetSvg, "rendu non déterministe")
assert(Engine.lyric_width_scale == scale, "échelle non déterministe")
local listSvg, listLines = render({
  targetlines = {
    baseCount - 2,
    baseCount - 1
  }
})
assert(#listLines == baseCount - 1, "liste : mauvaise cible choisie")
assert(Engine.targetlines_achieved, "liste : cible atteinte non signalée")
local wideWidth = 320
local wideBase
_, wideBase = Engine.render(source, wideWidth, { })
local wideOpts = {
  targetlines = #wideBase + 1,
  targetlines_min_scale = 0.94,
  targetlines_max_scale = 1.1
}
local wideSvg, wideLines = Engine.render(source, wideWidth, wideOpts)
assert(#wideLines == #wideBase + 1, "dilatation : cible non atteinte")
assert(Engine.targetlines_achieved, "dilatation : cible atteinte non signalée")
assert(Engine.lyric_width_scale > 1, "dilatation : échelle " .. tostring(Engine.lyric_width_scale) .. " non dilatée")
local wideScale = Engine.lyric_width_scale
local wideAgain = Engine.render(source, wideWidth, wideOpts)
assert(wideAgain == wideSvg and Engine.lyric_width_scale == wideScale, "dilatation : rendu non déterministe")
local noWide
_, noWide = Engine.render(source, wideWidth, {
  targetlines = #wideBase + 1,
  targetlines_max_scale = 1
})
assert(#noWide == #wideBase, "borne haute 1 : dilatation malgré tout")
assert(not Engine.targetlines_achieved, "borne haute 1 : cible signalée")
local fallbackSvg, fallbackLines = render({
  targetlines = baseCount - 1,
  targetlines_min_scale = 0.99
})
assert(#fallbackLines == baseCount, "borne ignorée : cible atteinte")
assert(not Engine.targetlines_achieved, "borne ignorée : cible signalée")
assert(Engine.lyric_width_scale == 1, "repli : échelle non normale")
assert(fallbackSvg == baseSvg, "repli : SVG différent du rendu normal")
local unreachableSvg, unreachableLines = render({
  targetlines = 1
})
assert(#unreachableLines == baseCount, "cible impossible atteinte")
assert(not Engine.targetlines_achieved, "cible impossible signalée")
assert(unreachableSvg == baseSvg, "cible impossible : SVG modifié")
local sameSvg, sameLines = render({
  targetlines = baseCount
})
assert(#sameLines == baseCount, "cible égale : lignes changées")
assert(Engine.targetlines_achieved, "cible égale non signalée")
assert(Engine.lyric_width_scale == 1, "cible égale : échelle changée")
assert(sameSvg == baseSvg, "cible égale : SVG changé")
render({
  targetlines = baseCount - 1,
  targetlines_max_passes = 3
})
assert(Engine.targetlines_passes <= 3, "trop de passes : " .. tostring(Engine.targetlines_passes))
local ctxt = E.ChantContext.new()
ctxt:setLyricWidthScale(0.93, {
  0.93,
  1.0
})
assert(ctxt.lyricWidthScale == 0.93, "borne basse non appliquée")
ctxt:setLyricWidthScale(0.93)
assert(ctxt.lyricWidthScale == 0.93, "plage par défaut changée")
assert((render({
  targetlines = { }
})) == baseSvg, "option vide non ignorée")
assert((render({
  targetlines = "x"
})) == baseSvg, "option invalide non ignorée")
return print("targetlines_spec: ok")
