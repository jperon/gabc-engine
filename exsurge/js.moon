-- Runtime helpers for the JavaScript-to-MoonScript port.
--
-- No TypeScript counterpart: this module supplies the JavaScript semantics
-- that differ from Lua's, notably Number#toString (the SVG is compared byte
-- for byte, so every number must serialise exactly as V8 does), Number#toFixed,
-- UTF-16 string lengths/slices (JavaScript strings are sequences of UTF-16 code
-- units) and JavaScript truthiness.
--
-- Arrays are Lua tables with 1-based indices; functions here take and return
-- them. 0-based JavaScript indices are converted at the call sites.

-- ---------------------------------------------------------------- numbers --

-- JS ToString(number), i.e. the shortest decimal that rounds back to the same
-- double, laid out as ECMAScript specifies (plain decimal for 1e-6 <= |x| <
-- 1e21, exponent form otherwise).
numstr = (x) ->
  return "NaN" if x != x
  return "Infinity" if x == math.huge
  return "-Infinity" if x == -math.huge
  return "0" if x == 0
  if x < 0
    return "-" .. numstr -x

  -- shortest precision that round-trips : la propriété « p chiffres
  -- suffisent » est monotone en p, une dichotomie rend le même p.
  lo, hi = 1, 17
  while lo < hi
    mid = math.floor (lo + hi) / 2
    if tonumber(string.format("%.#{mid}g", x)) == x
      hi = mid
    else
      lo = mid + 1
  s = string.format "%.#{lo}g", x
  -- split mantissa / exponent
  mant = ""
  exp10 = 0
  epos = s\find "[eE]"
  if epos
    mant = s\sub 1, epos - 1
    exp10 = tonumber s\sub epos + 1
  else
    mant = s
    exp10 = 0

  intpart = ""
  frac = ""
  dot = mant\find ".", 1, true
  if dot
    intpart = mant\sub 1, dot - 1
    frac = mant\sub dot + 1
  else
    intpart = mant
    frac = ""

  ds = intpart .. frac
  lz = 0
  while lz < #ds and ds\sub(lz + 1, lz + 1) == "0"
    lz += 1
  ds = ds\sub lz + 1
  -- strip trailing zeros (they are not significant in the shortest form)
  while #ds > 0 and ds\sub(#ds, #ds) == "0"
    ds = ds\sub 1, #ds - 1
  return "0" if #ds == 0

  n = #intpart - lz + exp10
  k = #ds

  if k <= n and n <= 21
    return ds .. string.rep("0", n - k)
  elseif 0 < n and n <= 21
    return ds\sub(1, n) .. "." .. ds\sub(n + 1)
  elseif -6 < n and n <= 0
    return "0." .. string.rep("0", -n) .. ds
  else
    e = n - 1
    esign = e >= 0 and "+" or "-"
    mantissa = if k > 1 then ds\sub(1, 1) .. "." .. ds\sub(2) else ds
    return mantissa .. "e" .. esign .. tostring(math.abs(e))

-- Exact decimal digits of a positive finite double.
-- Returns {digits, scale} with value = digits * 10^-scale, digits without
-- leading zeros (at least "0").
-- The double is m * 2^e with m an integer below 2^53 (math.frexp gives it).
exact_decimal = (x) ->
  m, e = math.frexp x
  mant = m * 2^53
  exp = e - 53
  -- little-endian limbs, base 1e7
  limbs = { mant % 10000000 }
  carry = math.floor mant / 10000000
  while carry > 0
    limbs[#limbs + 1] = carry % 10000000
    carry = math.floor carry / 10000000
  scale = 0
  if exp >= 0
    for _ = 1, exp
      c = 0
      for i = 1, #limbs
        v = limbs[i] * 2 + c
        limbs[i] = v % 10000000
        c = math.floor v / 10000000
      limbs[#limbs + 1] = c if c > 0
  else
    for _ = 1, -exp
      c = 0
      for i = 1, #limbs
        v = limbs[i] * 5 + c
        limbs[i] = v % 10000000
        c = math.floor v / 10000000
      limbs[#limbs + 1] = c if c > 0
      scale += 1
  ds = tostring limbs[#limbs]
  for i = #limbs - 1, 1, -1
    part = tostring limbs[i]
    ds = ds .. string.rep("0", 7 - #part) .. part
  -- strip leading zeros
  lz = 0
  while lz < #ds - 1 and ds\sub(lz + 1, lz + 1) == "0"
    lz += 1
  { ds\sub(lz + 1), scale }

-- JS Number#toFixed.  Rounds the exact binary value half-up (ties away from
-- zero), which printf's round-half-even does not do.
tofixed = (x, d) ->
  return "NaN" if x != x
  return numstr x if x == math.huge or x == -math.huge
  return numstr x if math.abs(x) >= 1e21
  neg = x < 0
  x = -x if neg
  digits = nil
  out = nil
  { ds, scale } = exact_decimal x
  keep = #ds - scale + d
  if keep <= 0
    -- value < 10^-d; rounds to 0 unless -- with keep == 0 -- the first digit
    -- reaches the half of the last place
    up = false
    if keep == 0 and #ds > 0
      c = ds\sub 1, 1
      rest = ds\sub 2
      up = c >= "5"
    digits = up and "1" or "0"
  elseif keep >= #ds
    digits = ds .. string.rep("0", keep - #ds)
  else
    kept = ds\sub 1, keep
    nextc = ds\sub keep + 1, keep + 1
    rest = ds\sub keep + 2
    up = nextc > "5" or (nextc == "5") -- ties round away from zero
    if up
      -- increment the kept decimal string
      i = #kept
      carry = 1
      arr = {}
      for j = 1, #kept
        arr[j] = kept\sub j, j
      while i >= 1 and carry > 0
        v = tonumber(arr[i]) + carry
        if v == 10
          arr[i] = "0"
          carry = 1
        else
          arr[i] = tostring v
          carry = 0
        i -= 1
      kept = table.concat arr
      if carry > 0
        kept = "1" .. kept
        keep += 1
    digits = kept
  -- insert the decimal point d digits from the right
  if d == 0
    out = digits
  elseif #digits <= d
    out = "0." .. string.rep("0", d - #digits) .. digits
  else
    out = digits\sub(1, #digits - d) .. "." .. digits\sub(#digits - d + 1)
  if neg
    out = "-" .. out
  out

jsround = (x) ->
  return x if x != x or x == math.huge or x == -math.huge
  f = math.floor x
  if x - f >= 0.5 then f + 1 else f

jstrunc = (x) ->
  return x if x != x or x == math.huge or x == -math.huge
  if x < 0 then math.ceil x else math.floor x

-- JS String(value), used where an attribute value is concatenated.
jsstring = (v) ->
  return "undefined" if v == nil
  return "true" if v == true
  return "false" if v == false
  t = type v
  return numstr v if t == "number"
  return v if t == "string"
  "[object Object]"

-- JS % (truncated toward zero, unlike Lua's floored modulo)
jsmod = (a, b) -> a - jstrunc(a / b) * b

-- JS parseInt: leading integer with optional sign; NaN (nil) when there is none.
parseint = (v) ->
  if type(v) == "number"
    return jstrunc v if v == v
    return nil
  str = jsstring v
  m = str\match "^%s*([+-]?%d+)"
  return nil unless m
  tonumber m

jssign = (x) ->
  return x if x != x
  if x > 0 then 1 elseif x < 0 then -1 else x

jshypot = (a, b) -> math.sqrt(a * a + b * b)

jscbrt = (x) ->
  return x if x == 0 or x != x or x == math.huge or x == -math.huge
  s = if x < 0 then -1 else 1
  a = math.abs x
  y = a ^ (1 / 3)
  for _ = 1, 6
    y = (2 * y + a / (y * y)) / 3
  s * y

jsmin = (...) ->
  r = math.huge
  for i = 1, select "#", ...
    v = select i, ...
    return 0 / 0 if v != v
    r = v if v < r
  r

jsmax = (...) ->
  r = -math.huge
  for i = 1, select "#", ...
    v = select i, ...
    return 0 / 0 if v != v
    r = v if v > r
  r

-- ---------------------------------------------------------------- strings --

-- JavaScript truthiness.
truthy = (x) ->
  return false if x == nil or x == false
  if type(x) == "number"
    return x != 0 and x == x
  if type(x) == "string"
    return #x > 0
  true

jsor = (a, b) -> if truthy(a) then a else b

-- Decode a UTF-8 Lua string into UTF-16 code units (astral characters become
-- a surrogate pair, as in JavaScript).
to_u16 = (s) ->
  units = {}
  i = 1
  n = #s
  b = 0
  c = 0
  while i <= n
    b = s\byte i
    if b < 0x80
      c = b
      i += 1
    elseif b < 0xE0
      c = (b - 0xC0) * 0x40 + (s\byte(i + 1) - 0x80)
      i += 2
    elseif b < 0xF0
      c = (b - 0xE0) * 0x1000 + (s\byte(i + 1) - 0x80) * 0x40 + (s\byte(i + 2) - 0x80)
      i += 3
    else
      c = (b - 0xF0) * 0x40000 + (s\byte(i + 1) - 0x80) * 0x1000 + (s\byte(i + 2) - 0x80) * 0x40 + (s\byte(i + 3) - 0x80)
      i += 4
    if c > 0xFFFF
      c -= 0x10000
      units[#units + 1] = 0xD800 + math.floor c / 0x400
      units[#units + 1] = 0xDC00 + c % 0x400
    else
      units[#units + 1] = c
  units

-- Encode UTF-16 code units back to a UTF-8 Lua string.
from_u16 = (units) ->
  out = {}
  i = 1
  n = #units
  while i <= n
    c = units[i]
    if c >= 0xD800 and c <= 0xDBFF and i < n and units[i + 1] >= 0xDC00 and units[i + 1] <= 0xDFFF
      c = 0x10000 + (c - 0xD800) * 0x400 + (units[i + 1] - 0xDC00)
      i += 2
    else
      i += 1
    if c < 0x80
      out[#out + 1] = string.char c
    elseif c < 0x800
      out[#out + 1] = string.char(0xC0 + math.floor(c / 0x40), 0x80 + c % 0x40)
    elseif c < 0x10000
      out[#out + 1] = string.char(0xE0 + math.floor(c / 0x1000), 0x80 + math.floor(c / 0x40) % 0x40, 0x80 + c % 0x40)
    else
      out[#out + 1] = string.char(0xF0 + math.floor(c / 0x40000), 0x80 + math.floor(c / 0x1000) % 0x40, 0x80 + math.floor(c / 0x40) % 0x40, 0x80 + c % 0x40)
  table.concat out

-- JS string length in UTF-16 code units.
length16 = (s) ->
  n = 0
  i = 1
  b = 0
  while i <= #s
    b = s\byte i
    if b < 0x80
      n += 1
      i += 1
    elseif b < 0xE0
      n += 1
      i += 2
    elseif b < 0xF0
      n += 1
      i += 3
    else
      n += 2
      i += 4
  n

-- A JavaScript string kept as a unit array, for parsers that index by code
-- unit.  These helpers mirror String methods on such arrays.
substring16 = (s, a, b) ->
  u = to_u16 s
  n = #u
  a = 0 if a < 0
  a = n if a > n
  if b == nil
    b = n
  else
    b = 0 if b < 0
    b = n if b > n
  a, b = b, a if a > b
  out = {}
  for i = a + 1, b
    out[#out + 1] = u[i]
  from_u16 out

slice16 = (s, a, b) ->
  u = to_u16 s
  n = #u
  if a == nil
    a = 0
  elseif a < 0
    a = math.max n + a, 0
  else
    a = math.min a, n
  if b == nil
    b = n
  elseif b < 0
    b = math.max n + b, 0
  else
    b = math.min b, n
  out = {}
  for i = a + 1, b
    out[#out + 1] = u[i]
  from_u16 out

charat16 = (s, i) ->
  u = to_u16 s
  return "" if i < 0 or i >= #u
  from_u16 { u[i + 1] }

char_code_at16 = (s, i) ->
  u = to_u16 s
  return nil if i < 0 or i >= #u
  u[i + 1]

indexof16 = (s, needle, pos0) ->
  pos0 = 0 if pos0 == nil
  u = to_u16 s
  v = to_u16 needle
  n, m = #u, #v
  return -1 if m == 0 and pos0 > n
  if m == 0
    return math.min pos0, n
  start = math.max 0, pos0
  i = start + 1
  while i <= n - m + 1
    ok = true
    for j = 1, m
      if u[i + j - 1] != v[j]
        ok = false
        break
    return i - 1 if ok
    i += 1
  -1

lastindexof16 = (s, needle, pos0) ->
  u = to_u16 s
  v = to_u16 needle
  n, m = #u, #v
  start = if pos0 == nil then n else math.min(pos0, n)
  i = math.min(start, n - m) + 1
  while i >= 1
    ok = true
    for j = 1, m
      if u[i + j - 1] != v[j]
        ok = false
        break
    return i - 1 if ok
    i -= 1
  -1

-- JS \s set (used by trim and by the regex engine's \s).
is_space_cp = (c) ->
  c == 0x09 or c == 0x0A or c == 0x0B or c == 0x0C or c == 0x0D or c == 0x20 or
    c == 0xA0 or c == 0x1680 or (c >= 0x2000 and c <= 0x200A) or
    c == 0x2028 or c == 0x2029 or c == 0x202F or c == 0x205F or c == 0x3000 or c == 0xFEFF

trim16 = (s) ->
  u = to_u16 s
  a, b = 1, #u
  while a <= b and is_space_cp u[a]
    a += 1
  while b >= a and is_space_cp u[b]
    b -= 1
  out = {}
  for i = a, b
    out[#out + 1] = u[i]
  from_u16 out

trimstart16 = (s) ->
  u = to_u16 s
  a = 1
  while a <= #u and is_space_cp u[a]
    a += 1
  out = {}
  for i = a, #u
    out[#out + 1] = u[i]
  from_u16 out

trimend16 = (s) ->
  u = to_u16 s
  b = #u
  while b >= 1 and is_space_cp u[b]
    b -= 1
  out = {}
  for i = 1, b
    out[#out + 1] = u[i]
  from_u16 out

-- ASCII case conversion (the port only lower/upper-cases ASCII data).
lower = (s) -> s\gsub "[A-Z]", (c) -> c\lower!
upper = (s) -> s\gsub "[a-z]", (c) -> c\upper!

repeat16 = (s, n) -> string.rep s, n

padstart16 = (s, target, pad) ->
  pad = " " if pad == nil
  l = length16 s
  return s if l >= target
  p = if #pad > 0 then pad else " "
  out = ""
  while length16(out) < target - l
    out = out .. p
  out = slice16 out, 0, target - l
  out .. s

-- Literal (non-regex) helpers, with JavaScript index semantics on UTF-16.
includes16 = (s, needle, pos0) -> indexof16(s, needle, pos0) >= 0
startswith16 = (s, prefix, pos) ->
  pos = 0 if pos == nil
  u = to_u16 s
  v = to_u16 prefix
  return false if pos < 0 or pos + #v > #u
  for j = 1, #v
    return false if u[pos + j] != v[j]
  true
endswith16 = (s, suffix, endpos) ->
  u = to_u16 s
  v = to_u16 suffix
  e = if endpos == nil then #u else math.min(endpos, #u)
  return false if e - #v < 0
  for j = 1, #v
    return false if u[e - #v + j] != v[j]
  true

-- Array.from(string): the code points of a UTF-8 string, as strings.
chars = (s) ->
  out = {}
  i = 1
  while i <= #s
    b = s\byte i
    len = if b < 0x80 then 1 elseif b < 0xE0 then 2 elseif b < 0xF0 then 3 else 4
    out[#out + 1] = s\sub i, i + len - 1
    i += len
  out

arr_includes = (arr, v) ->
  for x in *arr
    return true if x == v
  false

arr_indexof = (arr, v) ->
  for i = 1, #arr
    return i - 1 if arr[i] == v
  -1

-- JS String#split with a literal separator.
split16 = (s, sep) ->
  return {} if s == ""
  if sep == nil or sep == ""
    u = to_u16 s
    out = {}
    for i = 1, #u
      out[i] = from_u16 { u[i] }
    return out
  out = {}
  pos = 0
  while true
    i = indexof16 s, sep, pos
    if i < 0
      out[#out + 1] = substring16 s, pos
      break
    out[#out + 1] = substring16 s, pos, i
    pos = i + length16 sep
  out

replace_literal = (s, oldstr, newstr, all) ->
  all = false if all == nil
  return s if oldstr == ""
  if not all
    i = indexof16 s, oldstr
    return s if i < 0
    return substring16(s, 0, i) .. newstr .. substring16(s, i + length16(oldstr))
  out = {}
  pos = 0
  while true
    i = indexof16 s, oldstr, pos
    if i < 0
      out[#out + 1] = substring16 s, pos
      break
    out[#out + 1] = substring16 s, pos, i
    out[#out + 1] = newstr
    pos = i + length16 oldstr
  table.concat out

-- JS parseFloat: the leading number, or NaN (nil).
parsefloat = (v) ->
  return v if type(v) == "number"
  str = jsstring v
  m = str\match "^%s*([+-]?%d*%.?%d*[eE]?[+-]?%d*)"
  return nil unless m and m != "" and m != "+" and m != "-" and m != "."
  tonumber m

-- ---------------------------------------------------------------- objects --

-- whether a value can be called (a function, or a table with __call)
is_callable = (x) ->
  return true if type(x) == "function"
  type(x) == "table" and getmetatable(x) != nil and getmetatable(x).__call != nil

-- Instance-of across the table-based class model (see exsurge/oop.moon).
isa = (obj, cls) ->
  return false if type(obj) != "table"
  mt = getmetatable obj
  while mt
    return true if mt == cls
    meta = getmetatable mt
    mt = meta and meta.__index
  false

-- Shallow copy of an array or object.
copy = (t) ->
  out = {}
  for k, v in pairs t
    out[k] = v
  out

return {
  :numstr, :exact_decimal, :tofixed, :jsmod, :jsround, :jstrunc, :parseint, :parsefloat, :jssign, :jshypot, :jscbrt
  :jsmin, :jsmax, :truthy, :jsor
  :to_u16, :from_u16, :length16, :substring16, :slice16, :charat16, :char_code_at16
  :indexof16, :lastindexof16, :is_space_cp, :trim16, :trimstart16, :trimend16
  :lower, :upper, :repeat16, :padstart16, :includes16, :startswith16, :endswith16
  :split16, :replace_literal, :isa, :copy, :jsstring, :is_callable, :chars, :arr_includes, :arr_indexof
}
