package.path = "./?.lua;./?/init.lua;" .. package.path
local Engine = require("gabc_engine")
require("gabc_env").set(require("gabc_pure"))
local read
read = function(path)
  local f = assert(io.open(path, "rb"))
  local data = f:read("*a")
  f:close()
  return data
end
local fake_render
fake_render = function(count_for, log)
  return function(scale)
    if log then
      log[#log + 1] = scale
    end
    local count = count_for(scale)
    local lines = { }
    for i = 1, count do
      lines[i] = { }
    end
    return '<svg width="200" height="100"></svg>', lines
  end
end
local step
step = function(scale)
  if scale < 0.96 then
    return 8
  elseif scale < 1.02 then
    return 9
  else
    return 10
  end
end
local calls = { }
local series, passes, base = Engine.survey_series((fake_render(step, calls)), 1, 0.94, 1.04, 24)
assert(#series == 3, "série incomplète : " .. tostring(#series))
assert(series[1].lines == 8 and series[2].lines == 9 and series[3].lines == 10, "comptes non triés")
assert(series[1].scale > 0.959 and series[1].scale < 0.96, "échelle de 8 : " .. tostring(series[1].scale))
assert(series[2].scale == 1, "échelle de 9 : " .. tostring(series[2].scale))
assert(series[3].scale >= 1.02 and series[3].scale < 1.021, "échelle de 10 : " .. tostring(series[3].scale))
assert(series[1].width == 200 and series[1].height == 100, "taille du SVG absente")
assert(base.count == 9 and base.svg, "évaluation de base absente")
assert(passes == #calls and passes <= 24, "passes " .. tostring(passes) .. " / appels " .. tostring(#calls))
local again, againPasses = Engine.survey_series((fake_render(step)), 1, 0.94, 1.04, 24)
assert(againPasses == passes, "passes non déterministes")
for i = 1, #series do
  assert(again[i].lines == series[i].lines and again[i].scale == series[i].scale, "série non déterministe au rang " .. tostring(i))
end
local _, limited = Engine.survey_series((fake_render(step)), 1, 0.94, 1.04, 5)
assert(limited <= 5, "budget dépassé : " .. tostring(limited))
local flat, flatPasses = Engine.survey_series((fake_render((function()
  return 7
end))), 1, 0.94, 1.04, 24)
assert(#flat == 1 and flat[1].lines == 7 and flat[1].scale == 1, "compte constant mal sondé")
assert(flatPasses == 3, "passes du compte constant : " .. tostring(flatPasses))
local failed, failedBase, failure
failed, _, failedBase, failure = Engine.survey_series((function()
  return nil, nil, "échec"
end), 1, 0.94, 1.04, 24)
assert(failed == nil and failedBase == nil and failure == "échec", "échec non propagé")
local source = read("test/corpus/ad-te-levavi-optimal.gabc")
local width = 180
local started = os.clock()
series, passes = Engine.line_counts(source, width, {
  targetlines_min_scale = 0.94,
  targetlines_max_scale = 1.03,
  survey_max_passes = 24
})
local elapsed = os.clock() - started
assert(Engine.targetlines_series == series, "série non exposée par line_counts")
local byCount = { }
for _index_0 = 1, #series do
  local entry = series[_index_0]
  byCount[entry.lines] = entry
end
assert(byCount[12], "N (12) absent")
assert(byCount[11], "N-1 (11) absent")
assert(byCount[13], "N+1 (13) absent")
assert(byCount[12].scale == 1, "N n'est pas à l'échelle 1")
assert(byCount[11].scale >= 0.94 and byCount[11].scale < 0.96, "échelle de N-1 : " .. tostring(byCount[11].scale))
assert(byCount[13].scale > 1.02 and byCount[13].scale <= 1.03, "échelle de N+1 : " .. tostring(byCount[13].scale))
assert(passes <= 24, "passes réelles : " .. tostring(passes))
local _list_0 = {
  11,
  12,
  13
}
for _index_0 = 1, #_list_0 do
  local target = _list_0[_index_0]
  Engine.render(source, width, {
    targetlines = target,
    targetlines_min_scale = 0.94,
    targetlines_max_scale = 1.03
  })
  assert(Engine.targetlines_achieved, "targetlines " .. tostring(target) .. " non atteint")
  assert(Engine.line_count == target, "targetlines " .. tostring(target) .. " a donné " .. tostring(Engine.line_count))
end
return print(string.format("targetlines_survey_spec: ok (%d passes, %.2fs)", passes, elapsed))
