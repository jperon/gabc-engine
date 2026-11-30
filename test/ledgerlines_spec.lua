local L = require("exsurge.ledgerlines")
local mk
mk = function(p)
  return {
    staffPosition = p
  }
end
local code
code = function(n)
  local st = n.ledgerLineState
  return ((function()
    if st.above.line then
      return 1
    else
      return 0
    end
  end)()) .. st.above.specificity .. ((function()
    if st.below.line then
      return 1
    else
      return 0
    end
  end)()) .. st.below.specificity
end
local ctxt = {
  staffLineCount = 4
}
local run
run = function(ps)
  local notes = { }
  for _index_0 = 1, #ps do
    local p = ps[_index_0]
    notes[#notes + 1] = mk(p)
  end
  L.determineLedgerLines(ctxt, {
    {
      isNeume = true,
      notes = notes
    }
  })
  local out = { }
  for _index_0 = 1, #notes do
    local n = notes[_index_0]
    out[#out + 1] = code(n)
  end
  return table.concat(out, " ")
end
assert(run({
  -2,
  -1,
  0
}) == "0012 0012 0012")
assert(run({
  7,
  8,
  9,
  10,
  11
}) == "0000 0000 1200 1200 1200")
assert(run({
  9,
  10,
  9
}) == "1200 1200 1200")
assert(run({
  8,
  7,
  6
}) == "0000 0000 0000")
assert(L.drawsLedgerLine({
  line = true,
  specificity = 2
}))
assert(not L.drawsLedgerLine({
  line = true,
  specificity = 1
}))
assert(not L.drawsLedgerLine(nil))
local stems = { }
local _list_0 = {
  0,
  1,
  2,
  3,
  4,
  5,
  6
}
for _index_0 = 1, #_list_0 do
  local p = _list_0[_index_0]
  stems[#stems + 1] = L.stemQueue(mk(p))
end
assert(table.concat(stems, ",") == "0,2,1,3,1,3,1")
assert(L.stemQueue(mk(2.5)) == nil)
assert(L.stemQueue(mk(2), mk(1), 0) == 1)
return print("ledgerlines_spec: ok")
