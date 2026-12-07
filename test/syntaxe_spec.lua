-- Syntaxes réelles du 2026-12-07 (Office cum cantu) : clé de départ sans
-- notationIndex dans une source à deux en-têtes, et hymnes de Sexte/None.
-- Analyse seule : la police factice suffit, aucun MuPDF n'est chargé.
local root = arg[0]:match("^(.*)/[^/]+$") or "."
root = root:match("^(.*)/test$") or "."

require("gabc_env").set(require "gabc_pure")
local Engine = require "gabc_engine"

local function read(name)
    local f = assert(io.open(root .. "/test/" .. name, "rb"))
    local source = f:read "*a"
    f:close()
    return source
end

local function engrave(name)
    local source = read(name)
    local svg, lines, err = Engine.render(source, 400, {})
    assert(svg and svg:match("^<svg"), "GABC non gravé (" .. name .. ") : " .. tostring(err))
    assert(#lines >= 1, "aucune ligne de chant (" .. name .. ")")
end

-- Cause 1 : l'antienne de Laudes (id 11128, Solesmes 1961) a deux séparateurs
-- %% ; la clé de départ est alors prise comme prevNeume lors de la pose d'un
-- custos en fin de ligne. Exsurge.Chant.ChantLine.ts:2020 renvoie les bornes
-- quand notations[index] n'est pas la notation (index absent) ; le port faisait
-- `index + 1` sur nil.
engrave "syntaxe-antiphona.gabc"

-- Causes 2 et 3 : les hymnes de Sexte (id 15609, Solesmes 1983) et de None
-- (id 15610, Solesmes 1983) ont la même double en-tête ; leurs fragments réels
-- `g'_`, `2.(::)` et `A(ghg)men.` sont gravés comme dans l'oracle exsurge 40a2f01.
engrave "syntaxe-sexta.gabc"
engrave "syntaxe-nona.gabc"

-- Le message d'erreur cite désormais la ligne et le fragment du GABC plutôt
-- qu'une trace Lua. La source est celle de l'antienne, dont la notation est à
-- la ligne 10.
local source = read "syntaxe-antiphona.gabc"
local err = "exsurge/chantline.lua:1515: attempt to perform arithmetic on local 'index' (a nil value)"
local message = Engine.readable_error(err, source)
assert(message:match("^GABC invalide"), "message inattendu : " .. message)
assert(message:match("ligne 10"), "ligne fautive absente : " .. message)
assert(message:find("<v>\\greheightstar</v>()", 1, true), "fragment fautif absent : " .. message)
assert(not message:match("%.lua:%d+:"), "trace interne restée : " .. message)

-- Même localisation pour l'hymne de Sexte : la clé fautive est à la ligne 21.
local hymn = read "syntaxe-sexta.gabc"
message = Engine.readable_error(err, hymn)
assert(message:match("ligne 21"), "ligne de l'hymne absente : " .. message)
assert(message:find("(c4)Re(h)ctor", 1, true), "fragment de l'hymne absent : " .. message)
