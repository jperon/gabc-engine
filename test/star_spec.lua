local Engine = require("gabc_engine")
require("gabc_env").set(require("gabc_pure"))
local source = [[name: T;
%%
(c3) no(ji)vum :(ij..) *(:) qui(ig)a(hi) mi(i)ra(i)bí(i!jwk)li(i')a(h) fe(hhh)cit.(fe..)]]
local gapSource = [[name: T;
%%
(c3) no(ji) / / vum :(ij..) *(:) qui(ig)a(hi) mi(i)ra(i)bí(i!jwk)li(i')a(h) fe(hhh)cit.(fe..)]]
local gapSource3 = [[name: T;
%%
(c3) no(ji) / / / vum :(ij..) *(:) qui(ig)a(hi) mi(i)ra(i)bí(i!jwk)li(i')a(h) fe(hhh)cit.(fe..)]]
local findText
findText = function(svg, groupClass, needle)
  local pattern = '<g class="ChantNotationElement ' .. groupClass .. '" transform="translate%(([%d%.%-]+),0%)" ><text[^>]- x="([%d%.%-]+)"[^>]-font%-size="([%d%.]+)"[^>]->(.-)</text>'
  for gx, tx, size, body in svg:gmatch(pattern) do
    if body:find(needle, 1, true) then
      return tonumber(gx), tonumber(tx), tonumber(size), body
    end
  end
  return nil
end
local effectiveSize
effectiveSize = function(size, body)
  local px = body:match('font%-size="([%d%.]+)"')
  if px then
    return tonumber(px)
  end
  local pct = body:match("font%-size:%s*([%d%.]+)%%")
  if pct then
    return size * tonumber(pct) / 100
  end
  px = body:match("font%-size:%s*([%d%.]+)px")
  if px then
    return tonumber(px)
  else
    return size
  end
end
local lyricBoxes
lyricBoxes = function(line)
  local boxes = { }
  local pattern = '<g class="ChantNotationElement [^"]*" transform="translate%(([%d%.%-]+),0%)" ><text[^>]- x="([%d%.%-]+)" y="([%d%.%-]+)"[^>]-font%-size="([%d%.]+)"[^>]->(.-)</text>'
  for gx, tx, ty, size, body in line:gmatch(pattern) do
    local text = body:gsub('<tspan[^>]->', ''):gsub('</tspan>', '')
    local left = tonumber(gx) + tonumber(tx)
    boxes[#boxes + 1] = {
      left = left,
      right = left + #text * tonumber(size) / 2,
      y = tonumber(ty)
    }
  end
  return boxes
end
local checkNoOverlap
checkNoOverlap = function(svg, label)
  local pos = 1
  while true do
    local start = svg:find('<g class="chantLine"', pos, true)
    if not (start) then
      break
    end
    local nextStart = svg:find('<g class="chantLine"', start + 1, true)
    local chunk = svg:sub(start, (nextStart or #svg + 1) - 1)
    local boxes = lyricBoxes(chunk)
    for j = 1, #boxes - 1 do
      local a, b = boxes[j], boxes[j + 1]
      if a.y == b.y then
        assert(a.right <= b.left + 0.0001, tostring(label) .. " : paroles chevauchées (" .. tostring(a.right) .. " > " .. tostring(b.left) .. ")")
      end
    end
    pos = nextStart or #svg + 1
  end
end
local checkSize
checkSize = function(label, staff, text)
  Engine.set_base_sizes(staff, text)
  local svg, _, err = Engine.render(source, 1000)
  assert(svg, "rendu impossible : " .. tostring(label) .. " (" .. tostring(err) .. ")")
  local size, body
  _, _, size, body = findText(svg, "FullBar", ">*<")
  assert(size, "astérisque introuvable : " .. tostring(label))
  local effective = effectiveSize(size, body)
  assert(effective >= 1.3 * size, tostring(label) .. " : astérisque " .. tostring(effective) .. " < 130 % des paroles " .. tostring(size))
  return assert(body:match('dy="[^"]+"'), tostring(label) .. " : astérisque sans descente dy")
end
checkSize("taille par défaut", nil, nil)
checkSize("grande taille", 40.889, 61.333)
local checkGap
checkGap = function(label, staff, text, gapSrc, gapWidth)
  if gapSrc == nil then
    gapSrc = gapSource
  end
  if gapWidth == nil then
    gapWidth = 475
  end
  Engine.set_base_sizes(staff, text)
  local svg, _, err = Engine.render(gapSrc, gapWidth)
  assert(svg, "rendu impossible : " .. tostring(label) .. " (" .. tostring(err) .. ")")
  if staff then
    checkNoOverlap(svg, label)
  end
  local vx, vtx, vsize = findText(svg, "Podatus", "vum :")
  assert(vx, "« vum : » introuvable : " .. tostring(label))
  local bx, btx, bsize, body = findText(svg, "FullBar", ">*<")
  assert(bx, "astérisque introuvable : " .. tostring(label))
  local vright = vx + vtx + 5 * vsize / 2
  local astleft = bx + btx
  local astright = astleft + effectiveSize(bsize, body) / 2
  local margin = bsize / 2
  assert(astleft >= vright + margin, tostring(label) .. " : astérisque à " .. tostring(astleft) .. ", « vum : » finit à " .. tostring(vright) .. " (marge " .. tostring(margin) .. ")")
  return assert(astright <= gapWidth + 0.0001, tostring(label) .. " : astérisque déborde du système (" .. tostring(astright) .. " > " .. tostring(gapWidth) .. ")")
end
checkGap("taille par défaut", nil, nil)
checkGap("grande taille", 40.889, 61.333)
checkGap("recul à travers une parole", 40.889, 61.333, gapSource3, 485)
local eolSource = [[name: T;
%%
(c3) no(g)a(h) *(:) (z) qui(i)a(j)]]
local findCustos
findCustos = function(svg)
  for x in svg:gmatch('<g class="ChantNotationElement Custos" transform="translate%(([%d%.%-]+),0%)" >') do
    return tonumber(x)
  end
  return nil
end
local findBarWidth
findBarWidth = function(svg)
  for w in svg:gmatch('<g class="ChantNotationElement FullBar" .-width="([%d%.]+)"') do
    return tonumber(w)
  end
  return 0
end
local checkEol
checkEol = function(label, staff, text, src, width, clearPrev, noOverlap)
  if clearPrev == nil then
    clearPrev = false
  end
  if noOverlap == nil then
    noOverlap = true
  end
  Engine.set_base_sizes(staff, text)
  local svg, _, err = Engine.render(src, width)
  assert(svg, "rendu impossible : " .. tostring(label) .. " (" .. tostring(err) .. ")")
  if noOverlap then
    checkNoOverlap(svg, label)
  end
  local bx, btx, bsize, body = findText(svg, "FullBar", ">*<")
  assert(bx, "astérisque introuvable : " .. tostring(label))
  local custos = findCustos(svg)
  assert(custos, "custos introuvable : " .. tostring(label))
  local barWidth = findBarWidth(svg)
  local space = bsize / 4
  assert(bx + barWidth <= custos - space + 0.0001, tostring(label) .. " : barre finit à " .. tostring(bx + barWidth) .. ", custos à " .. tostring(custos) .. " (espace " .. tostring(space) .. ")")
  local astleft = bx + btx
  local astright = astleft + effectiveSize(bsize, body) / 2
  assert(astright <= width + 0.0001, tostring(label) .. " : astérisque déborde du système (" .. tostring(astright) .. " > " .. tostring(width) .. ")")
  if clearPrev then
    local barPos = svg:find('<g class="ChantNotationElement FullBar"', 1, true)
    local boxes = lyricBoxes(svg:sub(1, barPos - 1))
    local prev = boxes[#boxes]
    assert(prev, "parole précédente introuvable : " .. tostring(label))
    return assert(astleft >= prev.right + bsize / 2 - 0.05, tostring(label) .. " : astérisque à " .. tostring(astleft) .. ", parole précédente finit à " .. tostring(prev.right))
  end
end
checkEol("fin de système, taille par défaut", nil, nil, eolSource, 105)
local eolRecoilSource = [[name: T;
%%
(c3) a(f) (,) b(g) c(h) *(:) (z) d(i)]]
checkEol("recul à travers une notation à paroles", nil, nil, eolRecoilSource, 142, true)
local eolWideSource = [[name: T;
%%
(c3) Can(ehg)tá(hi)te(i) Dó(i)mi(i)no(i) cán(ik)ti(j)cum(j) no(ji)vum:(ij) *(:) qui(ig)a(hi) mi(i)ra(i)bí(i!jwk)li(i)a(h) fe(hhh)cit.(fe) (::)]]
checkEol("astérisque après une parole longue", nil, nil, eolWideSource, 400, true, false)
local coupledSource = [[name: T;
%%
(c4) mi(jk)hi :(j.) (:) * et(jh~) sé(hj)mi(j)tas(j)]]
local spanBaselines
spanBaselines = function(svg, needle)
  local pattern = '<g class="ChantNotationElement [^"]*" transform="translate%(([%d%.%-]+),0%)" ><text[^>]- x="([%d%.%-]+)" y="([%d%.%-]+)"[^>]-font%-size="([%d%.]+)"[^>]->(.-)</text>'
  for gx, tx, ty, size, body in svg:gmatch(pattern) do
    if body:find(needle, 1, true) then
      local base = tonumber(ty)
      local shift = 0
      local out = { }
      for attrs, txt in body:gmatch('<tspan([^>]*)>(.-)</tspan>') do
        local fs = tonumber(size)
        local pct = attrs:match("font%-size:%s*([%d%.]+)%%")
        local px = attrs:match("font%-size:%s*([%d%.]+)px")
        if pct then
          fs = fs * tonumber(pct) / 100
        elseif px then
          fs = tonumber(px)
        end
        local dy = attrs:match('dy="([%d%.%-]+)em"')
        if dy then
          shift = shift + (tonumber(dy) * fs)
        end
        out[#out + 1] = {
          text = txt,
          baseline = base + shift
        }
      end
      return out
    end
  end
  return nil
end
Engine.set_base_sizes(nil, nil)
local svg, _, err = Engine.render(coupledSource, 800)
assert(svg, "rendu impossible : astérisque et syllabe liés (" .. tostring(err) .. ")")
local etSpans = spanBaselines(svg, "et")
local seSpans = spanBaselines(svg, "sé")
assert(etSpans and seSpans, "« et » ou « sé » introuvable")
local ast, et, se = nil, nil, nil
for _index_0 = 1, #etSpans do
  local s = etSpans[_index_0]
  if s.text:find("*", 1, true) then
    ast = s
  end
  if s.text:find("et", 1, true) then
    et = s
  end
end
for _index_0 = 1, #seSpans do
  local s = seSpans[_index_0]
  if s.text:find("sé", 1, true) then
    se = s
  end
end
assert(ast and et and se, "tspan « * », « et » ou « sé » introuvable")
assert(ast.baseline > et.baseline + 0.0001, "l'astérisque n'est pas descendu")
assert(math.abs(et.baseline - se.baseline) < 0.0001, "« et » (" .. tostring(et.baseline) .. ") n'est pas sur la ligne de base de « sé » (" .. tostring(se.baseline) .. ")")
return print("star_spec: ok")
