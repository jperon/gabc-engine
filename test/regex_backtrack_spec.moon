-- Retour arrière du moteur de motifs : gourmand et paresseux, captures dans
-- les alternatives et répétitions vides, comparé à RegExp (Node 24).
R = require "exsurge.regex"

-- { motif, texte, plein match, captures attendues (false = non participante) }
cases = {
  { "(a+)(a)", "aaa", "aaa", { "aa", "a" } }
  { "(a+?)(a)", "aaa", "aa", { "a", "a" } }
  { "(a)|(b)", "b", "b", { false, "b" } }
  { "((a)|(b))+", "ab", "ab", { "b", false, "b" } }
  { "(a?)*", "aa", "aa", { "a" } }
  { "(a*)*", "aa", "aa", { "aa" } }
  { "(a|)*", "aa", "aa", { "a" } }
  { "((a)?b)*", "ab", "ab", { "ab", "a" } }
  { "(a+?)+b", "aaab", "aaab", { "a" } }
  { "(?=(a+))a", "aaa", "a", { "aaa" } }
}

for case in *cases
  m = R.exec_at R.compile(case[1]), case[2], 0
  assert m, "pas de match pour #{case[1]}"
  assert m.text == case[3], "#{case[1]} : plein match #{m.text}"
  for i = 1, #case[4]
    want = case[4][i]
    want = nil if want == false
    assert m[i] == want, "#{case[1]} : capture #{i} = #{m[i]}"

print "regex_backtrack_spec: ok"
