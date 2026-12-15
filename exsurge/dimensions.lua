local tex = require("exsurge.texlengths")
local defs = {
  staffsize = {
    gregorio = "\\grechangestaffsize",
    default = 1,
    kind = "ratio",
    description = "facteur de la taille de portée (interligne)"
  },
  stafflinethickness = {
    gregorio = "\\grechangestafflinethickness",
    default = 1,
    kind = "ratio",
    description = "facteur de l'épaisseur des lignes de portée et de neume"
  },
  interglyphspace = {
    gregorio = "interglyphspace",
    default = 0.5,
    kind = "length",
    description = "espace entre glyphes d'un neume (intraNeumeSpacing)"
  },
  intersyllablespacenotes = {
    gregorio = "intersyllablespacenotes",
    default = 2,
    kind = "length",
    description = "espace entre syllabes d'un même mot (2 = 1 interligne)"
  },
  spaceafterlineclef = {
    gregorio = "spaceafterlineclef",
    default = tex.texLengthToStaffIntervals("0.23cm"),
    kind = "length",
    description = "espace entre la clé de début de ligne et la première note"
  },
  interwordspacenotes = {
    gregorio = "interwordspacenotes",
    default = 0.5,
    kind = "length",
    description = "espace entre mots"
  },
  alterationspace = {
    gregorio = "alterationspace",
    default = 1,
    kind = "length",
    description = "espace après une altération (bémol, bécarre)"
  },
  spaceabovelines = {
    gregorio = "spaceabovelines",
    default = 2,
    kind = "length",
    description = "espace minimal au-dessus de la portée"
  },
  spacelinestext = {
    gregorio = "spacelinestext",
    default = 1,
    kind = "length",
    description = "espace entre la portée et les paroles"
  },
  spacebetweensystems = {
    gregorio = nil,
    default = 1.5,
    kind = "length",
    description = "espace ajouté entre deux systèmes"
  },
  maxextraspace = {
    gregorio = nil,
    default = 0.5,
    kind = "length",
    description = "extension maximale d'une ligne justifiée"
  },
  afterinitialshift = {
    gregorio = "afterinitialshift",
    default = 1,
    kind = "length",
    description = "espace autour de la lettrine"
  },
  dropcapscale = {
    gregorio = nil,
    default = 4,
    kind = "ratio",
    description = "taille de la lettrine texte, en multiple de la taille du texte"
  },
  annotationpadding = {
    gregorio = nil,
    default = 1,
    kind = "length",
    description = "marge de l'annotation au-dessus de la lettrine"
  },
  annotationseparation = {
    gregorio = "annotationseparation",
    default = 0.25,
    kind = "length",
    description = "espace entre deux lignes d'annotation"
  },
  ledgerlineoverhang = {
    gregorio = nil,
    default = 1.0157,
    kind = "length",
    description = "débord des lignes supplémentaires"
  },
  custosledgerlineoverhang = {
    gregorio = nil,
    default = 0.6347,
    kind = "length",
    description = "débord des lignes supplémentaires du custos"
  },
  condensingtolerance = {
    gregorio = nil,
    default = 0.3,
    kind = "ratio",
    description = "part compressible d'un espace de justification"
  },
  versesignretreat = {
    gregorio = nil,
    default = 0.75,
    kind = "ratio",
    description = "recul du signe de verset (℣., ℟.) sous la barre précédente, en fraction de sa largeur"
  },
  ["bar@virgula"] = {
    gregorio = "bar@virgula",
    default = tex.texLengthToStaffIntervals("0.1823cm"),
    kind = "length",
    description = "espace autour d'une virgula (`)"
  },
  ["bar@virgula@short"] = {
    gregorio = "bar@virgula@short",
    default = tex.texLengthToStaffIntervals("0.13cm"),
    kind = "length",
    description = "espace autour d'une virgula, notes graves"
  },
  ["bar@virgulaparen"] = {
    gregorio = "bar@virgulaparen",
    default = tex.texLengthToStaffIntervals("0.1823cm"),
    kind = "length",
    description = "espace autour d'une virgula entre parenthèses"
  },
  ["bar@virgulaparen@short"] = {
    gregorio = "bar@virgulaparen@short",
    default = tex.texLengthToStaffIntervals("0.13cm"),
    kind = "length",
    description = "espace autour d'une virgula parenthésée, notes graves"
  },
  ["bar@minimis"] = {
    gregorio = "bar@minimis",
    default = tex.texLengthToStaffIntervals("0.1823cm"),
    kind = "length",
    description = "espace autour d'une divisio minimis (^)"
  },
  ["bar@minimis@short"] = {
    gregorio = "bar@minimis@short",
    default = tex.texLengthToStaffIntervals("0.12cm"),
    kind = "length",
    description = "espace autour d'une divisio minimis, notes graves"
  },
  ["bar@minima"] = {
    gregorio = "bar@minima",
    default = tex.texLengthToStaffIntervals("0.1823cm"),
    kind = "length",
    description = "espace autour d'une divisio minima (,)"
  },
  ["bar@minima@short"] = {
    gregorio = "bar@minima@short",
    default = tex.texLengthToStaffIntervals("0.12cm"),
    kind = "length",
    description = "espace autour d'une divisio minima, notes graves"
  },
  ["bar@minimaparen"] = {
    gregorio = "bar@minimaparen",
    default = tex.texLengthToStaffIntervals("0.1823cm"),
    kind = "length",
    description = "espace autour d'une divisio minima entre parenthèses"
  },
  ["bar@minimaparen@short"] = {
    gregorio = "bar@minimaparen@short",
    default = tex.texLengthToStaffIntervals("0.12cm"),
    kind = "length",
    description = "espace autour d'une divisio minima parenthésée, notes graves"
  },
  ["bar@minor"] = {
    gregorio = "bar@minor",
    default = tex.texLengthToStaffIntervals("0.1823cm"),
    kind = "length",
    description = "espace autour d'une divisio minor (;)"
  },
  ["bar@dominican"] = {
    gregorio = "bar@dominican",
    default = tex.texLengthToStaffIntervals("0.1823cm"),
    kind = "length",
    description = "espace autour d'une barre dominicaine"
  },
  ["bar@maior"] = {
    gregorio = "bar@maior",
    default = tex.texLengthToStaffIntervals("0.1823cm"),
    kind = "length",
    description = "espace autour d'une divisio maior (:)"
  },
  ["bar@finalis"] = {
    gregorio = "bar@finalis",
    default = tex.texLengthToStaffIntervals("0.1823cm"),
    kind = "length",
    description = "espace autour d'une divisio finalis (::) au milieu du chant"
  },
  ["bar@finalfinalis"] = {
    gregorio = "bar@finalfinalis",
    default = tex.texLengthToStaffIntervals("0.29169cm"),
    kind = "length",
    description = "espace autour de la divisio finalis finale (::)"
  }
}
local trim
trim = function(s)
  return (s:match("^%s*(.-)%s*$")) or s
end
local is_staff_unit
is_staff_unit = function(unit)
  return unit == "" or unit == "staff" or unit == "si" or unit == "em"
end
local invalid_value
invalid_value = function(name, value)
  return error("gabc: valeur invalide « " .. tostring(value) .. " » pour la dimension " .. tostring(name), 0)
end
local unknown_unit
unknown_unit = function(name, unit)
  return error("gabc: unité inconnue « " .. tostring(unit) .. " » pour la dimension " .. tostring(name), 0)
end
local parse
parse = function(name, value, def)
  local kind = def.kind or "length"
  local _exp_0 = type(value)
  if "number" == _exp_0 then
    return value
  elseif "string" == _exp_0 then
    local s = trim(value)
    local pct = s:match("^([+-]?[%d%.%,]+)%s*%%$")
    if pct then
      local n = tonumber((pct:gsub(",", ".")))
      if not (n) then
        invalid_value(name, value)
      end
      if kind == "length" then
        return def.default * n / 100
      else
        return n / 100
      end
    end
    local num, unit = s:match("^([+-]?[%d%.%,]+)%s*([%a]*)$")
    if not (num) then
      local converted = tex.texLengthToStaffIntervals(s)
      if converted then
        return converted
      end
      invalid_value(name, value)
    end
    local n = tonumber((num:gsub(",", ".")))
    if not (n) then
      invalid_value(name, value)
    end
    unit = unit:lower()
    if is_staff_unit(unit) then
      return n
    end
    local converted = tex.texLengthToStaffIntervals(tostring(num) .. tostring(unit))
    if not (converted) then
      unknown_unit(name, unit)
    end
    return converted
  else
    return invalid_value(name, value)
  end
end
local defaults
defaults = function()
  local values = { }
  for name, def in pairs(defs) do
    values[name] = def.default
  end
  return values
end
local apply
apply = function(ctxt, overrides)
  local values = defaults()
  if ctxt.dimensions then
    for name, value in pairs(ctxt.dimensions) do
      values[name] = value
    end
  end
  if overrides ~= nil then
    if not (type(overrides) == "table") then
      error("gabc: dimensions doit être une table", 0)
    end
    for name, value in pairs(overrides) do
      local def = defs[name]
      if not (def) then
        error("gabc: dimension inconnue « " .. tostring(name) .. " » (voir docs/agents/dimensions.md)", 0)
      end
      values[name] = parse(name, value, def)
    end
  end
  ctxt.dimensions = values
  if ctxt.refreshDimensions then
    ctxt:refreshDimensions()
  end
  return values
end
return {
  defs = defs,
  defaults = defaults,
  parse = parse,
  apply = apply
}
