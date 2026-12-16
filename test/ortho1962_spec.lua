package.path = "./?.lua;./?/init.lua;" .. package.path
local ortho = require("gabc_ortho")
local show
show = function(list)
  return "{ " .. table.concat(list, " | ") .. " }"
end
local eq
eq = function(got, expected, label)
  return assert(got == expected, string.format("%s : %q au lieu de %q", label, got, expected))
end
local cases = {
  {
    "ejícere",
    "eícere"
  },
  {
    "projícere",
    "proícere"
  },
  {
    "abjicere",
    "abicere"
  },
  {
    "Jesu",
    "Iesu"
  },
  {
    "Ejus",
    "Eius"
  },
  {
    "eumdem",
    "eundem"
  },
  {
    "eamdem",
    "eandem"
  },
  {
    "eorumdem",
    "eorundem"
  },
  {
    "earumdem",
    "earundem"
  },
  {
    "quemdam",
    "quendam"
  },
  {
    "quamdam",
    "quandam"
  },
  {
    "quorumdam",
    "quorundam"
  },
  {
    "quarumdam",
    "quarundam"
  },
  {
    "numquam",
    "nunquam"
  },
  {
    "tamquam",
    "tanquam"
  },
  {
    "quamquam",
    "quanquam"
  },
  {
    "umquam",
    "unquam"
  },
  {
    "inluminat",
    "illuminat"
  },
  {
    "inlustris",
    "illustris"
  },
  {
    "inmaculata",
    "immaculata"
  },
  {
    "inmortalis",
    "immortalis"
  },
  {
    "inmundus",
    "immundus"
  },
  {
    "inmutabilis",
    "immutabilis"
  },
  {
    "inpleta",
    "impleta"
  },
  {
    "inplorat",
    "implorat"
  },
  {
    "inponit",
    "imponit"
  },
  {
    "inpossibilis",
    "impossibilis"
  },
  {
    "inprobos",
    "improbos"
  },
  {
    "inridet",
    "irridet"
  },
  {
    "inrogat",
    "irrogat"
  },
  {
    "inrumpit",
    "irrumpit"
  },
  {
    "adligat",
    "alligat"
  },
  {
    "adloquitur",
    "alloquitur"
  },
  {
    "adnuntiat",
    "annuntiat"
  },
  {
    "adparuit",
    "apparuit"
  },
  {
    "adpetit",
    "appetit"
  },
  {
    "adponit",
    "apponit"
  },
  {
    "adpropinquat",
    "appropinquat"
  },
  {
    "adridet",
    "arridet"
  },
  {
    "adrogat",
    "arrogat"
  },
  {
    "adscendit",
    "ascendit"
  },
  {
    "adscribit",
    "ascribit"
  },
  {
    "adspectus",
    "aspectus"
  },
  {
    "adspicit",
    "aspicit"
  },
  {
    "adsistit",
    "assistit"
  },
  {
    "adstántes",
    "astántes"
  },
  {
    "Adstitit",
    "Astitit"
  },
  {
    "adstábat",
    "astábat"
  },
  {
    "stantes",
    "stantes"
  },
  {
    "adtendit",
    "attendit"
  },
  {
    "adtribuit",
    "attribuit"
  },
  {
    "conlaudat",
    "collaudat"
  },
  {
    "conligat",
    "colligat"
  },
  {
    "conlocat",
    "collocat"
  },
  {
    "conloquitur",
    "colloquitur"
  },
  {
    "conmendat",
    "commendat"
  },
  {
    "conmemorat",
    "commemorat"
  },
  {
    "subplicat",
    "supplicat"
  },
  {
    "subportat",
    "supportat"
  },
  {
    "obprobrium",
    "opprobrium"
  },
  {
    "adsum",
    "adsum"
  },
  {
    "adsumus",
    "adsumus"
  },
  {
    "adsumat",
    "adsumat"
  },
  {
    "adsúmpsit",
    "assúmpsit"
  },
  {
    "adsúmere",
    "assúmere"
  },
  {
    "cœlum",
    "cælum"
  },
  {
    "cœléstis",
    "cæléstis"
  },
  {
    "cœna",
    "cena"
  },
  {
    "cœnæ",
    "cenæ"
  },
  {
    "cœnam",
    "cenam"
  },
  {
    "cœnas",
    "cenas"
  },
  {
    "cœnis",
    "cenis"
  },
  {
    "cœnaculum",
    "cenaculum"
  },
  {
    "cœnum",
    "cœnum"
  },
  {
    "pœnitentia",
    "pænitentia"
  },
  {
    "mœror",
    "mæror"
  },
  {
    "intelligo",
    "intellego"
  },
  {
    "negligo",
    "neglego"
  },
  {
    "charitas",
    "caritas"
  },
  {
    "charissimus",
    "carissimus"
  },
  {
    "sepulchrum",
    "sepulcrum"
  },
  {
    "lachryma",
    "lacrima"
  },
  {
    "lacryma",
    "lacrima"
  },
  {
    "inclytus",
    "inclitus"
  },
  {
    "syderalis",
    "sideralis"
  },
  {
    "sylva",
    "silva"
  },
  {
    "hyems",
    "hiems"
  },
  {
    "quatuor",
    "quattuor"
  },
  {
    "solennis",
    "sollemnis"
  },
  {
    "redemtio",
    "redemptio"
  },
  {
    "temtat",
    "temptat"
  },
  {
    "contemtus",
    "contemptus"
  },
  {
    "assumt",
    "assumpt"
  },
  {
    "consumt",
    "consumpt"
  },
  {
    "resumt",
    "resumpt"
  },
  {
    "desumt",
    "desumpt"
  },
  {
    "autoritas",
    "auctoritas"
  },
  {
    "connubium",
    "conubium"
  },
  {
    "aer",
    "aër"
  },
  {
    "Israel",
    "Israël"
  },
  {
    "poeta",
    "poëta"
  },
  {
    "Noe",
    "Noë"
  },
  {
    "Israël",
    "Israël"
  },
  {
    "aër",
    "aër"
  },
  {
    "poéta",
    "poéta"
  },
  {
    "Michaélis",
    "Michaélis"
  },
  {
    "Raphaélem",
    "Raphaélem"
  },
  {
    "aes",
    "æs"
  },
  {
    "foedus",
    "fœdus"
  },
  {
    "aetérnae",
    "ætérnæ"
  },
  {
    "áes",
    "ǽs"
  },
  {
    "fóedus",
    "fœ́dus"
  },
  {
    "saéculum",
    "sǽculum"
  },
  {
    "saéculi",
    "sǽculi"
  },
  {
    "saéculo",
    "sǽculo"
  },
  {
    "SAÉCULI",
    "SǼCULI"
  },
  {
    "praédica",
    "prǽdica"
  },
  {
    "foédus",
    "fœ́dus"
  },
  {
    "saeculum",
    "sæculum"
  },
  {
    "caelum",
    "cælum"
  },
  {
    "coeli",
    "cæli"
  },
  {
    "cœ́li",
    "cǽli"
  },
  {
    "Aegýptus",
    "Ægýptus"
  },
  {
    "Oedipus",
    "Œdipus"
  },
  {
    "Áes",
    "Ǽs"
  },
  {
    "Óe",
    "Œ́"
  },
  {
    "eúmdem",
    "eúndem"
  },
  {
    "Ejus",
    "Eius"
  }
}
for _, case in ipairs(cases) do
  eq(ortho.convert_word(case[1]), case[2], "convert_word(" .. case[1] .. ")")
end
eq(ortho.convert_word("<i>ejus</i>"), "<i>eius</i>", "balise conservée")
eq(ortho.convert_word("e<i>j</i>us"), "e<i>i</i>us", "balise interne")
eq(ortho.convert_word("<alt>ejus</alt>Kyrie"), "<alt>ejus</alt>Kyrie", "traduction intacte")
local syllable_cases = {
  {
    {
      "e",
      "jus"
    },
    {
      "e",
      "ius"
    }
  },
  {
    {
      "qua",
      "tu",
      "or"
    },
    {
      "quat",
      "tu",
      "or"
    }
  },
  {
    {
      "e",
      "jí",
      "ce",
      "re"
    },
    {
      "e",
      "í",
      "ce",
      "re"
    }
  },
  {
    {
      "cœ",
      "lé",
      "stis"
    },
    {
      "cæ",
      "lé",
      "stis"
    }
  },
  {
    {
      "Is",
      "ra",
      "ël"
    },
    {
      "Is",
      "ra",
      "ël"
    }
  },
  {
    {
      "Is",
      "ra",
      "el"
    },
    {
      "Is",
      "ra",
      "ël"
    }
  },
  {
    {
      "ae",
      "tér",
      "nae"
    },
    {
      "æ",
      "tér",
      "næ"
    }
  },
  {
    {
      "saé",
      "cu",
      "li"
    },
    {
      "sǽ",
      "cu",
      "li"
    }
  },
  {
    {
      "a",
      "e"
    },
    {
      "a",
      "e"
    }
  },
  {
    {
      "re",
      "demp",
      "ti",
      "o"
    },
    {
      "re",
      "demp",
      "ti",
      "o"
    }
  }
}
for _, case in ipairs(syllable_cases) do
  local got = ortho.convert_syllables(case[1])
  assert(#got == #case[1], "nombre de syllabes changé pour " .. show(case[1]))
  eq(table.concat(got, "|"), table.concat(case[2], "|"), "convert_syllables(" .. show(case[1]) .. ")")
end
eq(table.concat(ortho.convert_syllables({
  "qua",
  "tu",
  "or"
}), "-"), "quat-tu-or", "insertion ancrée")
local source = "name: ejus test;\n%%\n(c4) e(f)jus(g) qua(h)tu(i)or(j) in(k)lú(l)min(m) (::)\n"
local converted = ortho.apply(source)
eq(converted, "name: ejus test;\n%%\n(c4) e(f)ius(g) quat(h)tu(i)or(j) il(k)lú(l)min(m) (::)\n", "apply")
local groups_in, groups_out = 0, 0
for _ in source:gmatch("%b()") do
  groups_in = groups_in + 1
end
for _ in converted:gmatch("%b()") do
  groups_out = groups_out + 1
end
assert(groups_in == groups_out, "un groupe de notes a changé")
eq(ortho.apply("(c4) A(g)ve(g) Ma(g)rí(g)a.(g) (::)"), "(c4) A(g)ve(g) Ma(g)rí(g)a.(g) (::)", "GABC déjà en 1962")
local exsurge = require("exsurge")
local options = dofile("test/corpus/options.lua")
local read
read = function(path)
  local f = assert(io.open(path, "rb"))
  local data = f:read("*a")
  f:close()
  return data
end
local name = "puer-natus-est-optimal"
local gabc = read("test/corpus/" .. name .. ".gabc")
local reference = read("test/reference/" .. name .. ".svg")
local opts = { }
for key, value in pairs((options[name] or { })) do
  opts[key] = value
end
opts.unisonBreakBehavior = "breakable"
opts.avoidFinalWidow = false
opts.greedyStretchLimit = false
opts.asteriskProperties = { }
if opts.lineBreaking ~= "optimal" then
  opts.unbreakableSyllableNotes = 0
  opts.unbreakableInitialNotes = 0
  opts.unbreakableFinalNotes = 0
end
local width = opts.width or 400
local oracle = assert(exsurge.render_svg(gabc, width, opts))
assert(oracle == reference, "svg_spec: le chemin oracle a changé")
local env = require("gabc_env")
env.set(require("gabc_pure"))
local engine = require("gabc_engine")
local render
render = function(orthography)
  local svg = assert(engine.render(gabc, width, {
    orthography_1962 = orthography
  }))
  return svg
end
local source_svg = render(false)
local ortho_svg = render(true)
assert(source_svg:find(">jus<", 1, true), "désactivé : « jus » attendu")
assert(source_svg:find(">cu<", 1, true), "désactivé : « cu » attendu")
assert(ortho_svg:find(">ius<", 1, true), "activé : « ius » attendu")
assert(not ortho_svg:find(">jus<", 1, true), "activé : « jus » ne doit plus apparaître")
local notes
notes = function(svg)
  local n = 0
  for _ in svg:gmatch('class=" note"') do
    n = n + 1
  end
  return n
end
assert(notes(source_svg) == notes(ortho_svg), "le nombre de notes a changé")
return print("ortho1962_spec: OK (" .. #cases .. " conversions, " .. #syllable_cases .. " redistributions)")
