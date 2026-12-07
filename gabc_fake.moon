-- Police factice du contrat exsurge (oracle) : aucun FFI, aucune police.
-- `unitsPerEm = 1000`, avance 500 par unité UTF-16, boîte fixe. C'est la
-- mesure utilisée par test/reference/*.svg ; le CLI produit donc un SVG
-- déterministe et comparable à l'oracle, sans FreeType ni MuPDF.

Exsurge = require "exsurge.init"

M = {
  load: ->
    family: "Fake"
    dictionary: {
      Regular: Exsurge.fakeFont
      Italic: Exsurge.fakeFont
      Bold: Exsurge.fakeFont
      BoldItalic: Exsurge.fakeFont
    }
}

M
