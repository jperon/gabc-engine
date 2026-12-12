local init = require("exsurge.init")
local source = "(c4) A(g) (::)\n"
local render
render = function(opts)
  return select(1, init.render_svg(source, 500, opts))
end
local staff_gap
staff_gap = function(svg)
  local ys = { }
  for y in svg:gmatch('<line[^>]-y1="([^"]+)"') do
    table.insert(ys, tonumber(y))
  end
  assert(#ys >= 2, "lignes de portée introuvables")
  return ys[2] - ys[1]
end
local punctum_scale
punctum_scale = function(svg)
  local s = svg:match('id="PunctumQuadratum"[^>]-transform="scale%(([%d%.]+)%)"')
  assert(s, "échelle du punctum introuvable")
  return tonumber(s)
end
local base = render()
local scaled = render({
  dimensions = {
    staffsize = 2
  }
})
local base_gap, scaled_gap = staff_gap(base), staff_gap(scaled)
assert(math.abs(scaled_gap - 2 * base_gap) < 1e-9)
local base_ratio = punctum_scale(base) / base_gap
local scaled_ratio = punctum_scale(scaled) / scaled_gap
assert(math.abs(scaled_ratio - base_ratio) <= 0.02 * base_ratio)
return print("staffsize_spec: ok")
