package.path = "./?.lua;./?/init.lua;" .. package.path
local Engine = require("gabc_engine")
require("gabc_env").set(require("gabc_pure"))
local body = table.concat((function()
  local _accum_0 = { }
  local _len_0 = 1
  for _ = 1, 20 do
    _accum_0[_len_0] = "Al(f)le(g)lu(h)ia(i) "
    _len_0 = _len_0 + 1
  end
  return _accum_0
end)())
local source
source = function(header)
  return "name: Probe;\n" .. header .. "%%\n(c4) " .. body .. " (::)"
end
local staff_lefts
staff_lefts = function(svg)
  local starts
  do
    local _accum_0 = { }
    local _len_0 = 1
    for i in svg:gmatch('()<g class="chantLine"') do
      _accum_0[_len_0] = i
      _len_0 = _len_0 + 1
    end
    starts = _accum_0
  end
  local out = { }
  for k = 1, #starts do
    local chunk = svg:sub(starts[k], (starts[k + 1] or #svg + 1) - 1)
    out[#out + 1] = tonumber(chunk:match('x1="([%d%.%-]+)"[^>]-class="staffLine"'))
  end
  return out
end
local drop_caps
drop_caps = function(svg)
  return select(2, svg:gsub('class="dropCap"', ""))
end
local check
check = function(label, header, opts, linesBeside, expectDropCap)
  if expectDropCap == nil then
    expectDropCap = true
  end
  local svg, err = Engine.render(source(header), 400, opts)
  assert(svg, tostring(label) .. ": rendu impossible: " .. tostring(err))
  local xs = staff_lefts(svg)
  assert(#xs >= linesBeside + 1, tostring(label) .. ": " .. tostring(#xs) .. " systèmes, il en faut " .. tostring(linesBeside + 1))
  if expectDropCap then
    assert(drop_caps(svg) == 1, tostring(label) .. ": lettrine absente")
    assert(xs[1] > 0, tostring(label) .. ": première ligne non en retrait")
    for i = 2, linesBeside do
      assert(math.abs(xs[i] - xs[1]) < 0.01, tostring(label) .. ": ligne " .. tostring(i) .. " à " .. tostring(xs[i]) .. " au lieu de " .. tostring(xs[1]) .. " (retrait)")
    end
    return assert(xs[linesBeside + 1] == 0, tostring(label) .. ": ligne " .. tostring(linesBeside + 1) .. " encore en retrait (" .. tostring(xs[linesBeside + 1]) .. ")")
  else
    return assert(drop_caps(svg) == 0, tostring(label) .. ": lettrine inattendue")
  end
end
check("défaut", "", { }, 1)
check("initial-style 0", "initial-style: 0;\n", { }, 0, false)
check("initial-style 1", "initial-style: 1;\n", { }, 1)
check("initial-style 2", "initial-style: 2;\n", { }, 2)
check("initial-style 3", "initial-style: 3;\n", { }, 3)
check("initial-style 4", "initial-style: 4;\n", { }, 4)
check("option 2 sur en-tête 1", "initial-style: 1;\n", {
  dropCapLines = 2
}, 2)
check("option 1 sur en-tête 3", "initial-style: 3;\n", {
  dropCapLines = 1
}, 1)
check("option 0 sur en-tête 2", "initial-style: 2;\n", {
  dropCapLines = 0
}, 0, false)
return print("dropcap_lines_spec: ok")
