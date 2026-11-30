-- The oracle: every corpus GABC rendered with its options (test/corpus/options.lua,
-- written by tools/ref/extract-corpus.mjs) at its width, compared byte for byte
-- with the SVG that exsurge makes under Node (test/reference).

gabc = require "exsurge"

read = (path) ->
  f = io.open path, "rb"
  data = f\read "*a"
  f\close!
  data

options = dofile "test/corpus/options.lua"

names = {}
p = io.popen "ls -1 test/corpus/*.gabc"
for line in p\lines!
  name = line\match "test/corpus/(.*)%.gabc$"
  names[#names + 1] = name if name
p\close!

identical = 0
for name in *names
  source = read "test/corpus/#{name}.gabc"
  expected = read "test/reference/#{name}.svg"
  opts = options[name] or {}
  width = opts.width or 400
  ok, actual = pcall gabc.render_svg, source, width, opts
  unless ok
    io.write "ERROR #{name}: #{actual}\n"
    continue
  if actual == expected
    identical += 1
  else
    n = math.min #actual, #expected
    i = 1
    while i <= n and actual\byte(i) == expected\byte(i)
      i += 1
    io.write "DIFF #{name} at byte #{i}:\n"
    io.write "  ours: #{string.format "%q", actual\sub(math.max(1, i - 80), i + 120)}\n"
    io.write "  ref : #{string.format "%q", expected\sub(math.max(1, i - 80), i + 120)}\n"

print "svg_spec: #{identical}/#{#names} identical"
assert identical == #names, "#{#names - identical} corpus cases differ"
