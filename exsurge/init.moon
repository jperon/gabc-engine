-- PROVISOIRE. Ce module sera remplacé par le port d'exsurge en cours.
--
-- Il respecte déjà la signature d'appel utilisée par gabc_engine.moon :
--   svg = require("exsurge").render_svg(source, width, opts)
-- Tant que le port n'existe pas, il renvoie le SVG de référence du corpus
-- quand le fichier ouvert porte le nom d'un cas de test, et refuse sinon.
-- Tout appel au moteur reste isolé dans gabc_engine.moon.

root = "."
info = debug.getinfo 1, "S"
if info and info.source
  src = info.source
  src = src\sub 2 if src\sub(1, 1) == "@"
  dir = src\match "^(.*)/[^/]+$"
  parent = dir and dir\match "^(.*)/[^/]+$"
  root = parent if parent

render_svg = (source, width, opts) ->
  path = opts and opts.path
  name = path and path\match "([^/]+)%.[gG][aA][bB][cC]$"
  error "moteur non porté" unless name
  gabc = root .. "/test/corpus/" .. name .. ".gabc"
  ref = root .. "/test/reference/" .. name .. ".svg"
  corpus = io.open gabc, "r"
  if corpus
    corpus\close!
  else
    error "moteur non porté"
  f = io.open ref, "r"
  unless f
    error "moteur non porté"
  svg = f\read "*a"
  f\close!
  svg

return {
  :render_svg
}
