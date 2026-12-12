local Engine = require("gabc_engine")
require("gabc_env").set(require("gabc_pure"))
local source = [[name: T;
%%
(c3) no(ji)vum :(ij..) *(:) qui(ig)a(hi) mi(i)ra(i)bí(i!jwk)li(i')a(h) fe(hhh)cit.(fe..)]]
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
return print("star_spec: ok")
