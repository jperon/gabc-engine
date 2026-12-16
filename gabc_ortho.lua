local AE, OE, DIA, OPAQUE, BASE, add_bases, ACUTE_FORMS, ACUTE_IN, ACUTE_OUT, ACUTE_UP, UPPER_FORMS, ACUTE_MARK, COMPOSE, CANON_UPPER, display_char, is_upper, is_letter, canon_char, shape, insert_raw, lcs_align, plain_of, span_of, all_upper, align_replace, replace_span, first_letter, last_letter, replace_any, replace_start, replace_whole, replace_cond, trema_target, replace_trema, replace_start_trema, is_hiatus, ligature_rule, COMPOUND_PREFIXES, replace_compound, expand, START_RULES, ANY_RULES, TREMA_RULES, START_TREMA_RULES, start_rule, start_trema_rule, trema_rule, any_rule, RULES, char_length, parse_units, convert_units, convert_word, convert_parts, split_verses, convert_syllables, split_body, close_group, convert_body, apply, M
AE = "\1"
OE = "\2"
DIA = "\3"
OPAQUE = "\4"
BASE = { }
add_bases = function(base, chars)
  for _index_0 = 1, #chars do
    local c = chars[_index_0]
    BASE[c] = base
  end
end
add_bases("a", {
  "à",
  "á",
  "â",
  "ã",
  "ä",
  "å",
  "ā",
  "ă"
})
add_bases("e", {
  "è",
  "é",
  "ê",
  "ē",
  "ĕ"
})
add_bases("i", {
  "ì",
  "í",
  "î",
  "ï",
  "ī",
  "ĭ"
})
add_bases("o", {
  "ò",
  "ó",
  "ô",
  "õ",
  "ö",
  "ō",
  "ŏ"
})
add_bases("u", {
  "ù",
  "ú",
  "û",
  "ü",
  "ū",
  "ŭ",
  "ů"
})
add_bases("y", {
  "ý",
  "ÿ"
})
add_bases("c", {
  "ç"
})
add_bases("n", {
  "ñ"
})
ACUTE_FORMS = {
  {
    "á",
    "Á",
    "a"
  },
  {
    "é",
    "É",
    "e"
  },
  {
    "í",
    "Í",
    "i"
  },
  {
    "ó",
    "Ó",
    "o"
  },
  {
    "ú",
    "Ú",
    "u"
  },
  {
    "ý",
    "Ý",
    "y"
  },
  {
    "ǽ",
    "Ǽ",
    AE
  },
  {
    "œ́",
    "Œ́",
    OE
  }
}
ACUTE_IN = { }
ACUTE_OUT = { }
ACUTE_UP = { }
UPPER_FORMS = { }
local _list_0 = ACUTE_FORMS
for _index_0 = 1, #_list_0 do
  local form = _list_0[_index_0]
  local lower, upper, replacement = form[1], form[2], form[3]
  ACUTE_IN[lower] = replacement
  ACUTE_IN[upper] = replacement
  ACUTE_OUT[replacement] = lower
  ACUTE_UP[lower] = upper
  UPPER_FORMS[upper] = true
end
local _list_1 = {
  "Æ",
  "Œ",
  "Ë"
}
for _index_0 = 1, #_list_1 do
  local c = _list_1[_index_0]
  UPPER_FORMS[c] = true
end
ACUTE_MARK = "\204\129"
COMPOSE = {
  a = "á",
  A = "Á",
  e = "é",
  E = "É",
  i = "í",
  I = "Í",
  o = "ó",
  O = "Ó",
  u = "ú",
  U = "Ú",
  y = "ý",
  Y = "Ý",
  ["æ"] = "ǽ",
  ["Æ"] = "Ǽ",
  ["œ"] = "œ́",
  ["Œ"] = "Œ́"
}
CANON_UPPER = {
  ["Æ"] = AE,
  ["Œ"] = OE,
  ["Ë"] = DIA,
  ["Ǽ"] = AE,
  ["Œ́"] = OE,
  ["Á"] = "a",
  ["É"] = "e",
  ["Í"] = "i",
  ["Ó"] = "o",
  ["Ú"] = "u",
  ["Ý"] = "y"
}
display_char = function(canon, upper)
  if canon == AE then
    return upper and "Æ" or "æ"
  elseif canon == OE then
    return upper and "Œ" or "œ"
  elseif canon == DIA then
    return upper and "Ë" or "ë"
  elseif upper then
    return canon:upper()
  else
    return canon
  end
end
is_upper = function(raw)
  return UPPER_FORMS[raw] or (raw:lower()) ~= raw
end
is_letter = function(canon)
  return (canon:match("^[a-z]$")) ~= nil or canon == AE or canon == OE or canon == DIA
end
canon_char = function(c)
  local upper = CANON_UPPER[c]
  if upper then
    return upper
  end
  local lower = c:lower()
  if lower == "æ" or lower == "ǽ" then
    return AE
  end
  if lower == "œ" or lower == "œ́" then
    return OE
  end
  if lower == "ë" then
    return DIA
  end
  local base = BASE[lower]
  if base then
    return base
  end
  if #lower == 1 then
    return lower
  end
  return OPAQUE
end
shape = function(replacement, template)
  local upper = is_upper(template)
  local out = display_char(replacement, upper)
  local acute = ACUTE_IN[template]
  if acute and ACUTE_OUT[replacement] then
    out = ACUTE_OUT[replacement]
    if upper then
      out = ACUTE_UP[out] or out
    end
  end
  return out
end
insert_raw = function(replacement, upper)
  return display_char(replacement, upper)
end
lcs_align = function(old, new)
  local n, m = #old, #new
  local dp = { }
  for i = 0, n do
    dp[i] = { }
    for j = 0, m do
      if i == 0 or j == 0 then
        dp[i][j] = 0
      elseif old[i] == new[j] then
        dp[i][j] = dp[i - 1][j - 1] + 1
      else
        dp[i][j] = math.max(dp[i - 1][j], dp[i][j - 1])
      end
    end
  end
  local anchors = { }
  local i, j = n, m
  while i > 0 and j > 0 do
    if old[i] == new[j] and dp[i][j] == dp[i - 1][j - 1] + 1 then
      anchors[#anchors + 1] = {
        i,
        j
      }
      i = i - 1
      j = j - 1
    elseif dp[i - 1][j] >= dp[i][j - 1] then
      i = i - 1
    else
      j = j - 1
    end
  end
  local reversed = { }
  for k = #anchors, 1, -1 do
    reversed[#reversed + 1] = anchors[k]
  end
  reversed[#reversed + 1] = {
    n + 1,
    m + 1
  }
  local map = { }
  local previous_old, previous_new = 0, 0
  for _index_0 = 1, #reversed do
    local anchor = reversed[_index_0]
    local o, nn = anchor[1], anchor[2]
    local gap_old = o - 1 - previous_old
    local gap_new = nn - 1 - previous_new
    local paired = math.min(gap_old, gap_new)
    for k = 0, paired - 1 do
      map[previous_new + 1 + k] = previous_old + 1 + k
    end
    for k = paired, gap_new - 1 do
      map[previous_new + 1 + k] = false
    end
    if nn <= m then
      map[nn] = o
    end
    previous_old, previous_new = o, nn
  end
  return map
end
plain_of = function(tokens)
  return table.concat((function()
    local _accum_0 = { }
    local _len_0 = 1
    for _index_0 = 1, #tokens do
      local t = tokens[_index_0]
      _accum_0[_len_0] = t.canon
      _len_0 = _len_0 + 1
    end
    return _accum_0
  end)())
end
span_of = function(tokens, first, last)
  local _accum_0 = { }
  local _len_0 = 1
  for k = first, last do
    _accum_0[_len_0] = tokens[k]
    _len_0 = _len_0 + 1
  end
  return _accum_0
end
all_upper = function(span)
  local seen = false
  for _index_0 = 1, #span do
    local _continue_0 = false
    repeat
      local token = span[_index_0]
      if not (is_letter(token.canon)) then
        _continue_0 = true
        break
      end
      seen = true
      if not (is_upper(token.raw)) then
        return false
      end
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
  return seen
end
align_replace = function(span, replacement)
  local old
  do
    local _accum_0 = { }
    local _len_0 = 1
    for _index_0 = 1, #span do
      local t = span[_index_0]
      _accum_0[_len_0] = t.canon
      _len_0 = _len_0 + 1
    end
    old = _accum_0
  end
  local new
  do
    local _accum_0 = { }
    local _len_0 = 1
    for k = 1, #replacement do
      _accum_0[_len_0] = replacement:sub(k, k)
      _len_0 = _len_0 + 1
    end
    new = _accum_0
  end
  local map = lcs_align(old, new)
  local upper = all_upper(span)
  local out = { }
  local last_unit = nil
  for k = 1, #new do
    local rc = new[k]
    local origin = map[k]
    if origin then
      local template = span[origin].raw
      local unit = span[origin].unit
      local raw
      if old[origin] == rc then
        raw = template
      else
        raw = shape(rc, template)
      end
      if unit then
        out[#out + 1] = {
          unit = unit,
          raw = raw,
          canon = rc
        }
        last_unit = unit
      else
        local anchor = span[origin].anchor
        out[#out + 1] = {
          anchor = anchor,
          raw = raw,
          canon = rc
        }
        if anchor then
          last_unit = anchor
        end
      end
    else
      local anchor = last_unit
      if not (anchor) then
        for kk = k + 1, #new do
          if map[kk] then
            anchor = span[map[kk]].unit
            break
          end
        end
      end
      out[#out + 1] = {
        anchor = anchor,
        raw = insert_raw(rc, upper),
        canon = rc
      }
    end
  end
  return out
end
replace_span = function(tokens, first, last, replacement)
  local out = { }
  for k = 1, first - 1 do
    out[#out + 1] = tokens[k]
  end
  local _list_2 = align_replace(span_of(tokens, first, last), replacement)
  for _index_0 = 1, #_list_2 do
    local token = _list_2[_index_0]
    out[#out + 1] = token
  end
  for k = last + 1, #tokens do
    out[#out + 1] = tokens[k]
  end
  return out
end
first_letter = function(tokens)
  for i, token in ipairs(tokens) do
    if is_letter(token.canon) then
      return i
    end
  end
end
last_letter = function(tokens)
  local found = nil
  for i, token in ipairs(tokens) do
    if is_letter(token.canon) then
      found = i
    end
  end
  return found
end
replace_any = function(tokens, pattern, replacement)
  local plain = plain_of(tokens)
  local ranges = { }
  local pos = 1
  while true do
    local first, last = plain:find(pattern, pos, true)
    if not (first) then
      break
    end
    ranges[#ranges + 1] = {
      first,
      last
    }
    pos = last + 1
  end
  if #ranges == 0 then
    return tokens
  end
  local out = { }
  local cursor = 1
  for _index_0 = 1, #ranges do
    local range = ranges[_index_0]
    local first, last = range[1], range[2]
    for k = cursor, first - 1 do
      out[#out + 1] = tokens[k]
    end
    local _list_2 = align_replace(span_of(tokens, first, last), replacement)
    for _index_1 = 1, #_list_2 do
      local token = _list_2[_index_1]
      out[#out + 1] = token
    end
    cursor = last + 1
  end
  for k = cursor, #tokens do
    out[#out + 1] = tokens[k]
  end
  return out
end
replace_start = function(tokens, pattern, replacement)
  local first = first_letter(tokens)
  if not (first) then
    return tokens
  end
  for k = 0, #pattern - 1 do
    local token = tokens[first + k]
    if not (token and token.canon == pattern:sub(k + 1, k + 1)) then
      return tokens
    end
  end
  return replace_span(tokens, first, first + #pattern - 1, replacement)
end
replace_whole = function(tokens, pattern, replacement)
  local first = first_letter(tokens)
  local last = last_letter(tokens)
  if not (first and last) then
    return tokens
  end
  if not (plain_of(tokens):sub(first, last) == pattern) then
    return tokens
  end
  return replace_span(tokens, first, last, replacement)
end
replace_cond = function(tokens, pattern, allowed, replacement)
  local plain = plain_of(tokens)
  local pos = 1
  while true do
    local first = plain:find(pattern, pos, true)
    if not (first) then
      break
    end
    local last = first + #pattern - 1
    local following = tokens[last + 1]
    if following and allowed[following.canon] then
      return replace_span(tokens, first, last, replacement)
    end
    pos = first + 1
  end
  return tokens
end
trema_target = function(token)
  return token and (token.raw:lower() == "e" or token.canon == DIA)
end
replace_trema = function(tokens, pattern, replacement)
  local epos = pattern:find("e", 1, true)
  if not (epos) then
    return tokens
  end
  local plain = plain_of(tokens)
  local pos = 1
  while true do
    local first = plain:find(pattern, pos, true)
    if not (first) then
      break
    end
    if trema_target(tokens[first + epos - 1]) then
      return replace_span(tokens, first, first + #pattern - 1, replacement)
    end
    pos = first + 1
  end
  return tokens
end
replace_start_trema = function(tokens, pattern, replacement)
  local first = first_letter(tokens)
  if not (first) then
    return tokens
  end
  for k = 0, #pattern - 1 do
    local token = tokens[first + k]
    if not (token and token.canon == pattern:sub(k + 1, k + 1)) then
      return tokens
    end
  end
  local epos = pattern:find("e", 1, true)
  if not (epos and trema_target(tokens[first + epos - 1])) then
    return tokens
  end
  return replace_span(tokens, first, first + #pattern - 1, replacement)
end
is_hiatus = function(plain)
  local _list_2 = {
    TREMA_RULES,
    START_TREMA_RULES
  }
  for _index_0 = 1, #_list_2 do
    local list = _list_2[_index_0]
    for _index_1 = 1, #list do
      local pair = list[_index_1]
      if plain:sub(1, #pair[1]) == pair[1] then
        return true
      end
    end
  end
  return false
end
ligature_rule = function(tokens)
  local plain = plain_of(tokens)
  local i = 1
  while i < #tokens do
    local first, second = tokens[i], tokens[i + 1]
    local accented_e = second.raw == "é" or second.raw == "É"
    if (first.canon == "a" or first.canon == "o") and second.canon == "e" and (second.raw:lower() == "e" or (accented_e and not is_hiatus(plain))) and (not first.syllable or not second.syllable or first.syllable == second.syllable) then
      local replacement
      if first.canon == "a" then
        replacement = AE
      else
        replacement = OE
      end
      tokens = replace_span(tokens, i, i + 1, replacement)
      if accented_e then
        local ligature = tokens[i]
        tokens[i] = {
          unit = ligature.unit,
          anchor = ligature.anchor,
          raw = shape(replacement, second.raw),
          canon = replacement
        }
      end
    end
    i = i + 1
  end
  return tokens
end
COMPOUND_PREFIXES = {
  "ab",
  "ad",
  "con",
  "de",
  "e",
  "in",
  "ob",
  "pro",
  "re",
  "sub",
  "tra"
}
replace_compound = function(tokens)
  local first = first_letter(tokens)
  if not (first) then
    return tokens
  end
  local plain = plain_of(tokens)
  local best = nil
  for _index_0 = 1, #COMPOUND_PREFIXES do
    local prefix = COMPOUND_PREFIXES[_index_0]
    if plain:sub(first, first + #prefix - 1) == prefix and plain:sub(first + #prefix, first + #prefix + 2) == "jic" then
      if not best or #prefix > #best then
        best = prefix
      end
    end
  end
  if not (best) then
    return tokens
  end
  return replace_span(tokens, first, first + #best + 2, best .. "ic")
end
expand = function(pattern)
  return ((pattern:gsub("~", OE)):gsub("%^", AE)):gsub("!", DIA)
end
START_RULES = {
  {
    "inpossib",
    "impossib"
  },
  {
    "inprob",
    "improb"
  },
  {
    "inmacul",
    "immacul"
  },
  {
    "inmortal",
    "immortal"
  },
  {
    "inmund",
    "immund"
  },
  {
    "inmutab",
    "immutab"
  },
  {
    "inplor",
    "implor"
  },
  {
    "inple",
    "imple"
  },
  {
    "inpon",
    "impon"
  },
  {
    "inlumin",
    "illumin"
  },
  {
    "inlust",
    "illust"
  },
  {
    "inrid",
    "irrid"
  },
  {
    "inrog",
    "irrog"
  },
  {
    "inrump",
    "irrump"
  },
  {
    "adpropinqu",
    "appropinqu"
  },
  {
    "adnunti",
    "annunti"
  },
  {
    "adpar",
    "appar"
  },
  {
    "adpet",
    "appet"
  },
  {
    "adpon",
    "appon"
  },
  {
    "adlig",
    "allig"
  },
  {
    "adloqu",
    "alloqu"
  },
  {
    "adrid",
    "arrid"
  },
  {
    "adrog",
    "arrog"
  },
  {
    "adscend",
    "ascend"
  },
  {
    "adscrib",
    "ascrib"
  },
  {
    "adspect",
    "aspect"
  },
  {
    "adspic",
    "aspic"
  },
  {
    "adsist",
    "assist"
  },
  {
    "adst",
    "ast"
  },
  {
    "adtend",
    "attend"
  },
  {
    "adtribu",
    "attribu"
  },
  {
    "conlaud",
    "collaud"
  },
  {
    "conlig",
    "collig"
  },
  {
    "conloc",
    "colloc"
  },
  {
    "conloqu",
    "colloqu"
  },
  {
    "conmend",
    "commend"
  },
  {
    "conmemor",
    "commemor"
  },
  {
    "subplic",
    "supplic"
  },
  {
    "subport",
    "support"
  },
  {
    "obprobri",
    "opprobri"
  }
}
ANY_RULES = {
  {
    "eumdem",
    "eundem"
  },
  {
    "eamdem",
    "eandem"
  },
  {
    "eorumdem",
    "eorundem"
  },
  {
    "earumdem",
    "earundem"
  },
  {
    "quemdam",
    "quendam"
  },
  {
    "quamdam",
    "quandam"
  },
  {
    "quorumdam",
    "quorundam"
  },
  {
    "quarumdam",
    "quarundam"
  },
  {
    "numquam",
    "nunquam"
  },
  {
    "tamquam",
    "tanquam"
  },
  {
    "quamquam",
    "quanquam"
  },
  {
    "umquam",
    "unquam"
  },
  {
    "charissim",
    "carissim"
  },
  {
    "charit",
    "carit"
  },
  {
    "intellig",
    "intelleg"
  },
  {
    "neglig",
    "negleg"
  },
  {
    "c~l",
    "c^l"
  },
  {
    "p~nit",
    "p^nit"
  },
  {
    "m~r",
    "m^r"
  },
  {
    "sepulchr",
    "sepulcr"
  },
  {
    "lachrym",
    "lacrim"
  },
  {
    "lacrym",
    "lacrim"
  },
  {
    "inclyt",
    "inclit"
  },
  {
    "syder",
    "sider"
  },
  {
    "sylv",
    "silv"
  },
  {
    "hyem",
    "hiem"
  },
  {
    "solenn",
    "sollemn"
  },
  {
    "redemt",
    "redempt"
  },
  {
    "temtat",
    "temptat"
  },
  {
    "contemt",
    "contempt"
  },
  {
    "sumt",
    "sumpt"
  },
  {
    "autorit",
    "auctorit"
  },
  {
    "connubi",
    "conubi"
  }
}
TREMA_RULES = {
  {
    "israel",
    "isra!l"
  },
  {
    "michael",
    "micha!l"
  },
  {
    "raphael",
    "rapha!l"
  },
  {
    "gabriel",
    "gabri!l"
  },
  {
    "ioel",
    "io!l"
  },
  {
    "ismael",
    "isma!l"
  },
  {
    "misael",
    "misa!l"
  },
  {
    "noe",
    "no!"
  },
  {
    "poeta",
    "po!ta"
  },
  {
    "poema",
    "po!ma"
  }
}
START_TREMA_RULES = {
  {
    "aer",
    "a!r"
  }
}
start_rule = function(pattern, replacement)
  return function(tokens)
    return replace_start(tokens, pattern, replacement)
  end
end
start_trema_rule = function(pattern, replacement)
  local expanded_pattern, expanded_replacement = expand(pattern), expand(replacement)
  return function(tokens)
    return replace_start_trema(tokens, expanded_pattern, expanded_replacement)
  end
end
trema_rule = function(pattern, replacement)
  local expanded_pattern, expanded_replacement = expand(pattern), expand(replacement)
  return function(tokens)
    return replace_trema(tokens, expanded_pattern, expanded_replacement)
  end
end
any_rule = function(pattern, replacement)
  return function(tokens)
    return replace_any(tokens, expand(pattern), expand(replacement))
  end
end
RULES = {
  replace_compound,
  function(tokens)
    return replace_any(tokens, "j", "i")
  end
}
local _list_2 = TREMA_RULES
for _index_0 = 1, #_list_2 do
  local pair = _list_2[_index_0]
  RULES[#RULES + 1] = trema_rule(pair[1], pair[2])
end
local _list_3 = START_TREMA_RULES
for _index_0 = 1, #_list_3 do
  local pair = _list_3[_index_0]
  RULES[#RULES + 1] = start_trema_rule(pair[1], pair[2])
end
RULES[#RULES + 1] = ligature_rule
local _list_4 = START_RULES
for _index_0 = 1, #_list_4 do
  local pair = _list_4[_index_0]
  RULES[#RULES + 1] = start_rule(pair[1], pair[2])
end
local _list_5 = ANY_RULES
for _index_0 = 1, #_list_5 do
  local pair = _list_5[_index_0]
  RULES[#RULES + 1] = any_rule(pair[1], pair[2])
end
RULES[#RULES + 1] = function(tokens)
  return replace_cond(tokens, "c" .. OE .. "n", {
    a = true,
    i = true,
    [AE] = true
  }, "cen")
end
RULES[#RULES + 1] = function(tokens)
  return replace_cond(tokens, "adsum", {
    p = true,
    e = true
  }, "assum")
end
RULES[#RULES + 1] = function(tokens)
  return replace_whole(tokens, "quatuor", "quattuor")
end
char_length = function(byte)
  if byte < 0x80 then
    return 1
  elseif byte < 0xE0 then
    return 2
  elseif byte < 0xF0 then
    return 3
  else
    return 4
  end
end
parse_units = function(text, syllable)
  local units = { }
  local i = 1
  local n = #text
  while i <= n do
    local c = text:sub(i, i)
    if c == "$" then
      units[#units + 1] = {
        kind = "tag",
        raw = text:sub(i, math.min(i + 1, n)),
        syllable = syllable
      }
      i = i + 2
    elseif c == "<" then
      local close = text:find(">", i, true)
      if close then
        local tag = text:sub(i, close)
        local name = tag:match("^<([%w]+)")
        if name and (not tag:match("^</")) and (name == "alt" or name == "sp" or name == "v") then
          local ending = text:find("</" .. name .. ">", close + 1, true)
          if ending then
            tag = text:sub(i, ending + #name + 2)
            close = ending + #name + 2
          end
        end
        units[#units + 1] = {
          kind = "tag",
          raw = tag,
          syllable = syllable
        }
        i = close + 1
      else
        units[#units + 1] = {
          kind = "char",
          raw = c,
          syllable = syllable
        }
        i = i + 1
      end
    elseif c == "[" then
      local close = text:find("]", i + 1, true)
      if not (close) then
        close = n
      end
      units[#units + 1] = {
        kind = "tag",
        raw = text:sub(i, close),
        syllable = syllable
      }
      i = close + 1
    elseif c == "%" then
      local close = text:find("\n", i, true)
      close = (close or (n + 1)) - 1
      units[#units + 1] = {
        kind = "tag",
        raw = text:sub(i, close),
        syllable = syllable
      }
      i = close + 1
    else
      local length = char_length(text:byte(i))
      local chunk = text:sub(i, math.min(i + length - 1, n))
      if text:sub(i + length, i + length + 1) == ACUTE_MARK and COMPOSE[chunk] then
        chunk = COMPOSE[chunk]
        length = length + 2
      end
      units[#units + 1] = {
        kind = "char",
        raw = chunk,
        syllable = syllable
      }
      i = i + length
    end
  end
  return units
end
convert_units = function(units)
  local sequence = { }
  for index, unit in ipairs(units) do
    if unit.kind == "char" then
      sequence[#sequence + 1] = {
        unit = index,
        raw = unit.raw,
        canon = canon_char(unit.raw),
        syllable = unit.syllable
      }
    end
  end
  if #sequence == 0 then
    return units
  end
  for _index_0 = 1, #RULES do
    local rule = RULES[_index_0]
    sequence = rule(sequence)
  end
  local assigned = { }
  local inserted = { }
  for _index_0 = 1, #sequence do
    local token = sequence[_index_0]
    if token.unit then
      assigned[token.unit] = token.raw
    else
      local anchor = token.anchor or 0
      inserted[anchor] = inserted[anchor] or { }
      table.insert(inserted[anchor], token.raw)
    end
  end
  local out = { }
  local first_syllable
  if #units > 0 then
    first_syllable = units[1].syllable
  else
    first_syllable = 1
  end
  local _list_6 = inserted[0] or { }
  for _index_0 = 1, #_list_6 do
    local raw = _list_6[_index_0]
    out[#out + 1] = {
      kind = "char",
      raw = raw,
      syllable = first_syllable
    }
  end
  for index, unit in ipairs(units) do
    if unit.kind == "tag" then
      out[#out + 1] = unit
    else
      local raw = assigned[index]
      if raw and raw ~= "" then
        out[#out + 1] = {
          kind = "char",
          raw = raw,
          syllable = unit.syllable
        }
      end
      local _list_7 = inserted[index] or { }
      for _index_0 = 1, #_list_7 do
        local extra = _list_7[_index_0]
        out[#out + 1] = {
          kind = "char",
          raw = extra,
          syllable = unit.syllable
        }
      end
    end
  end
  return out
end
convert_word = function(word)
  local units = convert_units(parse_units((tostring(word)), 1))
  return table.concat((function()
    local _accum_0 = { }
    local _len_0 = 1
    for _index_0 = 1, #units do
      local u = units[_index_0]
      _accum_0[_len_0] = u.raw
      _len_0 = _len_0 + 1
    end
    return _accum_0
  end)())
end
convert_parts = function(texts)
  local units = { }
  for syllable, text in ipairs(texts) do
    local _list_6 = parse_units(text, syllable)
    for _index_0 = 1, #_list_6 do
      local unit = _list_6[_index_0]
      units[#units + 1] = unit
    end
  end
  units = convert_units(units)
  local by_syllable = { }
  for _index_0 = 1, #units do
    local unit = units[_index_0]
    by_syllable[unit.syllable] = (by_syllable[unit.syllable] or "") .. unit.raw
  end
  local result = { }
  for k = 1, #texts do
    result[#result + 1] = by_syllable[k] or ""
  end
  return result
end
split_verses = function(text)
  local parts = { }
  local current = { }
  local i = 1
  local n = #text
  while i <= n do
    local c = text:sub(i, i)
    if c == "$" then
      current[#current + 1] = text:sub(i, math.min(i + 1, n))
      i = i + 2
    elseif c == "<" or c == "[" then
      local closing
      if c == "<" then
        closing = ">"
      else
        closing = "]"
      end
      local close = text:find(closing, i + 1, true)
      if not (close) then
        close = n
      end
      current[#current + 1] = text:sub(i, close)
      i = close + 1
    elseif c == "|" then
      parts[#parts + 1] = table.concat(current)
      current = { }
      i = i + 1
    else
      current[#current + 1] = c
      i = i + 1
    end
  end
  parts[#parts + 1] = table.concat(current)
  return parts
end
convert_syllables = function(texts)
  if #texts == 0 then
    return texts
  end
  local parts
  do
    local _accum_0 = { }
    local _len_0 = 1
    for _index_0 = 1, #texts do
      local text = texts[_index_0]
      _accum_0[_len_0] = split_verses(text)
      _len_0 = _len_0 + 1
    end
    parts = _accum_0
  end
  local max_verse = 1
  for _index_0 = 1, #parts do
    local verse = parts[_index_0]
    max_verse = math.max(max_verse, #verse)
  end
  for verse = 1, max_verse do
    local _continue_0 = false
    repeat
      local indexes = { }
      for k = 1, #texts do
        if parts[k][verse] ~= nil then
          indexes[#indexes + 1] = k
        end
      end
      if #indexes == 0 then
        _continue_0 = true
        break
      end
      local raw
      do
        local _accum_0 = { }
        local _len_0 = 1
        for _index_0 = 1, #indexes do
          local k = indexes[_index_0]
          _accum_0[_len_0] = parts[k][verse]
          _len_0 = _len_0 + 1
        end
        raw = _accum_0
      end
      local converted = convert_parts(raw)
      for j, k in ipairs(indexes) do
        parts[k][verse] = converted[j]
      end
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
  local _accum_0 = { }
  local _len_0 = 1
  for _index_0 = 1, #parts do
    local p = parts[_index_0]
    _accum_0[_len_0] = table.concat(p, "|")
    _len_0 = _len_0 + 1
  end
  return _accum_0
end
split_body = function(source)
  local pos = 1
  while pos <= #source do
    local newline = source:find("\n", pos, true)
    local stop = newline or (#source + 1)
    local line = source:sub(pos, stop - 1)
    if line:match("^[ \t]*%%+[ \t\r]*$") then
      return source:sub(1, stop), source:sub(stop + 1)
    end
    if not (newline) then
      break
    end
    pos = newline + 1
  end
  return nil, source
end
close_group = function(body, i)
  local n = #body
  local k = i + 1
  while k <= n do
    local _continue_0 = false
    repeat
      local c = body:sub(k, k)
      if c == "$" then
        k = k + 2
        _continue_0 = true
        break
      end
      if c == ")" then
        return k
      end
      k = k + 1
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
  return n
end
convert_body = function(body)
  local out = { }
  local word = { }
  local pending = { }
  local i = 1
  local n = #body
  local flush
  flush = function()
    if #word == 0 then
      return 
    end
    local texts
    do
      local _accum_0 = { }
      local _len_0 = 1
      for _index_0 = 1, #word do
        local syllable = word[_index_0]
        _accum_0[_len_0] = syllable.text
        _len_0 = _len_0 + 1
      end
      texts = _accum_0
    end
    local converted = convert_syllables(texts)
    for k, syllable in ipairs(word) do
      out[#out + 1] = converted[k]
      out[#out + 1] = syllable.group
    end
    word = { }
  end
  while i <= n do
    local c = body:sub(i, i)
    if c == "%" then
      local newline = body:find("\n", i, true)
      local stop = newline or (n + 1)
      pending[#pending + 1] = body:sub(i, stop - 1)
      i = stop
    elseif c == "$" then
      pending[#pending + 1] = body:sub(i, math.min(i + 1, n))
      i = i + 2
    elseif c == "(" then
      local close = close_group(body, i)
      local group = body:sub(i, close)
      word[#word + 1] = {
        text = table.concat(pending),
        group = group
      }
      pending = { }
      i = close + 1
      local tail = ""
      while true do
        local tag = body:match("^</[a-z]+>", i)
        if not (tag) then
          break
        end
        tail = tail .. tag
        i = i + #tag
      end
      word[#word].group = group .. tail
      local space = body:match("^%s+", i)
      if space or i > n then
        flush()
        if space then
          out[#out + 1] = space
          i = i + #space
        end
      end
    else
      pending[#pending + 1] = c
      i = i + 1
    end
  end
  flush()
  if #pending > 0 then
    out[#out + 1] = table.concat(pending)
  end
  return table.concat(out)
end
apply = function(source)
  local prefix, body = split_body((tostring(source)))
  if prefix then
    return prefix .. convert_body(body)
  else
    return convert_body(body)
  end
end
M = {
  convert_word = convert_word,
  convert_syllables = convert_syllables,
  apply = apply,
  canon_char = canon_char,
  split_verses = split_verses
}
return M
