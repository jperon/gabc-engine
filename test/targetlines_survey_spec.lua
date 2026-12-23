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
local tagged_render
tagged_render = function(count_for, log)
  return function(scale)
    local svg, lines = fake_render(count_for, log)(scale)
    lines.tag = scale
    return svg, lines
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
local zero_breaks_calls = 0
local zero_breaks
zero_breaks = function(svg, lines)
  zero_breaks_calls = zero_breaks_calls + 1
  return {
    1,
    2
  }
end
local zero = Engine.survey_series((tagged_render(step)), 1, 0.94, 1.04, 24, zero_breaks, 0, 11)
assert(#zero == #series, "variantes à 0 : série changée (" .. tostring(#zero) .. ")")
for i = 1, #series do
  assert(zero[i].lines == series[i].lines and zero[i].scale == series[i].scale, "variantes à 0 : entrée " .. tostring(i) .. " changée")
  assert(zero[i].breaks == nil and zero[i].extra == nil, "variantes à 0 : champ ajouté à l'entrée " .. tostring(i))
end
assert(zero_breaks_calls == 0, "variantes à 0 : bonnes coupures évaluées")
local flat_render = tagged_render(function()
  return 7
end)
local many_at_low
many_at_low = function(svg, lines)
  if lines.tag < 0.97 then
    return {
      1,
      2,
      3
    }
  end
  if lines.tag >= 1.03 then
    return {
      1,
      2
    }
  end
  return { }
end
local one
one, _ = Engine.survey_series(flat_render, 1, 0.94, 1.04, 24, many_at_low, 1, 11)
assert(#one == 2, "variantes à 1 : " .. tostring(#one) .. " entrées")
assert(one[1].lines == 7 and one[1].scale == 1 and one[1].breaks == 0 and one[1].extra == nil, "variantes à 1 : entrée de base changée")
assert(one[2].lines == 7 and one[2].extra == true, "variantes à 1 : pas d'extra")
assert(one[2].scale >= 0.96 and one[2].scale < 0.961, "variantes à 1 : échelle de l'extra " .. tostring(one[2].scale))
assert(one[2].breaks == 3, "variantes à 1 : coupures de l'extra " .. tostring(one[2].breaks))
local budget_breaks
budget_breaks = function(svg, lines)
  if lines.tag >= 1.03 then
    return {
      1,
      2
    }
  end
  if lines.tag < 0.97 then
    return {
      1
    }
  end
  return { }
end
local limited_variants
limited_variants, _ = Engine.survey_series(flat_render, 1, 0.94, 1.04, 5, budget_breaks, 1, 11)
assert(#limited_variants == 2 and limited_variants[2].scale >= 1.03, "variantes : l'échantillon est coupé par le budget du raffinement")
local greedy_breaks
greedy_breaks = function(svg, lines)
  local scale = lines.tag
  if scale >= 1.04 then
    return {
      1,
      2,
      3
    }
  end
  if scale < 0.95 then
    return {
      1,
      4
    }
  end
  if scale < 0.96 then
    return {
      4
    }
  end
  if scale < 0.97 then
    return {
      1,
      2
    }
  end
  return { }
end
local greedy_calls = { }
local greedy, greedyPasses = Engine.survey_series((tagged_render((function()
  return 7
end), greedy_calls)), 1, 0.94, 1.04, 24, greedy_breaks, 3, 11)
assert(#greedy == 3, "couverture gloutonne : " .. tostring(#greedy) .. " entrées")
assert(greedy[1].scale == 1 and greedy[1].extra == nil, "couverture : base")
assert(greedy[2].scale >= 1.04 and greedy[2].breaks == 3, "couverture : 1er choix " .. tostring(greedy[2].scale))
assert(greedy[3].scale >= 0.94 and greedy[3].scale < 0.95 and greedy[3].breaks == 2, "couverture : 2e choix " .. tostring(greedy[3].scale))
assert(greedyPasses == #greedy_calls, "couverture : passes " .. tostring(greedyPasses) .. " / appels " .. tostring(#greedy_calls))
local tie_breaks
tie_breaks = function(svg, lines)
  if lines.tag == 0.5 or lines.tag == 1.5 then
    return {
      6
    }
  end
  return { }
end
local tie = Engine.survey_series(flat_render, 1, 0.5, 1.5, 24, tie_breaks, 1, 3)
assert(#tie == 2 and tie[2].scale == 0.5, "égalité non départagée par la plus petite échelle : " .. tostring(tie[2] and tie[2].scale))
local again_greedy = Engine.survey_series((tagged_render((function()
  return 7
end))), 1, 0.94, 1.04, 24, greedy_breaks, 3, 11)
assert(#again_greedy == #greedy, "couverture non déterministe")
for i = 1, #greedy do
  assert(again_greedy[i].lines == greedy[i].lines and again_greedy[i].scale == greedy[i].scale and again_greedy[i].breaks == greedy[i].breaks and again_greedy[i].extra == greedy[i].extra, "couverture non déterministe au rang " .. tostring(i))
end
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
