-- Port of the functions in Exsurge.Glyphs.ts (40a2f01), lines 1146-1362.
-- The glyph data itself lives in exsurge/glyphs.lua, generated from the TS
-- module; this module adds the porrectus swash, which is computed.

js = require "exsurge.js"

-- Glyphs.ts:1171
swashShapes = {
  { -52.75, 39.8, -34, -63.7, 51.9, 18.7, 62.9, 16, 1.08, 0.22, 21.5, 0.4, 0.96 }
  { -68.75, 32, -37.5, -67.2, 47.7, 18, 59.4, 19.1, 0.67, 0.35, 21.4, 0.69, 0.17 }
  { -70, 26.5, -38, -70.8, 43.3, 10.2, 57.3, 12.8, 0.62, 0.28, 11.6, 0.11, 0.83 }
  { -70, 27.8, -38, -73.1, 41.7, 9.6, 55.8, 9.9, 0.52, 0.3, 8.3, 0.05, 0.95 }
  { -70, 30.7, -46.1, -74.7, 40.2, 10.6, 52, 8.2, 0.52, 0.26, 6.8, 0.02, 0.92 }
}

-- Glyphs.ts:1180
swashWidths = { 302.344, 377.343, 377.344, 420, 462.656 }

-- Glyphs.ts:1188
porrectusSwashWidth = (interval) ->
  i = math.min 3, math.max(0, math.floor(interval) - 1)
  swashWidths[i + 1] + (interval - 1 - i) * (swashWidths[i + 2] - swashWidths[i + 1])

-- Glyphs.ts:1193
lerp = (p, q, k) -> { p[1] + k * (q[1] - p[1]), p[2] + k * (q[2] - p[2]) }

-- Glyphs.ts:1198
swashEdge = (p, q, angle, kp, kq) ->
  a = math.atan2(q[2] - p[2], q[1] - p[1]) + (angle * math.pi) / 180
  meet = { p[1] + (q[2] - p[2]) / math.tan(a), q[2] }
  { p, lerp(p, meet, kp), lerp(q, meet, kq), q }

-- Glyphs.ts:1205
pointOn = (c, t) ->
  u = 1 - t
  out = {}
  for i = 1, 2
    out[i] = u * u * u * c[1][i] + 3 * u * u * t * c[2][i] + 3 * u * t * t * c[3][i] + t * t * t * c[4][i]
  out

-- Glyphs.ts:1213
splitCurve = (c, t) ->
  p01 = lerp c[1], c[2], t
  p12 = lerp c[2], c[3], t
  p23 = lerp c[3], c[4], t
  p012 = lerp p01, p12, t
  p123 = lerp p12, p23, t
  mid = lerp p012, p123, t
  { { c[1], p01, p012, mid }, { mid, p123, p23, c[4] } }

-- Glyphs.ts:1221
inward = (p, q) ->
  dx = q[1] - p[1]
  dy = q[2] - p[2]
  length = js.jshypot dx, dy
  { -dy / length, dx / length }

-- Glyphs.ts:1229
insetCurve = (c, d, pieces) ->
  insetPieces = {}
  for i = pieces, 1, -1
    { piece, rest } = splitCurve c, 1 / i
    c = rest
    n0 = inward piece[1], piece[2]
    n1 = inward piece[3], piece[4]
    half = (splitCurve piece, 0.5)[1]
    nMid = inward half[3], half[4]
    p0 = { piece[1][1] + d * n0[1], piece[1][2] + d * n0[2] }
    p3 = { piece[4][1] + d * n1[1], piece[4][2] + d * n1[2] }
    u0 = { n0[2], -n0[1] }
    u1 = { n1[2], -n1[1] }
    rx = ((half[4][1] + d * nMid[1] - (p0[1] + p3[1]) / 2) * 8) / 3
    ry = ((half[4][2] + d * nMid[2] - (p0[2] + p3[2]) / 2) * 8) / 3
    det = u1[1] * u0[2] - u0[1] * u1[2]
    a = (u1[1] * ry - rx * u1[2]) / det
    b = (u0[1] * ry - u0[2] * rx) / det
    if not (math.abs(det) > 1e-3 and a > 0 and b > 0)
      a = js.jshypot piece[2][1] - piece[1][1], piece[2][2] - piece[1][2]
      b = js.jshypot piece[4][1] - piece[3][1], piece[4][2] - piece[3][2]
    insetPieces[#insetPieces + 1] = {
      p0
      { p0[1] + a * u0[1], p0[2] + a * u0[2] }
      { p3[1] - b * u1[1], p3[2] - b * u1[2] }
      p3
    }
  insetPieces

-- Glyphs.ts:1259
-- Returns { 0-based curve index, curve } like the TS tuple.
crossing = (curves, x, after, fromEnd) ->
  fromEnd = false if fromEnd == nil
  for k = 0, #curves - 1
    i = if fromEnd then #curves - 1 - k else k
    c = curves[i + 1]
    f = (t) -> (pointOn c, t)[1] - x
    for s = 0, 15
      lo = if fromEnd then 1 - s / 16 else s / 16
      hi = if fromEnd then lo - 1 / 16 else lo + 1 / 16
      continue if f(lo) * f(hi) > 0
      for _ = 1, 30
        mid = (lo + hi) / 2
        if f(lo) * f(mid) <= 0
          hi = mid
        else
          lo = mid
      part = (splitCurve c, (lo + hi) / 2)
      return { i, part[if after then 2 else 1] }
  error "porrectusSwash: the hole's edges don't meet"

-- Glyphs.ts:1277
pathPoint = (p) ->
  js.numstr(js.jsround(p[1] * 1000) / 1000) .. " " .. js.numstr(js.jsround(p[2] * 1000) / 1000)

-- Glyphs.ts:1281
pathData = (curves) ->
  last = pathPoint curves[1][1]
  data = "M" .. last
  for c in *curves
    start = pathPoint c[1]
    endp = pathPoint c[4]
    data = data .. "L" .. start if start != last
    if c[2] != c[1] or c[3] != c[4]
      data = data .. "C" .. pathPoint(c[2]) .. " " .. pathPoint(c[3]) .. " " .. pathPoint(c[4])
    elseif endp != start
      data = data .. "L" .. endp
    last = endp
  data .. "z"

reverse = (a) ->
  out = {}
  for i = #a, 1, -1
    out[#out + 1] = a[i]
  out

-- Glyphs.ts:1299
porrectusSwash = (drop, width, hollow) ->
  hollow = false if hollow == nil
  at = math.min 4, math.max(0, drop / 100 - 1)
  row = math.min 3, math.floor at
  shape = {}
  for i = 1, 13
    value = swashShapes[row + 1][i]
    shape[i] = value + (at - row) * (swashShapes[row + 2][i] - value)
  aT, tX, tY, cY, rY, eX, eY, d0, l0, l1, d1, l2, l3 = unpack shape
  x1 = width - 50
  A = { -50, aT }
  B = { -50, aT + 118.75 }
  T = { x1 - tX, drop + tY }
  C = { x1, drop + cY }
  R = { x1, drop + rY }
  E = { x1 - eX, drop + eY }
  top = swashEdge A, T, d0, l0, l1
  upturn = { T, { T[1] + 8.5, T[2] }, { x1 - 8.1, C[2] + 29.2 }, C }
  bottom = reverse swashEdge(B, E, d1, l3, l2)
  paths = {
    { type: "positive", data: pathData { top, upturn, { C, C, R, R }, { R, { x1, R[2] + 10.8 }, { E[1] + 5.9, E[2] }, E }, bottom } }
  }

  if hollow
    d = 18
    tops = insetCurve top, d, 4
    upturns = insetCurve upturn, d, 2
    bottoms = insetCurve bottom, d, 4
    { ta, topFrom } = crossing tops, -50 + d, true
    { tc, upturnTo } = crossing upturns, x1 - d, false
    level = bottoms[1][1][1] < x1 - d
    te = nil
    bottomFrom = nil
    if level
      te = 0
      bottomFrom = bottoms[1]
    else
      { te, bottomFrom } = crossing bottoms, x1 - d, true, true
    { tb, bottomTo } = crossing bottoms, -50 + d, false
    bottomPart = {}
    if te == tb
      bottomPart = { (crossing { bottomFrom }, -50 + d, false)[2] }
    else
      bottomPart[#bottomPart + 1] = bottomFrom
      for i = te + 2, tb
        bottomPart[#bottomPart + 1] = bottoms[i]
      bottomPart[#bottomPart + 1] = bottomTo
    corner = { x1 - d, bottoms[1][1][2] }
    negative = { topFrom }
    for i = ta + 2, #tops
      negative[#negative + 1] = tops[i]
    for i = 1, tc
      negative[#negative + 1] = upturns[i]
    negative[#negative + 1] = upturnTo
    if level
      negative[#negative + 1] = { corner, corner, corner, corner }
    for part in *bottomPart
      negative[#negative + 1] = part
    paths[#paths + 1] = { type: "negative", data: pathData negative }

  above = math.max -aT, -C[2]
  {
    paths: paths
    bounds: { x: 0, y: 0, width: width, height: above + E[2] }
    origin: { x: 50, y: above }
    align: "left"
  }

return { :porrectusSwashWidth, :porrectusSwash }
