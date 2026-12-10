-- Différences d'antiennes : mesure versionnée de l'en-tête GABC `annotation:`
-- (dev-tools/differences.lua, base lue en ro). La fixture distingue les 25
-- différences déjà couvertes des 3 absentes, qui restent sans formule tant
-- qu'aucune source imprimée ne la publie.
package.path = "./?.lua;" .. package.path

local tones = require "gabc_tones"
local engine = require "gabc_engine"
require("gabc_env").set(require "gabc_pure")

local rows = {}
local total = 0
for line in io.lines("test/fixtures/differences.tsv") do
    local mode, diff, count, example, annotation, present =
        line:match("^(%d)\t([a-z0-9]+)\t(%d+)\t(%d+)\t([^\t]+)\t([on])$")
    assert(mode, "ligne de fixture invalide : " .. line)
    rows[#rows + 1] = {
        mode = mode, diff = diff, count = tonumber(count),
        example = example, annotation = annotation, present = present
    }
    total = total + tonumber(count)
end
assert(#rows == 28, #rows .. " différences au lieu de 28")
assert(total == 481, total .. " antiennes annotées au lieu de 481")
print(string.format("différences: %d chants annotés, %d valeurs, mesure dans test/fixtures/differences.tsv",
    total, #rows))

local function termination(mode, diff)
    local tone = assert(tones.resolve(mode), "ton inconnu " .. mode)
    -- Une terminaison peut vivre dans l'autre position du ton (2a -> 2*).
    local function find(t)
        for key, entry in pairs(t.terminations) do
            if not key:match("^%-%-") and key:lower() == diff:lower() then
                return entry
            end
        end
    end
    return find(tone) or (tone.alt and find(tones.TONES[tone.alt]))
end

-- Toute différence mesurée comme présente doit exister dans la table, avec
-- une source citée ( LU / GregoBase / jgabc / Antiphonale ).
local covered = 0
for _, row in ipairs(rows) do
    local key = row.mode .. ":" .. row.diff
    local entry = termination(row.mode, row.diff)
    if row.present == "o" then
        assert(entry, "différence " .. key .. " absente de gabc_tones (" .. row.annotation .. ")")
        assert(type(entry.notes) == "string" and #entry.notes > 0, "formule vide pour " .. key)
        assert(type(entry.source) == "string" and
            (entry.source:find("LU p%.") or entry.source:find("GregoBase") or
             entry.source:find("jgabc") or entry.source:find("Antiphonale")),
            "source imprimée absente pour " .. key)
        covered = covered + 1
    else
        assert(not entry, "différence " .. key .. " ne devrait pas être ajoutée sans source imprimée")
    end
end
assert(covered == 25, covered .. " différences couvertes au lieu de 25")

-- Les trois ajouts de ce jalon sont ceux dont la formule est imprimée :
-- GregoBase 18354/18355 (Tonus II*, AR II p. 739) et 18362 (Tonus VIII,
-- alt g2), tous trois vérifiés dans jgabc / LU.
local added = {
    ["2:a"] = "18355", ["2:c"] = "18354", ["8:g2"] = "18362"
}
local verse = "Gloria patri et filio et spiritui sancto, * sicut erat in principio."
for key, id in pairs(added) do
    local mode, diff = key:match("^(%d):(.+)$")
    local entry = assert(termination(mode, diff), key .. " absent")
    assert(entry.source:find(id, 1, true), key .. " : id " .. id .. " non cité")
    local gabc, err = tones.psalm_verse(verse, mode .. diff)
    assert(gabc and not err, key .. " : " .. tostring(err))
    local svg, _, render_err = engine.render(gabc, 400, {})
    assert(svg and not render_err, key .. " SVG : " .. tostring(render_err))
    assert(not svg:find(">ERR<", 1, true), key .. " : neumes non dessinés")
end
print("différences: 25 couvertes, 3 ajoutées avec source imprimée, 3 en repli (1g4, 6c, 7at)")
