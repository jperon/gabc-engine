-- Registre de dépendances injectées : aucun require KOReader ici.
--
-- Les modules du cœur (gabc_norm, gabc_lookup, gabc_api, gabc_engine)
-- demandent leurs dépendances à `env.get!` au moment de l'appel. Par défaut,
-- le registre charge l'adaptateur KOReader ; hors KOReader, l'appelant injecte
-- l'adaptateur pur avant le premier appel :
--
--   require("gabc_env").set(require "gabc_pure")
--
-- L'API publique des modules du cœur ne change pas : les plugins existants
-- (breviarium) n'ont rien à modifier.
--
-- Dépendances facultatives, utilisées seulement quand la fonctionnalité est
-- demandée :
--   load_image(source) -> { width, height, rows, href }
--     Décode une lettrine image (chemin ou données PNG, ou WebP sans perte :
--     voir gabc_webp.decode / gabc_webp.mask). rows[y][x] est le masque
--     binaire de l'encre (gabc_dropcap.mask_from_coverage pour un seuil alpha
--     ou luminance), href l'URL SVG de l'image. Un data: URI est préférable :
--     MuPDF ne résout pas les chemins relatifs, et n'affiche pas non plus
--     data:image/webp (fournir du PNG pour lui). Absent : la lettrine texte
--     est conservée.

provider = nil

M = {
  set: (deps) ->
    provider = deps
    true

  reset: ->
    provider = nil
    true

  get: ->
    unless provider
      ok, adapter = pcall require, "gabc_koreader"
      error "gabc: adaptateur KOReader indisponible (" .. tostring(adapter) ..
        ") ; injectez un adaptateur avec gabc_env.set" unless ok
      provider = adapter
    provider
}

M
