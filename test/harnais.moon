-- Aides communes aux specs : lecture de fichiers, environnement pur, contexte
-- de gravure et disposition d'un score. Chaque spec n'y prend que ce qui
-- correspond exactement à son harnais ; le reste (options propres au spec)
-- reste chez elle.

init = require "exsurge.init"
D = require "exsurge.drawing"
Gabc = require "exsurge.gabc"
Chant = require "exsurge.chant"

-- Contenu binaire d'un fichier (GABC, SVG de référence, fixture).
read = (path) ->
  f = assert io.open path, "rb"
  data = f\read "*a"
  f\close!
  data

-- Environnement du moteur sans KOReader (gabc_env + adaptateur pur).
pure = -> require("gabc_env").set require "gabc_pure"

-- Moteur public, prêt à rendre.
engine = ->
  pure!
  require "gabc_engine"

-- Contexte de gravure avec la police factice du contrat.
context = (size = 16) ->
  ctxt = D.ChantContext.new!
  ctxt\setFont "Fake", size, {}, { Regular: init.fakeFont }
  ctxt

-- Dispose un GABC sur `ctxt` et découpe ses lignes à `width` ; renvoie le score.
layout = (ctxt, source, width, useDropCap = false) ->
  mappings = Gabc.createMappingsFromSource ctxt, source
  score = Chant.ChantScore.new ctxt, mappings, useDropCap
  score\performLayout ctxt
  score\layoutChantLines ctxt, width
  score

return { :read, :pure, :engine, :context, :layout }
