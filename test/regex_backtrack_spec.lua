local R = require("exsurge.regex")
local cases = {
  {
    "(a+)(a)",
    "aaa",
    "aaa",
    {
      "aa",
      "a"
    }
  },
  {
    "(a+?)(a)",
    "aaa",
    "aa",
    {
      "a",
      "a"
    }
  },
  {
    "(a)|(b)",
    "b",
    "b",
    {
      false,
      "b"
    }
  },
  {
    "((a)|(b))+",
    "ab",
    "ab",
    {
      "b",
      false,
      "b"
    }
  },
  {
    "(a?)*",
    "aa",
    "aa",
    {
      "a"
    }
  },
  {
    "(a*)*",
    "aa",
    "aa",
    {
      "aa"
    }
  },
  {
    "(a|)*",
    "aa",
    "aa",
    {
      "a"
    }
  },
  {
    "((a)?b)*",
    "ab",
    "ab",
    {
      "ab",
      "a"
    }
  },
  {
    "(a+?)+b",
    "aaab",
    "aaab",
    {
      "a"
    }
  },
  {
    "(?=(a+))a",
    "aaa",
    "a",
    {
      "aaa"
    }
  }
}
for _index_0 = 1, #cases do
  local case = cases[_index_0]
  local m = R.exec_at(R.compile(case[1]), case[2], 0)
  assert(m, "pas de match pour " .. tostring(case[1]))
  assert(m.text == case[3], tostring(case[1]) .. " : plein match " .. tostring(m.text))
  for i = 1, #case[4] do
    local want = case[4][i]
    if want == false then
      want = nil
    end
    assert(m[i] == want, tostring(case[1]) .. " : capture " .. tostring(i) .. " = " .. tostring(m[i]))
  end
end
return print("regex_backtrack_spec: ok")
