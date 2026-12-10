-- Vecteurs générés une fois depuis gregobase.sqlite (300 textes do_texts)
-- et le corpus DO brut (marqueurs {:H-, ;;, æ, œ, V.), les clés de référence
-- venant de src/lyrics.coffee. Le texte y est stocké en hex (UTF-8), un TSV
-- ne pouvant pas contenir de tabulations ni de retours à la ligne littéraux.
local norm = require "gabc_norm"
require("gabc_env").set(require "gabc_pure")

local dir = arg[0]:match("^(.*)/[^/]+$") or "."
local file = assert(io.open(dir .. "/norm_vectors.tsv", "r"))

local total, ok = 0, 0
local first_bad = nil
for line in file:lines() do
    local key, hex, mode = line:match("^(%x+)\t(%x+)\t(%w+)$")
    assert(key and hex, "vecteur illisible: " .. line)
    local text = (hex:gsub("%x%x", function(h) return string.char(tonumber(h, 16)) end))
    -- `norm` : do_texts stocke déjà la forme normalisée, la clé est son sha1.
    -- `raw` : texte DO brut, il faut d'abord le normaliser.
    local got = mode == "norm" and norm.text_key(text) or norm.key_for(text)
    total = total + 1
    if got == key then
        ok = ok + 1
    elseif not first_bad then
        first_bad = string.format("attendu %s, obtenu %s, texte %q", key, got, text)
    end
end
file:close()

assert(total == 497, "nombre de vecteurs inattendu: " .. total)
assert(ok == total, string.format("normalisation %d/%d ; %s", ok, total, first_bad or ""))

-- Préfixe rubriciel « Ant. »/« Resp. » : comme dans la référence
-- (normalizeDo), il disparaît en tête ou après un espace, comme « V. »/« R. ».
local base = norm.normalize_text("Ave Regina caelorum")
assert(norm.normalize_text("Ant. Ave Regina caelorum") == base,
       "normalisation de « Ant. » différente de celle sans préfixe")
assert(norm.key_for("Ant. Ave Regina caelorum") == norm.text_key(base),
       "clé de « Ant. » différente de celle sans préfixe")
assert(norm.normalize_text("Resp. Ave Regina caelorum") == base,
       "normalisation de « Resp. » différente de celle sans préfixe")

print(string.format("norm: %d/%d clés retrouvées", ok, total))
