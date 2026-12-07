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
