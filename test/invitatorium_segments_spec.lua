-- Segments réels du ton d'invitatoire 14096 « Tonus 4g festivus » (Sandhofe,
-- Nocturnale Romanum, 2002), tels que le lecteur les grave : sans lettrine et
-- capitales de lettrine normalisées au texte DO (breviarium, withoutInitial).
-- Les six segments portent `(ffefo@gv)` : exsurge y pose un trailingSpace qui
-- est une simple fonction Lua, et le port lisait `trailingSpace.isDefault`
-- sans garde -- en JavaScript la lecture d'un champ d'une fonction vaut
-- undefined, en Lua elle lève « attempt to index ... (a function value) ».
-- Analyse et gravure avec la police factice : aucun MuPDF n'est chargé.
local root = arg[0]:match("^(.*)/[^/]+$") or "."
root = root:match("^(.*)/test$") or "."

require("gabc_env").set(require "gabc_pure")
local Engine = require "gabc_engine"

local dir = root .. "/test/fixtures/invitatorium-14096/"
local names = {
    "00-venite.gabc",
    "01-quoniam-deus.gabc",
    "02-quoniam-ipsius.gabc",
    "03-hodie.gabc",
    "04-quadraginta.gabc",
    "05-gloria.gabc",
}

local function read(name)
    local f = assert(io.open(dir .. name, "rb"))
    local source = f:read "*a"
    f:close()
    return source
end

for _, name in ipairs(names) do
    local source = read(name)
    assert(source:match("%%\n%(%a%d%)"), name .. " : en-tête GABC absente")
    local svg, lines, err = Engine.render(source, 400, {})
    assert(svg and svg:match("^<svg"), name .. " : GABC non gravé : " .. tostring(err))
    assert(#lines >= 1, name .. " : aucune ligne de chant")
    assert(svg:match("ChantLine") or svg:match("chantLine"), name .. " : aucune portée")
end

-- Le déclencheur tient en un groupe de notes : un oriscus `o` suivi de `@`
-- fait poser TrailingSpaceMultiple (fonction simple) sur le neume.
local minimal = "(c4)A(ffefo@gv)B(f) (::)"
local svg, lines, err = Engine.render(minimal, 400, {})
assert(svg and #lines >= 1, "déclencheur minimal non gravé : " .. tostring(err))

print("invitatorium: 6 segments réels de 14096 + déclencheur minimal gravés")
