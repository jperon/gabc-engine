require("gabc_env").set(require("gabc_pure"))
local E = require("exsurge.init")
local D = require("exsurge.drawing")
local Engine = require("gabc_engine")
local source = table.concat({
  "name: T;",
  "annotation: Comm.;",
  "annotation: 7;",
  "%%",
  "(c4) Al(f)le(g)lu(h)ia(i) (::)"
}, "\n")
source = source .. "\n"
local layout
layout = function(scale)
  local ctxt = E.ChantContext.new()
  ctxt:setFont("Fake", 14.4, { }, {
    Regular = E.fakeFont
  })
  if scale then
    ctxt:setAnnotationScale(scale)
  end
  local mappings = E.createMappingsFromSource(ctxt, source)
  local score = E.ChantScore.new(ctxt, mappings, true)
  score.annotation = D.Annotations.new(ctxt, "Comm.", "7")
  score:performLayout(ctxt)
  score:layoutChantLines(ctxt, 400)
  return ctxt, score
end
local baseCtxt, baseScore = layout()
local scaledCtxt, scaledScore = layout(0.8)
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
local defaultSvg = svg({ })
assert(defaultSvg == svg({
  annotationScale = 1
}, "annotationScale 1 change le rendu par défaut"))
assert(fontSize(defaultSvg, "annotation") == 12)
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
return print("annotation_scale_spec: ok")
