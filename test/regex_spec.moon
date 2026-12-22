-- Remplacements de chaîne : $&, $1.., $`, $' et $$ (String.prototype.replace).
R = require "exsurge.regex"

assert R.replace(R.compile("o"), "foo", "0") == "f0o"
assert R.replace(R.compile("o", "g"), "foo", "0") == "f00"
assert R.replace(R.compile("o"), "foo", "$$") == "f$o"
assert R.replace(R.compile("(o+)"), "foo", "$1$&") == "foooo"
assert R.replace(R.compile("(o)"), "foo", "$2") == "f$2o"

-- $` : texte avant le match, $' : texte après ; globale, chaque match repart
-- de la position précédente.
assert R.replace(R.compile("o", "g"), "foo", "[$`]") == "f[f][fo]"
assert R.replace(R.compile("o", "g"), "foo", "<$'>") == "f<o><>"

-- Les positions sont en unités UTF-16 : un caractère hors BMP (paire de
-- substituts) doit ressortir intact du préfixe.
music = "\240\157\132\158"
assert R.replace(R.compile("o"), music .. "o", "[$`]") == music .. "[" .. music .. "]"
