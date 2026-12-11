-- Fins de ligne : un même GABC en LF, CRLF ou CR isolé doit produire le même
-- SVG. L'en-tête porte une annotation et des lignes NABC : exsurge découpe
-- l'en-tête sur "\n" et perdrait ces champs si le "\r" final lui parvenait.
package.path = "./?.lua;./?/init.lua;" .. package.path

Engine = require "gabc_engine"
require("gabc_env").set require "gabc_pure"

source = table.concat {
  "name: Crlf;"
  "mode: 8;"
  "annotation: 8;"
  "nabc-lines: 1;"
  "%%"
  "(c4) Al(f)le(g|vi)lu(h)ia(i) (::)"
}, "\n"
source ..= "\n"

render = (text) ->
  svg, err = Engine.render text, 400, {}
  assert svg, "rendu impossible: #{err}"
  svg

lf = render source
assert render(source\gsub("\n", "\r\n")) == lf, "CRLF : SVG différent du LF"
assert render(source\gsub("\n", "\r")) == lf, "CR isolé : SVG différent du LF"

print "crlf_spec: ok"
