local harnais = require("harnais")
harnais.pure()
local E = require("exsurge.init")
local D = require("exsurge.drawing")
local Engine = require("gabc_engine")
local RATIO = 2.93
local source = table.concat({
  "name: T;",
  "annotation: Comm.;",
  "annotation: 7;",
  "%%",
  "(c4) Al(f)le(g)lu(h)ia(i) (::)"
}, "\n")
source = source .. "\n"
local layout
layout = function(opts)
  opts = opts or { }
  local ctxt = E.ChantContext.new()
  local dimensions = {
    dropcapscale = 8
  }
  if opts.staffsize then
    dimensions.staffsize = opts.staffsize
  end
  ctxt:setDimensions(dimensions)
  ctxt:setFont("Fake", opts.textSize or 14.4, { }, {
    Regular = E.fakeFont
  })
  if opts.scale then
    ctxt:setAnnotationScale(opts.scale)
  end
  local mappings = E.createMappingsFromSource(ctxt, source)
  local score = E.ChantScore.new(ctxt, mappings, true)
  score.annotation = D.Annotations.new(ctxt, "Comm.", "7")
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, 400)
  return ctxt, score
end
local baseCtxt = layout()
assert(math.abs(baseCtxt.textStyles.annotation.size - RATIO * baseCtxt.staffInterval) < 1e-9, "annotation non proportionnelle à la portée : " .. tostring(baseCtxt.textStyles.annotation.size) .. " ≠ " .. tostring(RATIO) .. " × " .. tostring(baseCtxt.staffInterval))
local bigTextCtxt = layout({
  textSize = 28.8
})
assert(math.abs(bigTextCtxt.textStyles.annotation.size - baseCtxt.textStyles.annotation.size) < 1e-9, "l'annotation suit le corps des paroles (textscale)")
local bigStaffCtxt = layout({
  staffsize = 2
})
assert(math.abs(bigStaffCtxt.textStyles.annotation.size - 2 * baseCtxt.textStyles.annotation.size) < 1e-9, "l'annotation ne suit pas la portée (staffsize)")
local baseScore
baseCtxt, baseScore = layout()
local scaledCtxt, scaledScore = layout({
  scale = 0.8
})
local baseAnn, scaledAnn = baseScore.annotation, scaledScore.annotation
assert(math.abs(scaledAnn.bounds.height - 0.8 * baseAnn.bounds.height) < 1e-9, "hauteur de l'annotation non multipliée par 0,8 : " .. tostring(scaledAnn.bounds.height) .. " ≠ 0,8 × " .. tostring(baseAnn.bounds.height))
assert(math.abs(scaledAnn.bounds.width - 0.8 * baseAnn.bounds.width) < 1e-9, "largeur de l'annotation non multipliée par 0,8")
assert(math.abs(scaledAnn.bounds.x - baseAnn.bounds.x) < 1e-9, "le centrage de l'annotation a changé")
assert(#scaledAnn.annotations == 2, "annotation à deux lignes")
assert(math.abs(scaledAnn.annotations[2].bounds.y - 0.8 * baseAnn.annotations[2].bounds.y) < 1e-9, "la seconde ligne de l'annotation n'est pas à l'échelle")
local baseCap, scaledCap = baseScore.dropCap, scaledScore.dropCap
local _list_0 = {
  "x",
  "y",
  "width",
  "height"
}
for _index_0 = 1, #_list_0 do
  local field = _list_0[_index_0]
  assert(math.abs(scaledCap.bounds[field] - baseCap.bounds[field]) < 1e-9, "lettrine modifiée (" .. tostring(field) .. ")")
end
assert(#baseScore.notes == #scaledScore.notes, "nombre de notes changé")
for i = 1, #baseScore.notes do
  local a, b = baseScore.notes[i], scaledScore.notes[i]
  local _list_1 = {
    "x",
    "y",
    "width",
    "height"
  }
  for _index_0 = 1, #_list_1 do
    local field = _list_1[_index_0]
    assert(math.abs(b.bounds[field] - a.bounds[field]) < 1e-9, "note " .. tostring(i) .. " modifiée (" .. tostring(field) .. ")")
  end
end
assert(baseScore:dropCapAndAnnotationSizes() ~= scaledScore:dropCapAndAnnotationSizes(), "annotationScale absent de la clé de tailles")
local svg
svg = function(opts)
  opts = opts or { }
  opts.dimensions = opts.dimensions or {
    dropcapscale = 8
  }
  local rendered, err = Engine.render(source, 400, opts)
  assert(rendered, "rendu impossible : " .. tostring(err))
  return rendered
end
local fontSize
fontSize = function(svg, cls)
  local body = svg:match("%." .. cls .. "%{([^}]*)}")
  assert(body, "classe " .. tostring(cls) .. " absente")
  return tonumber(body:match("font%-size:([%d%.]+)px"))
end
local annotationSizes
annotationSizes = function(svg)
  local sizes = { }
  for size in svg:gmatch('<text[^>]-class="annotation"[^>]-font%-size="([%d%.]+)"') do
    sizes[#sizes + 1] = tonumber(size)
  end
  return sizes
end
local uses
uses = function(svg)
  local out = { }
  for tag in svg:gmatch("<use[^>]*>") do
    out[#out + 1] = tag
  end
  return out
end
local staffLines
staffLines = function(svg)
  local out = { }
  for tag in svg:gmatch("<line[^>]*>") do
    out[#out + 1] = tag
  end
  return out
end
local staffGap
staffGap = function(svg)
  local ys = { }
  for y in svg:gmatch('<line[^>]-y1="([%d%.%-]+)"') do
    table.insert(ys, tonumber(y))
  end
  assert(#ys >= 2, "lignes de portée introuvables")
  return ys[2] - ys[1]
end
local defaultSvg = svg({ })
assert(defaultSvg == svg({
  annotationScale = 1
}, "annotationScale 1 change le rendu par défaut"))
assert(math.abs(fontSize(defaultSvg, "annotation") - RATIO * staffGap(defaultSvg) / 2) < 1e-6, "corps CSS de l'annotation non proportionnel à la portée")
local scaledSvg = svg({
  annotationScale = 0.8
})
assert(math.abs(fontSize(scaledSvg, "annotation") - 0.8 * fontSize(defaultSvg, "annotation")) < 1e-9, "corps CSS de l'annotation non mis à l'échelle")
local baseSizes, scaledSizes = annotationSizes(defaultSvg), annotationSizes(scaledSvg)
assert(#baseSizes == 2 and #scaledSizes == 2, "deux lignes d'annotation attendues")
for i = 1, 2 do
  assert(math.abs(scaledSizes[i] - 0.8 * baseSizes[i]) < 1e-9, "ligne " .. tostring(i) .. " de l'annotation non mise à l'échelle")
end
assert(fontSize(scaledSvg, "dropCap") == fontSize(defaultSvg, "dropCap"), "lettrine modifiée")
local baseUses, scaledUses = uses(defaultSvg), uses(scaledSvg)
assert(#baseUses == #scaledUses, "notes modifiées")
for i = 1, #baseUses do
  assert(baseUses[i] == scaledUses[i], "note " .. tostring(i) .. " déplacée")
end
assert(table.concat(staffLines(defaultSvg), "\n") == table.concat(staffLines(scaledSvg), "\n"), "lignes de portée déplacées")
local bigStaffSvg = svg({
  dimensions = {
    dropcapscale = 8,
    staffsize = 2
  }
})
assert(math.abs(fontSize(bigStaffSvg, "annotation") - 2 * fontSize(defaultSvg, "annotation")) < 1e-6, "annotation non mise à l'échelle avec la portée")
assert(fontSize(bigStaffSvg, "lyric") == fontSize(defaultSvg, "lyric"), "les paroles ont suivi la portée")
return print("annotation_scale_spec: ok")
