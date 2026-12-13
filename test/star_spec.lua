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
