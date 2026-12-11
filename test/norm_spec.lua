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

-- Préfixes rubriciels « Ant. »/« Resp. » et « V. »/« R. »/« R.br. » : comme
-- dans la référence (normalizeDo), ils disparaissent en tête ou après un
-- espace. Casse, espaces (tabulation, retour à la ligne, insécable) et accents
-- du texte ne changent ni la forme normalisée ni la clé.
local ave = "Ave Regina caelorum, Ave Domina Angelorum"
local ave_norm = norm.normalize_text(ave)
local ave_key = norm.text_key(ave_norm)
for _, prefix in ipairs {
    "Ant. ", "ANT. ", "Ant.\t", "Ant.\n", "Ant.\194\160", " Ant. ",
    "Resp. ", "V. ", "R. ", "R.br. ",
} do
    assert(norm.normalize_text(prefix .. ave) == ave_norm,
           string.format("normalisation de %q différente de celle sans préfixe", prefix))
    assert(norm.key_for(prefix .. ave) == ave_key,
           string.format("clé de %q différente de celle sans préfixe", prefix))
end
-- Deux préfixes consécutifs doivent disparaître tous les deux.
assert(norm.normalize_text("Ant. Resp. " .. ave) == ave_norm,
       "préfixes « Ant. Resp. » non retirés ensemble")

-- Texte complet de l'antienne : c'est la clé de l'export (39cf...). La base
-- n'en garde que la clé, mais la forme normalisée complète est connue par le
-- dépôt DO ; le préfixe ne doit pas la changer.
local marian = "Ave Regina caelorum, Ave Domina Angelorum, Salve radix, salve porta, Ex qua mundo lux est orta. Gaude Virgo gloriosa, Super omnes speciosa, Vale o valde decora, Et pro nobis Christum exora."
assert(norm.key_for("Ant. " .. marian) == norm.key_for(marian),
       "clé de l'antienne complète différente avec « Ant. »")
assert(norm.key_for(marian) == "39cf56762d9b2a5d",
       "clé de l'antienne complète différente de l'export")

print(string.format("norm: %d/%d clés retrouvées", ok, total))
