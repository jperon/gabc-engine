-- staffsize (\\grechangestaffsize) met toute la notation à l'échelle :
-- l'interligne ET les glyphes gardent leurs proportions. Les paroles ont
-- leur propre facteur (textscale) et ne sont pas concernées.
init = require "exsurge.init"

source = "(c4) A(g) (::)\n"
render = (opts) -> select 1, init.render_svg source, 500, opts

staff_gap = (svg) ->
  ys = {}
  for y in svg\gmatch '<line[^>]-y1="([^"]+)"'
    table.insert ys, tonumber y
  assert #ys >= 2, "lignes de portée introuvables"
  ys[2] - ys[1]

punctum_scale = (svg) ->
  s = svg\match 'id="PunctumQuadratum"[^>]-transform="scale%(([%d%.]+)%)"'
  assert s, "échelle du punctum introuvable"
  tonumber s

base = render!
scaled = render { dimensions: { staffsize: 2 } }
base_gap, scaled_gap = staff_gap(base), staff_gap(scaled)
-- L'interligne double.
assert math.abs(scaled_gap - 2 * base_gap) < 1e-9
-- Le rapport hauteur de punctum / interligne ne bouge pas (tolérance 2 %).
base_ratio = punctum_scale(base) / base_gap
scaled_ratio = punctum_scale(scaled) / scaled_gap
assert math.abs(scaled_ratio - base_ratio) <= 0.02 * base_ratio

print "staffsize_spec: ok"
