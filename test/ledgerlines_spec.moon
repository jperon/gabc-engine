-- Ledger lines and stem queues, values from ledgerLines.ts under Node.
L = require "exsurge.ledgerlines"
mk = (p) -> { staffPosition: p }

code = (n) ->
  st = n.ledgerLineState
  (if st.above.line then 1 else 0) .. st.above.specificity ..
    (if st.below.line then 1 else 0) .. st.below.specificity

ctxt = { staffLineCount: 4 }
run = (ps) ->
  notes = {}
  for p in *ps
    notes[#notes + 1] = mk p
  L.determineLedgerLines ctxt, { { isNeume: true, notes: notes } }
  out = {}
  for n in *notes
    out[#out + 1] = code n
  table.concat out, " "

assert run({ -2, -1, 0 }) == "0012 0012 0012"
assert run({ 7, 8, 9, 10, 11 }) == "0000 0000 1200 1200 1200"
assert run({ 9, 10, 9 }) == "1200 1200 1200"
assert run({ 8, 7, 6 }) == "0000 0000 0000"

assert L.drawsLedgerLine { line: true, specificity: 2 }
assert not L.drawsLedgerLine { line: true, specificity: 1 }
assert not L.drawsLedgerLine nil

stems = {}
for p in *{ 0, 1, 2, 3, 4, 5, 6 }
  stems[#stems + 1] = L.stemQueue mk p
assert table.concat(stems, ",") == "0,2,1,3,1,3,1"
assert L.stemQueue(mk 2.5) == nil
assert L.stemQueue(mk(2), mk(1), 0) == 1

print "ledgerlines_spec: ok"
