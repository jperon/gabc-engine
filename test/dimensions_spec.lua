local init = require("exsurge.init")
local D = require("exsurge.drawing")
local source = "name: T;\n%%\n(c4) Ký(f)ri(g) san(g)ctus(gh) an(h)ge(hg)lus(gh) (::)\n"
local render
render = function(opts)
  return select(1, init.render_svg(source, 500, opts))
end
local auto_width
auto_width = function(opts)
  local svg = select(1, init.render_svg(source, 0, opts))
  return tonumber(svg:match('<svg[^>]-width="([%d%.]+)"'))
end
assert(render() == render({
  dimensions = { }
}))
local line_spacings
line_spacings = function(svg)
  local ys = { }
  for y in svg:gmatch('<line[^>]-y1="([^"]+)"') do
    table.insert(ys, tonumber(y))
  end
  local gaps = { }
  for i = 2, #ys do
    table.insert(gaps, ys[i] - ys[i - 1])
  end
  return gaps
end
local default_gaps = line_spacings(render())
local scaled_gaps = line_spacings(render({
  dimensions = {
    staffsize = 2
  }
}))
assert(#default_gaps > 0 and #scaled_gaps == #default_gaps)
for i = 1, #default_gaps do
  assert(math.abs(scaled_gaps[i] - 2 * default_gaps[i]) < 1e-9)
end
local wider = auto_width({
  dimensions = {
    interwordspacenotes = 2
  }
})
assert(wider > auto_width())
local ctxt = D.ChantContext.new()
ctxt:setDimensions({
  interglyphspace = "2.54cm"
})
assert(math.abs(ctxt.dimensions.interglyphspace - 17.689212773109244) < 1e-9)
ctxt:setDimensions({
  staffsize = "200%"
})
assert(ctxt.dimensions.staffsize == 2)
ctxt = D.ChantContext.new()
assert(math.abs(ctxt.dimensions["bar@minima"] - 1.2696) < 0.001)
assert(math.abs(ctxt.dimensions["bar@finalfinalis"] - 2.0314) < 0.001)
assert((auto_width({
  dimensions = {
    ["bar@finalfinalis"] = 4
  }
})) > auto_width())
local ok, err = pcall(function()
  return ctxt:setDimensions({
    inconnue = 1
  })
end)
assert(not ok and err:match("dimension inconnue" and err:match("inconnue")))
ok, err = pcall(function()
  return ctxt:setDimensions({
    interglyphspace = "3zz"
  })
end)
assert(not ok and err:match("unité inconnue" and err:match("interglyphspace")))
local dropcap_font_size
dropcap_font_size = function(svg)
  return tonumber(svg:match('%.dropCap{[^}]-font%-size:([%d%.]+)px'))
end
local annotation_y
annotation_y = function(svg)
  return tonumber(svg:match('y="([%d%.%-]+)"[^>]-class="annotation"'))
end
local one_line_dropcap
one_line_dropcap = function(dimensions)
  return render({
    useDropCap = true,
    dropCapLines = 1,
    annotation = "VIII",
    dimensions = dimensions
  })
end
local default_dropcap = one_line_dropcap()
local scaled_dropcap = one_line_dropcap({
  dropcapscale = 3
})
assert(dropcap_font_size(default_dropcap) == 64)
assert(dropcap_font_size(scaled_dropcap) == 48)
assert(annotation_y(scaled_dropcap) > annotation_y(default_dropcap))
ctxt = D.ChantContext.new()
ctxt:setDimensions({
  dropcapscale = 3
})
assert(ctxt.textStyles.dropCap.size == 48)
ctxt = D.ChantContext.new()
ctxt:setFont("Fake", 16)
ctxt.textStyles.lyric.size = 7
ctxt:setGlyphScaling(1)
assert(ctxt.textStyles.lyric.size == 7)
ctxt.textStyles.dropCap.size = 99
ctxt:setDimensions({
  dropcapscale = 3
})
assert(ctxt.textStyles.dropCap.size == 99)
ctxt = D.ChantContext.new()
assert(ctxt.dimensions.intersyllablespacenotes == 2)
assert(D.DefaultTrailingSpace(ctxt) == 2 * ctxt.staffInterval)
return print("dimensions_spec: ok")
