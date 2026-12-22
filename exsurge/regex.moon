-- A small ECMAScript regular-expression engine, sufficient for the patterns
-- used by exsurge (alternation, classes, groups, backreferences, lookahead,
-- lazy quantifiers, g and i flags).  Strings are matched as UTF-16 code units,
-- like JavaScript, so indices are directly comparable with the TS source.
--
-- No TypeScript counterpart: it stands in for RegExp.  The API returns match
-- tables with the full match in m.text and at m[0], captures at m[1]..m[n]
-- (nil when the group did not participate), and the 0-based unit index in
-- m.index.

js = require "exsurge.js"

R = {}

-- ------------------------------------------------------------- case folding --

latin_fold = {
  0xC0, 0xE0, 0xC1, 0xE1, 0xC2, 0xE2, 0xC3, 0xE3, 0xC4, 0xE4, 0xC5, 0xE5
  0xC6, 0xE6, 0xC7, 0xE7, 0xC8, 0xE8, 0xC9, 0xE9, 0xCA, 0xEA, 0xCB, 0xEB
  0xCC, 0xEC, 0xCD, 0xED, 0xCE, 0xEE, 0xCF, 0xEF, 0xD0, 0xF0, 0xD1, 0xF1
  0xD2, 0xF2, 0xD3, 0xF3, 0xD4, 0xF4, 0xD5, 0xF5, 0xD6, 0xF6, 0xD8, 0xF8
  0xD9, 0xF9, 0xDA, 0xFA, 0xDB, 0xFB, 0xDC, 0xFC, 0xDD, 0xFD, 0xDE, 0xFE
  0x178, 0xFF, 0x152, 0x153, 0x160, 0x161, 0x17D, 0x17E, 0x130, 0x131
  0x14A, 0x14B, 0x1E80, 0x1E81, 0x1E82, 0x1E83, 0x1EA0, 0x1EA1
}
latin_lower_map = {}
latin_upper_map = {}
i = 1
while i <= #latin_fold
  a = latin_fold[i]
  b = latin_fold[i + 1]
  latin_lower_map[a] = b
  latin_upper_map[b] = a
  i += 2

lower_char = (c) ->
  if c >= 0x41 and c <= 0x5A
    return c + 32
  latin_lower_map[c] or c

upper_char = (c) ->
  if c >= 0x61 and c <= 0x7A
    return c - 32
  latin_upper_map[c] or c

same_char = (a, b, icase) ->
  return true if a == b
  return false unless icase
  lower_char(a) == lower_char(b)

-- --------------------------------------------------------------- char sets --

hexval = (c) ->
  if c >= 0x30 and c <= 0x39 then c - 0x30
  elseif c >= 0x41 and c <= 0x46 then c - 0x41 + 10
  elseif c >= 0x61 and c <= 0x66 then c - 0x61 + 10
  else nil

is_word_cp = (c) ->
  (c >= 0x30 and c <= 0x39) or (c >= 0x41 and c <= 0x5A) or
    (c >= 0x61 and c <= 0x7A) or c == 0x5F

is_digit_cp = (c) -> c >= 0x30 and c <= 0x39

-- \s ranges as a list of {lo, hi}
space_ranges = {
  { 0x09, 0x0D }, { 0x20, 0x20 }, { 0xA0, 0xA0 }, { 0x1680, 0x1680 }
  { 0x2000, 0x200A }, { 0x2028, 0x2029 }, { 0x202F, 0x202F }
  { 0x205F, 0x205F }, { 0x3000, 0x3000 }, { 0xFEFF, 0xFEFF }
}

in_ranges = (ranges, c) ->
  for r in *ranges
    return true if c >= r[1] and c <= r[2]
  false

shorthand_match = (sh, c) ->
  name = sh.name
  inv = sh.inv
  ok = false
  if name == "d"
    ok = is_digit_cp c
  elseif name == "w"
    ok = is_word_cp c
  elseif name == "s"
    ok = in_ranges space_ranges, c
  if inv then not ok else ok

class_match = (nd, c, icase) ->
  test = (x) ->
    return true if in_ranges nd.ranges, x
    for sh in *nd.shorthands
      return true if shorthand_match sh, x
    false
  ok = test c
  if not ok and icase
    ok = test(lower_char(c)) or test(upper_char(c))
  if nd.neg then not ok else ok

-- ------------------------------------------------------------------ parser --

P = {}

P.peek = (ps) -> ps.u[ps.i]

P.peek_at = (ps, k) -> ps.u[ps.i + k]

P.parse = (source, flags) ->
  u = js.to_u16 source
  ngroups = P.count_groups u
  ps = { u: u, i: 1, n: #u, ngroups: ngroups, capindex: 0 }
  ast = P.parse_alt ps
  { ast: ast, ngroups: ngroups, ignorecase: flags and flags\find("i", 1, true) != nil }

P.count_groups = (u) ->
  n = 0
  i = 1
  inclass = false
  while i <= #u
    c = u[i]
    if c == 0x5C -- backslash
      i += 2
      continue
    if inclass
      if c == 0x5D
        inclass = false
      i += 1
      continue
    if c == 0x5B
      inclass = true
    elseif c == 0x28
      nxt = u[i + 1]
      captured = not (nxt == 0x3F and (u[i + 2] == 0x3A or u[i + 2] == 0x3D or u[i + 2] == 0x21))
      n += 1 if captured
    i += 1
  n

P.parse_alt = (ps) ->
  items = { P.parse_seq ps }
  while P.peek(ps) == 0x7C -- |
    ps.i += 1
    items[#items + 1] = P.parse_seq ps
  if #items == 1 then items[1] else { t: "alt", items: items }

P.parse_seq = (ps) ->
  items = {}
  while ps.i <= ps.n
    c = P.peek ps
    break if c == 0x7C or c == 0x29 -- | )
    items[#items + 1] = P.parse_quant ps, P.parse_atom ps
  { t: "seq", items: items }

P.parse_atom = (ps) ->
  c = P.peek ps
  if c == 0x28 -- (
    nxt = P.peek_at ps, 1
    if nxt == 0x3F
      nxt2 = P.peek_at ps, 2
      if nxt2 == 0x3A -- (?: non-capturing
        ps.i += 3
        node = P.parse_alt ps
        ps.i += 1 if P.peek(ps) == 0x29
        return { t: "group", n: 0, node: node }
      if nxt2 == 0x3D or nxt2 == 0x21 -- (?= (?!
        ps.i += 3
        node = P.parse_alt ps
        ps.i += 1 if P.peek(ps) == 0x29
        return { t: "look", neg: nxt2 == 0x21, node: node }
      error "unsupported group syntax"
    ps.capindex += 1
    idx = ps.capindex
    ps.i += 1
    node = P.parse_alt ps
    ps.i += 1 if P.peek(ps) == 0x29
    return { t: "group", n: idx, node: node }
  if c == 0x5B -- [
    return P.parse_class ps
  if c == 0x2E -- .
    ps.i += 1
    return { t: "any" }
  if c == 0x5E -- ^
    ps.i += 1
    return { t: "bol" }
  if c == 0x24 -- $
    ps.i += 1
    return { t: "eol" }
  if c == 0x5C -- backslash
    return P.parse_escape ps, false
  ps.i += 1
  { t: "lit", c: c }

P.collect_groups = (node) ->
  out = {}
  if node.t == "group" and node.n > 0
    out[#out + 1] = node.n
  if node.items
    for item in *node.items
      for g in *P.collect_groups item
        out[#out + 1] = g
  if node.node
    for g in *P.collect_groups node.node
      out[#out + 1] = g
  out

P.parse_quant = (ps, node) ->
  c = P.peek ps
  min, max = nil, nil
  if c == 0x2A -- *
    min, max = 0, math.huge
    ps.i += 1
  elseif c == 0x2B -- +
    min, max = 1, math.huge
    ps.i += 1
  elseif c == 0x3F -- ?
    min, max = 0, 1
    ps.i += 1
  elseif c == 0x7B -- {
    save = ps.i
    j = ps.i + 1
    lo = ""
    while j <= ps.n and ps.u[j] >= 0x30 and ps.u[j] <= 0x39
      lo = lo .. string.char ps.u[j]
      j += 1
    if #lo > 0
      if ps.u[j] == 0x7D -- }
        min = tonumber lo
        max = min
        ps.i = j + 1
      elseif ps.u[j] == 0x2C -- ,
        j += 1
        hi = ""
        while j <= ps.n and ps.u[j] >= 0x30 and ps.u[j] <= 0x39
          hi = hi .. string.char ps.u[j]
          j += 1
        if ps.u[j] == 0x7D
          min = tonumber lo
          max = if #hi > 0 then tonumber(hi) else math.huge
          ps.i = j + 1
    unless min
      ps.i = save
      return node
  unless min
    return node
  greedy = true
  if P.peek(ps) == 0x3F
    greedy = false
    ps.i += 1
  { t: "rep", node: node, min: min, max: max, greedy: greedy, groups: P.collect_groups(node) }

P.parse_escape = (ps, inclass) ->
  c = P.peek_at ps, 1
  if c == nil
    ps.i += 1
    return { t: "lit", c: 0x5C }
  if c == 0x64 or c == 0x44 or c == 0x77 or c == 0x57 or c == 0x73 or c == 0x53
    ps.i += 2
    name = string.char(c)\lower!
    inv = c >= 0x41 and c <= 0x5A
    if inclass
      return { kind: "short", name: name, inv: inv }
    return { t: "class", ranges: {}, shorthands: { { name: name, inv: inv } }, neg: false }
  if c >= 0x31 and c <= 0x39 -- backreference (outside a class)
    j = ps.i + 1
    digits = ""
    while j <= ps.n and ps.u[j] >= 0x30 and ps.u[j] <= 0x39
      digits = digits .. string.char ps.u[j]
      j += 1
    num = tonumber digits
    if not inclass and num <= ps.ngroups
      ps.i = j
      return { t: "backref", n: num }
    -- otherwise fall through: treat as the literal digit (Annex B octal is
    -- not needed by exsurge's patterns)
  if c == 0x78 -- \xHH
    h1 = hexval P.peek_at(ps, 2)
    h2 = hexval P.peek_at(ps, 3)
    if h1 and h2
      ps.i += 4
      return { t: "lit", c: h1 * 16 + h2 }
  if c == 0x75 -- \uHHHH
    v = 0
    ok = true
    for k = 2, 5
      h = hexval P.peek_at(ps, k)
      if not h
        ok = false
        break
      v = v * 16 + h
    if ok
      ps.i += 6
      return { t: "lit", c: v }
  if c == 0x63 -- \cX
    x = P.peek_at ps, 2
    if x
      ps.i += 3
      return { t: "lit", c: x % 32 }
  if c == 0x62 and not inclass -- \b word boundary
    ps.i += 2
    return { t: "wordb", neg: false }
  if c == 0x42 and not inclass
    ps.i += 2
    return { t: "wordb", neg: true }
  ch = string.char c
  ps.i += 2
  cp = c
  if ch == "n" then cp = 10
  elseif ch == "r" then cp = 13
  elseif ch == "t" then cp = 9
  elseif ch == "f" then cp = 12
  elseif ch == "v" then cp = 11
  elseif ch == "0" then cp = 0
  elseif ch == "b" then cp = 8
  { t: "lit", c: cp }

P.parse_class = (ps) ->
  ps.i += 1 -- [
  neg = false
  if P.peek(ps) == 0x5E
    neg = true
    ps.i += 1
  ranges = {}
  shorthands = {}
  first = true
  while ps.i <= ps.n
    c = P.peek ps
    if c == 0x5D and not first
      ps.i += 1
      break
    first = false
    lo = nil
    if c == 0x5C
      atom = P.parse_escape ps, true
      if atom.kind == "short"
        shorthands[#shorthands + 1] = { name: atom.name, inv: atom.inv }
        continue
      lo = atom.c
    else
      ps.i += 1
      lo = c
    -- a range a-z, but a trailing "-" is a literal
    if P.peek(ps) == 0x2D and P.peek_at(ps, 1) != 0x5D and P.peek_at(ps, 1) != nil
      ps.i += 1
      hi = P.peek ps
      if hi == 0x5C
        atom2 = P.parse_escape ps, true
        hi = atom2.c or hi
      else
        ps.i += 1
      ranges[#ranges + 1] = { lo, hi }
    else
      ranges[#ranges + 1] = { lo, lo }
  { t: "class", ranges: ranges, shorthands: shorthands, neg: neg }

-- ---------------------------------------------------------------- matching --

M = {}

M.new = (re, units) ->
  { re: re, u: units, n: #units }

-- Table vide partagée, rendue par copy_caps quand rien n'est capturé. Elle
-- n'est jamais modifiée : seul `group` écrit une capture, via set_cap.
EMPTY_CAPS = {}

M.copy_caps = (caps) ->
  return EMPTY_CAPS if next(caps) == nil
  out = {}
  for k, v in pairs caps
    out[k] = v
  out

-- Copie en écriture d'une capture : une table vide (la partagée ou non) est
-- remplacée par une table neuve, jamais modifiée.
M.set_cap = (caps, n, v) ->
  out = if next(caps) == nil then {} else M.copy_caps caps
  out[n] = v
  out

-- JS clears the captures of the groups inside a repetition at each iteration.
M.clear_groups = (caps, groups) ->
  out = caps
  for g in *groups
    unless out[g] == nil
      out = M.copy_caps out if out == caps
      out[g] = nil
  out

M.match_node = (m, nd, pos, caps, k) ->
  t = nd.t
  if t == "lit"
    if pos < m.n and same_char(m.u[pos + 1], nd.c, m.re.ignorecase)
      return k pos + 1, caps
    return false
  if t == "any"
    if pos < m.n
      c = m.u[pos + 1]
      return false if c == 10 or c == 13 or c == 0x2028 or c == 0x2029
      return k pos + 1, caps
    return false
  if t == "class"
    if pos < m.n and class_match(nd, m.u[pos + 1], m.re.ignorecase)
      return k pos + 1, caps
    return false
  if t == "seq"
    return M.match_seq m, nd.items, 1, pos, caps, k
  if t == "alt"
    for item in *nd.items
      return true if M.match_node(m, item, pos, M.copy_caps(caps), k)
    return false
  if t == "group"
    if nd.n == 0
      return M.match_node m, nd.node, pos, caps, k
    return M.match_node m, nd.node, pos, caps, (p2, c2) ->
      k p2, M.set_cap c2, nd.n, { pos, p2 }
  if t == "look"
    saved = nil
    ok = M.match_node m, nd.node, pos, M.copy_caps(caps), (p2, c2) ->
      saved = c2
      true
    if nd.neg
      return (not ok) and k(pos, caps) or false
    return ok and k(pos, saved) or false
  if t == "backref"
    cap = caps[nd.n]
    if not cap
      return k pos, caps
    len = cap[2] - cap[1]
    if pos + len > m.n
      return false
    for j = 0, len - 1
      return false unless same_char(m.u[pos + 1 + j], m.u[cap[1] + 1 + j], m.re.ignorecase)
    return k pos + len, caps
  if t == "bol"
    return pos == 0 and k(pos, caps) or false
  if t == "eol"
    return pos == m.n and k(pos, caps) or false
  if t == "wordb"
    before = pos > 0 and is_word_cp(m.u[pos]) or false
    after = pos < m.n and is_word_cp(m.u[pos + 1]) or false
    b = before != after
    b = not b if nd.neg
    return b and k(pos, caps) or false
  if t == "rep"
    return M.match_rep m, nd, pos, caps, k
  error "bad node #{t}"

M.match_seq = (m, items, idx, pos, caps, k) ->
  return k(pos, caps) if idx > #items
  M.match_node m, items[idx], pos, caps, (p2, c2) ->
    M.match_seq m, items, idx + 1, p2, c2, k

M.match_rep = (m, nd, pos, caps, k) ->
  min, max = nd.min, nd.max
  rec = nil
  rec = (p, count, cps) ->
    bodyCaps = M.clear_groups cps, nd.groups
    if nd.greedy
      if count < max
        if M.match_node m, nd.node, p, bodyCaps, (p2, c2) ->
            -- V8 rejects an optional iteration that consumed nothing, leaving
            -- its captures undefined (RepeatMatcher's empty-check).
            return false if p2 == p and count >= min
            rec p2, count + 1, c2
          return true
      if count >= min
        return k p, cps
      return false
    else
      if count >= min
        return k p, cps if k p, cps
      if count < max
        return M.match_node m, nd.node, p, bodyCaps, (p2, c2) ->
          return false if p2 == p and count >= min
          rec p2, count + 1, c2
      return false
  rec pos, 0, caps

-- ------------------------------------------------------------------- API --

R.compile = (source, flags) ->
  out = P.parse source, flags
  out.source = source
  out.flags = flags or ""
  out.global = flags != nil and flags\find("g", 1, true) != nil
  out

-- Build a match table from the end position and captures.
R.build = (re, units, startpos, endpos, caps) ->
  m = { index: startpos, input: units, endpos: endpos, ngroups: re.ngroups }
  full = {}
  for i = startpos + 1, endpos
    full[#full + 1] = units[i]
  m.text = js.from_u16 full
  m[0] = m.text
  for gi = 1, re.ngroups
    cap = caps[gi]
    if cap
      part = {}
      for i = cap[1] + 1, cap[2]
        part[#part + 1] = units[i]
      m[gi] = js.from_u16 part
      m["start" .. gi] = cap[1]
      m["end" .. gi] = cap[2]
    else
      m[gi] = nil
  m

R.exec_at = (re, s, start) ->
  units = js.to_u16 s
  R.exec_units re, units, start

R.exec_units = (re, units, start) ->
  m = M.new re, units
  start = 0 if start == nil or start < 0
  for p = start, m.n
    endpos, caps = nil, nil
    ok = M.match_node m, re.ast, p, {}, (e, c) ->
      endpos, caps = e, c
      true
    if ok
      return R.build re, units, p, endpos, caps
  nil

-- String.prototype.match: global regexes return the full text of every match,
-- otherwise the first match table (or nil).
R.match = (re, s) ->
  if re.global
    out = {}
    last = 0
    while true
      m = R.exec_at re, s, last
      break unless m
      out[#out + 1] = m.text
      if m.endpos == m.index
        last = m.index + 1
        break if last > #js.to_u16(s)
      else
        last = m.endpos
    return out
  R.exec_at re, s, 0

R.test = (re, s) -> R.exec_at(re, s, 0) != nil

-- String.prototype.matchAll / exec loop.
R.exec_all = (re, s) ->
  out = {}
  last = 0
  units = js.to_u16 s
  while true
    m = R.exec_units re, units, last
    break unless m
    out[#out + 1] = m
    if m.endpos == m.index
      last = m.index + 1
      break if last > #units
    else
      last = m.endpos
  out

-- Replacement expansion for a string replacement ($&, $1.., $`, $').
R.expand_replacement = (m, repl) ->
  out = {}
  i = 1
  n = #repl
  while i <= n
    c = repl\sub i, i
    if c == "$" and i < n
      d = repl\sub i + 1, i + 1
      if d == "$"
        out[#out + 1] = "$"
        i += 2
        continue
      if d == "&"
        out[#out + 1] = m.text
        i += 2
        continue
      if d == "`"
        u = m.input
        part = {}
        for k = 1, m.index
          part[#part + 1] = u[k]
        out[#out + 1] = js.from_u16 part
        i += 2
        continue
      if d == "'"
        u = m.input
        part = {}
        for k = m.endpos + 1, #u
          part[#part + 1] = u[k]
        out[#out + 1] = js.from_u16 part
        i += 2
        continue
      if d >= "1" and d <= "9"
        j = i + 1
        num = ""
        while j <= n and repl\sub(j, j) >= "0" and repl\sub(j, j) <= "9" and #num < 2
          num = num .. repl\sub j, j
          j += 1
        gi = tonumber num
        if m[gi] != nil
          out[#out + 1] = m[gi]
        elseif gi <= m.ngroups
          out[#out + 1] = ""
        else
          out[#out + 1] = "$" .. num
        i = j
        continue
    out[#out + 1] = c
    i += 1
  table.concat out

-- String.prototype.replace. repl is either a string or a function taking the
-- match table.
R.replace = (re, s, repl) ->
  units = js.to_u16 s
  parts = {}
  last = 0
  while true
    m = R.exec_units re, units, last
    break unless m
    pre = {}
    for k = last + 1, m.index
      pre[#pre + 1] = units[k]
    parts[#parts + 1] = js.from_u16 pre
    val = if type(repl) == "function" then repl(m) else R.expand_replacement(m, repl)
    parts[#parts + 1] = val
    last = m.endpos
    unless re.global
      break
    if m.endpos == m.index
      -- empty match: copy one unit and advance, as String#replace does
      if last < #units
        parts[#parts + 1] = js.from_u16 { units[last + 1] }
        last += 1
      else
        break
  tail = {}
  for k = last + 1, #units
    tail[#tail + 1] = units[k]
  parts[#parts + 1] = js.from_u16 tail
  table.concat parts

-- String.prototype.split with a regexp separator. Captures are inserted in the
-- result, as JavaScript does.
R.split = (re, s, limit) ->
  out = {}
  units = js.to_u16 s
  last = 0
  pos = 0
  while pos <= #units
    m = R.exec_units re, units, pos
    break unless m
    break if limit and #out >= limit
    piece = {}
    for k = last + 1, m.index
      piece[#piece + 1] = units[k]
    out[#out + 1] = js.from_u16 piece
    for gi = 1, re.ngroups
      out[#out + 1] = m[gi]
    last = m.endpos
    if m.endpos == m.index
      pos = m.index + 1
    else
      pos = m.endpos
  if not limit or #out < limit
    piece = {}
    for k = last + 1, #units
      piece[#piece + 1] = units[k]
    out[#out + 1] = js.from_u16 piece
  out

return R
