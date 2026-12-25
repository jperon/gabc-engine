local latin = require("gabc_latin")
local gabc_tones = { }
local parse_notes
parse_notes = function(str)
  local tokens = { }
  for chunk in (str or ""):gmatch("%S+") do
    local accent = false
    if chunk:sub(1, 1) == "'" then
      accent = true
      chunk = chunk:sub(2)
    end
    local dots = 0
    while chunk:sub(-1) == "." do
      dots = dots + 1
      chunk = chunk:sub(1, -2)
    end
    tokens[#tokens + 1] = {
      notes = chunk,
      accent = accent,
      dots = dots,
      open = (chunk:match("r$")) ~= nil
    }
  end
  return tokens
end
gabc_tones.parse_notes = parse_notes
local TONES = {
  ["1"] = {
    id = 18352,
    mode = 1,
    page = "LU p. 113 (Tonus I)",
    source = "jgabc psalmtone.js g_tones['1.'] (l. 101–115) ; GregoBase 18352 ; LU p. 113",
    clef = "c4",
    tenor = "h",
    flex = "gr",
    intonation = "f gh",
    mediant = "f gh hr 'ixi hr 'g hr h.",
    solemn = "f gh hr hg ixgi h hr 'hg gh..",
    med_cad = {
      accents = 2,
      prep = 0,
      after = 0
    },
    term_cad = {
      accents = 1,
      prep = 2,
      after = 0
    },
    final = "D",
    terminations = {
      D = {
        notes = "hr g f 'gh gr gvFED.",
        source = "jgabc 1.D ; GregoBase 18352 alt d3 (même mélodie) ; LU p. 113"
      },
      ["D-"] = {
        notes = "hr g f 'g gr gvFED.",
        source = "jgabc 1.D- ; GregoBase 18352 alt d2 ; LU p. 113"
      },
      D2 = {
        notes = "hr g f gr 'gf d.",
        source = "jgabc 1.D2 ; aucun d dans 18352 (cadence dactylique du LU) ; LU p. 113"
      },
      f = {
        notes = "hr g f 'gh gr gf..",
        source = "jgabc 1.f ; GregoBase 18352 alt f ; LU p. 113"
      },
      g = {
        notes = "hr g f 'gh gr g.",
        source = "jgabc 1.g ; GregoBase 18352 alt g ; LU p. 113"
      },
      g2 = {
        notes = "hr g f 'g gr ghg.",
        source = "jgabc 1.g2 ; GregoBase 18352 alt g2 ; LU p. 113"
      },
      g3 = {
        notes = "hr g f 'h gr g.",
        source = "jgabc 1.g3 ; GregoBase 18352 alt g3"
      },
      a = {
        notes = "hr g f 'g hr h.",
        source = "jgabc 1.a ; GregoBase 18352 alt a"
      },
      a2 = {
        notes = "hr g f 'g gr gh..",
        source = "jgabc 1.a2 ; GregoBase 18352 alt a2"
      },
      a3 = {
        notes = "hr g f 'gh gr gh..",
        source = "jgabc 1.a3 ; GregoBase 18352 alt a3"
      }
    }
  },
  ["2"] = {
    id = 18353,
    mode = 2,
    page = "LU p. 114 (Tonus II)",
    source = "jgabc psalmtone.js g_tones['2.'] (l. 116–120) ; GregoBase 18353 ; LU p. 114",
    clef = "f3",
    tenor = "h",
    flex = "fr",
    intonation = "e f",
    mediant = "e f hr 'i hr h.",
    solemn = "e fe eh hr hg hi i 'hi hr h.",
    med_cad = {
      accents = 1,
      prep = 0,
      after = 0
    },
    term_cad = {
      accents = 1,
      prep = 1,
      after = 0
    },
    final = "d",
    alt = "2*",
    terminations = {
      d = {
        notes = "hr g 'e fr f.",
        source = "jgabc 2.termination ; GregoBase 18353 alt d ; LU p. 114"
      },
      ["--monasticus"] = {
        notes = "hr g er 'ef f.",
        source = "jgabc g_tones['2. monasticus'] (l. 121–125)"
      }
    }
  },
  ["2*"] = {
    id = 18354,
    mode = 2,
    page = "Antiphonale Romanum II, 2009, p. 739 (Tonus II*)",
    source = "GregoBase 18354/18355 Tonus II* ; LU p. 114 (ton II, comparaison)",
    clef = "f3",
    tenor = "i",
    flex = "hr",
    intonation = "i hi",
    mediant = "i hi hr h i i h i 'j ir i.",
    med_cad = {
      accents = 1,
      prep = 2,
      after = 0
    },
    term_cad = {
      accents = 1,
      prep = 3,
      after = 0
    },
    final = "a",
    terminations = {
      a = {
        notes = "ir h i j 'h fr f.",
        source = "GregoBase 18355 Tonus II*, alt a [d] (AR II 2009, p. 739) ; annotation 2*a"
      },
      c = {
        notes = "i i i 'ihr h.",
        source = "GregoBase 18354 Tonus II*, alt c [f] (AR II 2009, p. 739) ; annotation 2*c"
      },
      ["d*"] = {
        notes = "ir h i j 'h ir i.",
        source = "GregoBase 18354/18355 Tonus II*, alt d [g] (AR II 2009, p. 739)"
      }
    }
  },
  ["3"] = {
    id = 18356,
    mode = 3,
    page = "LU p. 114 (Tonus III)",
    source = "jgabc psalmtone.js g_tones['3.'] (l. 126–135) ; LU p. 114 ; GregoBase 18356 (comparaison)",
    clef = "c4",
    tenor = "j",
    flex = "hr",
    intonation = "g hj",
    mediant = "g hj jr 'k jr jr 'ih j.",
    solemn = "g hj jr 'jk jr jr 'ih hj..",
    med_cad = {
      accents = 2,
      prep = 0,
      after = 1
    },
    term_cad = {
      accents = 1,
      prep = 1,
      after = 0
    },
    final = "a",
    alt = "3m",
    terminations = {
      a = {
        notes = "jr h 'j jr ih..",
        source = "jgabc 3.a ; GregoBase 18356 alt a ; LU p. 114"
      },
      b = {
        notes = "jr h 'j jr i.",
        source = "jgabc 3.b ; GregoBase 18356 alt b ; LU p. 114"
      },
      a2 = {
        notes = "jr h i 'h gr gh..",
        source = "jgabc 3.a2 corrigé (EUOUAE 3a2 : do la si la sol la) ; GregoBase 18356 alt a2"
      },
      g = {
        notes = "jr h i 'h gr g.",
        source = "jgabc 3.g corrigé (EUOUAE 3g : do la si la sol) ; GregoBase 18356 alt g"
      },
      g2 = {
        notes = "jr h j i 'h gr g.",
        source = "jgabc 3.g2 ; GregoBase 18356 alt g2"
      }
    }
  },
  ["3m"] = {
    id = 18356,
    mode = 3,
    page = "LU p. 114 (Tonus III, forme monastique à dominante si)",
    source = "jgabc psalmtone.js g_tones['3. antiquo'] (l. 136–146) ; dominante si du ton monastique, LU / Antiphonale de Noël (Matines de Noël)",
    clef = "c4",
    tenor = "i",
    flex = "hr",
    intonation = "g hi",
    mediant = "g hi ir 'k jr jr 'ih j.",
    solemn = "g hi ir 'jk jr jr 'ih hj..",
    med_cad = {
      accents = 2,
      prep = 0,
      after = 1
    },
    term_cad = {
      accents = 1,
      prep = 1,
      after = 0
    },
    final = "a",
    terminations = {
      a = {
        notes = "ir 'j hr hr 'j jr ih..",
        source = "jgabc 3. antiquo a ; EUOUAE 3a des antiennes (si si do la do si la)"
      },
      b = {
        notes = "ir 'j hr hr 'j jr i.",
        source = "jgabc 3. antiquo b ; EUOUAE 3b"
      },
      a2 = {
        notes = "ir 'j hr hi 'h gr gh..",
        source = "jgabc 3. antiquo a2"
      },
      a3 = {
        notes = "ir 'ji hr hi 'h gr gh..",
        source = "jgabc 3. antiquo a3"
      },
      g = {
        notes = "ir 'j hr hi 'h gr g.",
        source = "jgabc 3. antiquo g"
      },
      g2 = {
        notes = "ir 'ji hr hi 'h gr g.",
        source = "jgabc 3. antiquo g2"
      }
    }
  },
  ["4"] = {
    id = 18357,
    mode = 4,
    page = "LU p. 115 (Tonus IV)",
    source = "jgabc psalmtone.js g_tones['4.'] (l. 147–153) ; GregoBase 18357 ; LU p. 115",
    clef = "c4",
    tenor = "h",
    flex = "gr",
    intonation = "h gh",
    mediant = "h gh hr g h 'i hr h.",
    solemn = "h gh hr hg gi i 'hi hr h.",
    med_cad = {
      accents = 1,
      prep = 2,
      after = 0
    },
    term_cad = {
      accents = 1,
      prep = 3,
      after = 1
    },
    final = "E",
    alt = "4alt",
    terminations = {
      E = {
        notes = "hr g h ih gr 'gf e.",
        source = "jgabc 4.E ; GregoBase 18357 alt e ; LU p. 115"
      },
      g = {
        notes = "hr 'h gr g.",
        source = "jgabc 4.g ; GregoBase 18357 alt g ; LU p. 115"
      }
    }
  },
  ["4alt"] = {
    id = 18357,
    mode = 4,
    page = "LU p. 115 (Tonus IV, « Another position of the same tone »)",
    source = "jgabc psalmtone.js g_tones['4. alt'] (l. 160–168) ; LU p. 115",
    clef = "c3",
    tenor = "i",
    flex = "hr",
    intonation = "i hi",
    mediant = "i hi ir h i 'j ir i.",
    solemn = "i hi ir ih hj j 'ij ir i.",
    med_cad = {
      accents = 1,
      prep = 2,
      after = 0
    },
    term_cad = {
      accents = 1,
      prep = 3,
      after = 0
    },
    final = "A",
    terminations = {
      A = {
        notes = "ir h i j 'h fr f.",
        source = "jgabc g_tones['4. alt'].terminations['A'] (psalmtone.js l. 163–166) ; LU p. 115, « Another position of the same tone »"
      },
      ["A*"] = {
        notes = "ir h i j 'h fr fg..",
        source = "jgabc g_tones['4. alt'].terminations['A*'] (psalmtone.js l. 163–166) ; LU p. 115"
      },
      c = {
        notes = "ir 'i hr h.",
        source = "jgabc g_tones['4. alt'].terminations['c'] (psalmtone.js l. 163–166) ; LU p. 115"
      },
      d = {
        notes = "ir h i j 'h ir i.",
        source = "jgabc g_tones['4. alt'].terminations['d'] (psalmtone.js l. 163–166) ; LU p. 115"
      }
    }
  },
  ["5"] = {
    id = 18359,
    mode = 5,
    page = "LU p. 115 (Tonus V)",
    source = "jgabc psalmtone.js g_tones['5.'] (l. 179–183) ; GregoBase 18359 (IIV*V) ; LU p. 115",
    clef = "c3",
    tenor = "h",
    flex = "fr",
    intonation = "d f",
    mediant = "d f hr 'i hr h.",
    solemn = "d f hr i 'i hr h.",
    med_cad = {
      accents = 1,
      prep = 0,
      after = 0
    },
    term_cad = {
      accents = 2,
      prep = 0,
      after = 0
    },
    final = "a",
    terminations = {
      a = {
        notes = "hr 'i gr 'h fr f.",
        source = "jgabc 5.termination ; GregoBase 18359 alt a ; LU p. 115 (terminaison à 2 accents)"
      }
    }
  },
  ["6"] = {
    id = 18360,
    mode = 6,
    page = "LU p. 116 (Tonus VI)",
    source = "jgabc psalmtone.js g_tones['6.'] (l. 184–188) ; GregoBase 18360 ; LU p. 116",
    clef = "c4",
    tenor = "h",
    flex = "gr",
    intonation = "f gh",
    mediant = "f gh hr g 'h fr f.",
    mediant_alt = "f gh hr 'ixi hr 'g hr h.",
    solemn = "f gh hr hg ixgi h hr 'hg gh..",
    med_cad = {
      accents = 1,
      prep = 1,
      after = 0
    },
    term_cad = {
      accents = 1,
      prep = 2,
      after = 0
    },
    final = "f",
    terminations = {
      f = {
        notes = "hr f gh 'g fr f.",
        source = "jgabc 6.termination ; GregoBase 18360 alt f ; LU p. 116"
      }
    }
  },
  ["7"] = {
    id = 18361,
    mode = 7,
    page = "LU p. 116 (Tonus VII)",
    source = "jgabc psalmtone.js g_tones['7.'] (l. 193–204) ; GregoBase 18361 ; LU p. 116",
    clef = "c3",
    tenor = "i",
    flex = "hr",
    intonation = "hg hi",
    mediant = "hg hi ir 'k jr j 'i jr j.",
    mediant_short = "hg hi ir i.",
    solemn = "ehg hi ir 'ik jr jr 'ji ij..",
    med_cad = {
      accents = 2,
      prep = 0,
      after = 0
    },
    term_cad = {
      accents = 2,
      prep = 0,
      after = 0
    },
    final = "a",
    terminations = {
      a = {
        notes = "ir 'j ir 'h hr gf..",
        source = "jgabc 7.a ; GregoBase 18361 alt a ; LU p. 116"
      },
      b = {
        notes = "ir 'j ir 'h hr g.",
        source = "jgabc 7.b ; LU p. 116"
      },
      c = {
        notes = "ir 'j ir 'h hr gh..",
        source = "jgabc 7.c ; GregoBase 18361 alt c ; LU p. 116"
      },
      c2 = {
        notes = "ir 'j ir 'h hr ih..",
        source = "jgabc 7.c2 ; GregoBase 18361 alt c2 ; LU p. 116"
      },
      d = {
        notes = "ir 'j ir 'h hr gi..",
        source = "jgabc 7.d ; LU p. 116"
      }
    }
  },
  ["8"] = {
    id = 18362,
    mode = 8,
    page = "LU p. 117 (Tonus VIII)",
    source = "jgabc psalmtone.js g_tones['8.'] (l. 205–212) ; GregoBase 18362 ; LU p. 117",
    clef = "c4",
    tenor = "j",
    flex = "hr",
    intonation = "g h",
    mediant = "g h jr 'k jr j.",
    solemn = "g hg gj jr ji jk k 'jk jr j.",
    med_cad = {
      accents = 1,
      prep = 0,
      after = 0
    },
    term_cad = {
      accents = 1,
      prep = 2,
      after = 0
    },
    final = "G",
    terminations = {
      G = {
        notes = "jr i j 'h gr g.",
        source = "jgabc 8.G ; GregoBase 18362 alt g ; LU p. 117"
      },
      ["G*"] = {
        notes = "jr i j 'h gr gh..",
        source = "jgabc 8.G* (psalmtone.js l. 208) ; LU p. 117"
      },
      g2 = {
        notes = "jr i j 'h gr ghg.",
        source = "GregoBase 18362 Tonus VIII, alt g2 (finale ghg) ; LU p. 117 ; annotation 8g2"
      },
      c = {
        notes = "jr h j 'k jr j.",
        source = "jgabc 8.c ; LU p. 117"
      },
      e = {
        notes = "jr i j 'h gr e.",
        source = "antienne 14194 « María dixit », finale e (GregoBase 14194) ; LU p. 117, terminaison à 1 accent et 2 préparatoires ; transposition de 8.G sur la différence e — cas absent de la table de démonstration"
      }
    }
  },
  ["per"] = {
    id = 18366,
    mode = 4,
    page = "LU p. 117 (The « Peregrinus » Tone)",
    source = "jgabc psalmtone.js g_tones['per.'] (l. 213–216) ; GregoBase 18366 ; LU p. 117",
    clef = "c4",
    tenor = "h",
    flex = "h gr",
    intonation = "ixhi hr",
    mediant = "ixhi hr g ixi h 'g fr f.",
    mediant_alt = "ixhi hr ixi h 'g fr f.",
    med_cad = {
      accents = 1,
      prep = 3,
      after = 0
    },
    term_cad = {
      accents = 1,
      prep = 1,
      after = 0
    },
    final = "",
    terminations = {
      [""] = {
        notes = "gr d 'f fr ed..",
        source = "jgabc per.termination ; GregoBase 18366 ; LU p. 117 (1 accent, 1 préparatoire)"
      }
    }
  },
  ["in_dir"] = {
    id = nil,
    mode = nil,
    page = "LU p. 118 (The Tone « in directum »)",
    source = "jgabc psalmtone.js g_tones['in dir. romanus'] (l. 227–230) ; MRoth1910 Vesperale Romanum, tonus_in_directum ; LU p. 118",
    clef = "c3",
    tenor = "h",
    flex = nil,
    intonation = "",
    mediant = "hr g f 'h hr h.",
    med_cad = {
      accents = 1,
      prep = 2,
      after = 0
    },
    term_cad = {
      accents = 1,
      prep = 0,
      after = 0
    },
    final = "",
    terminations = {
      [""] = {
        notes = "hr f.",
        source = "jgabc in dir. romanus (hr f.) ; MRoth1910 tonus_in_directum ; LU p. 118"
      },
      ["--monasticus"] = {
        notes = "hr h.",
        source = "jgabc g_tones['in dir. monasticus'] (l. 231–234)"
      },
      ["--TP"] = {
        notes = "hr e f 'g fr f.",
        source = "jgabc g_tones['in dir. T.P.'] (l. 235–237)"
      },
      ["--horas"] = {
        notes = "hr f 'g gr g.",
        source = "jgabc g_tones['in dir. ad Horas 2 nov ad lib.'] (l. 238–241)"
      }
    }
  }
}
local ALIASES = {
  ["1D"] = "1",
  ["2f"] = "2",
  ["3a"] = "3",
  ["4E"] = "4",
  ["4A"] = "4alt",
  ["4A*"] = "4alt",
  ["4c"] = "4alt",
  ["4d"] = "4alt",
  ["5a"] = "5",
  ["6f"] = "6",
  ["7a"] = "7",
  ["8G"] = "8",
  ["8g2"] = "8",
  ["8e"] = "8",
  ["2a"] = "2*",
  ["2c"] = "2*",
  ["2d*"] = "2*",
  ["P"] = "per",
  ["peregrinus"] = "per",
  ["per."] = "per",
  ["in_directum"] = "in_dir",
  ["in dir. romanus"] = "in_dir"
}
local resolve
resolve = function(name)
  local key = tostring(name or "")
  key = ALIASES[key] or key
  local tone = TONES[key]
  if not (tone) then
    if key:match("^%d+[A-Za-z0-9%*%-]+$") then
      key = (key:match("^(%d)")) or key
    end
    tone = TONES[key]
  end
  if not (tone) then
    return nil, "ton inconnu : " .. tostring(tostring(name))
  end
  return tone
end
local _list_0 = {
  "1",
  "2",
  "3",
  "4",
  "5",
  "6",
  "7",
  "8"
}
for _index_0 = 1, #_list_0 do
  local key = _list_0[_index_0]
  TONES[key].solemn_source = "jgabc psalmtone.js g_tones['" .. tostring(key) .. ".'].solemn ; LU pp. 213–218 (Magnificat, The Solemn Tones) ; LU p. 113 (Benedictus et Magnificat)"
end
for alias, key in pairs(ALIASES) do
  if not (TONES[alias]) then
    TONES[alias] = TONES[key]
  end
end
gabc_tones.TONES = TONES
gabc_tones.ALIASES = ALIASES
gabc_tones.resolve = resolve
local EUOUAE = {
  "e",
  "u",
  "o",
  "u",
  "a",
  "e"
}
local euouae_lyric
euouae_lyric = function(s)
  s = (tostring(s or ""):gsub("<[^>]->", ""))
  return (s:gsub("[^%a]", "")):lower()
end
local euouae_group
euouae_group = function(grp)
  local clean = (tostring(grp or ""):gsub("%b[]", ""))
  local letters = (clean:lower():gsub("[^a-m]", ""))
  return letters
end
local euouae_tokens
euouae_tokens = function(gabc)
  local src = tostring(gabc or "")
  local seq, toks, found = { }, { }, nil
  local pos = 1
  while true do
    local open = src:find("(", pos, true)
    if not (open) then
      break
    end
    local close = src:find(")", open + 1, true)
    if not (close) then
      break
    end
    local lyric = euouae_lyric(src:sub(pos, open - 1))
    if lyric ~= "" then
      seq[#seq + 1] = lyric
      toks[#toks + 1] = euouae_group(src:sub(open + 1, close - 1))
      if #seq > 6 then
        table.remove(seq, 1)
        table.remove(toks, 1)
      end
      if #seq == 6 then
        local complete = true
        for i = 1, 6 do
          if seq[i] ~= EUOUAE[i] then
            complete = false
            break
          end
        end
        if complete then
          found = { }
          for _index_0 = 1, #toks do
            local t = toks[_index_0]
            found[#found + 1] = t
          end
        end
      end
    end
    pos = close + 1
  end
  return found
end
gabc_tones.euouae_tokens = euouae_tokens
local euouae_clef
euouae_clef = function(gabc)
  for clef in (tostring(gabc or "")):gmatch("%(([cf]b?%d)%)") do
    return clef
  end
  return nil
end
local height_of
height_of = function(letter, clef)
  local kind, line = clef:match("^([cf])b?(%d)$")
  if not (kind) then
    return nil
  end
  local p = (letter:byte()) - (("c"):byte())
  return ((function()
    if kind == "f" then
      return 3
    else
      return 0
    end
  end)()) + p - (2 * tonumber(line) - 1)
end
local flat_euouae
flat_euouae = function(tokens)
  return table.concat(tokens, "")
end
local squeeze
squeeze = function(notes)
  local out = { }
  for c in (tostring(notes)):gmatch("[a-m]") do
    if #out == 0 or out[#out] ~= c then
      out[#out + 1] = c
    end
  end
  return table.concat(out)
end
local contour
contour = function(notes, clef)
  local hs = { }
  for c in (tostring(notes)):gmatch("[a-m]") do
    hs[#hs + 1] = height_of(c, clef)
  end
  local out = { }
  for i = 2, #hs do
    if hs[i] ~= nil and hs[i - 1] ~= nil then
      out[#out + 1] = (hs[i] - hs[i - 1]) % 7
    end
  end
  return out
end
local difference_of
difference_of = function(gabc, mode)
  local tokens = euouae_tokens(gabc)
  if not (tokens) then
    return nil
  end
  local eu = flat_euouae(tokens)
  if #eu == 0 then
    return nil
  end
  local clef = euouae_clef(gabc)
  if not (clef) then
    return nil
  end
  local tone = resolve(mode)
  if not (tone) then
    return nil
  end
  local ec = squeeze(eu)
  local eiv = contour(ec, clef)
  local positions = {
    tone
  }
  if tone.alt then
    positions[#positions + 1] = TONES[tone.alt]
  end
  local candidates = { }
  for _index_0 = 1, #positions do
    local t = positions[_index_0]
    for k, term in pairs(t.terminations) do
      local _continue_0 = false
      repeat
        if (k:sub(1, 2)) == "--" then
          _continue_0 = true
          break
        end
        candidates[#candidates + 1] = {
          key = k,
          notes = term.notes,
          clef = t.clef,
          final = t.final,
          order = #candidates
        }
        _continue_0 = true
      until true
      if not _continue_0 then
        break
      end
    end
  end
  table.sort(candidates, function(a, b)
    if a.key ~= b.key then
      return a.key < b.key
    end
    return a.order < b.order
  end)
  local best, best_score, best_final = nil, -1, false
  for _index_0 = 1, #candidates do
    local _continue_0 = false
    repeat
      local cand = candidates[_index_0]
      local tc = squeeze(euouae_group(cand.notes))
      if #tc == 0 then
        _continue_0 = true
        break
      end
      local tiv = contour(tc, cand.clef)
      local n = math.min(#tiv, #eiv)
      local same = 0
      while same < n and eiv[#eiv - same] == tiv[#tiv - same] do
        same = same + 1
      end
      if not (same == #tiv) then
        _continue_0 = true
        break
      end
      local final_equal = (height_of(tc:sub(#tc), cand.clef) % 7) == (height_of(ec:sub(#ec), clef) % 7)
      if (#tiv > best_score) or (#tiv == best_score and final_equal and not best_final) or (#tiv == best_score and final_equal == best_final and cand.key == cand.final) then
        best, best_score, best_final = cand.key, #tiv, final_equal
      end
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
  return best
end
gabc_tones.difference_of = difference_of
local letter_of
letter_of = function(height, clef)
  local kind, line = clef:match("^([cf])b?(%d)$")
  if not (kind) then
    return nil
  end
  local p = height - ((function()
    if kind == "f" then
      return 3
    else
      return 0
    end
  end)()) + 2 * tonumber(line) - 1
  while p < -2 do
    p = p + 7
  end
  while p > 10 do
    p = p - 7
  end
  return string.char((("c"):byte()) + p)
end
local formula_runs
formula_runs = function(formula)
  local fnotes, owners = { }, { }
  for t, tok in ipairs(formula) do
    for c in euouae_group(tok.notes):gmatch("[a-m]") do
      if #fnotes == 0 or fnotes[#fnotes] ~= c then
        fnotes[#fnotes + 1] = c
        owners[#owners + 1] = {
          t
        }
      else
        table.insert(owners[#owners], t)
      end
    end
  end
  return fnotes, owners
end
local euouae_runs
euouae_runs = function(eu)
  local enotes, runs = { }, { }
  for i, c in ipairs(eu) do
    if #enotes == 0 or enotes[#enotes] ~= c then
      enotes[#enotes + 1] = c
      runs[#runs + 1] = {
        i
      }
    else
      table.insert(runs[#runs], i)
    end
  end
  return enotes, runs
end
local owner_of
owner_of = function(formula, owners_k)
  local owner = owners_k[1]
  for _index_0 = 1, #owners_k do
    local t = owners_k[_index_0]
    if formula[t].accent then
      owner = t
    end
  end
  if not (formula[owner].accent) then
    for _index_0 = 1, #owners_k do
      local t = owners_k[_index_0]
      if not (formula[t].open) then
        owner = t
      end
    end
  end
  return owner
end
local last_accent_of
last_accent_of = function(formula)
  local last_accent = 0
  for t = 1, #formula do
    if formula[t].accent then
      last_accent = t
    end
  end
  return last_accent
end
local run_spans
run_spans = function(run, eu_token)
  for i = 2, #run do
    if eu_token[run[i]] ~= eu_token[run[1]] then
      return true
    end
  end
  return false
end
local share_open_after_accent
share_open_after_accent = function(st, assigned, k, owner, note)
  local formula = st.formula
  local last_accent = st.last_accent
  local _list_1 = st.owners[k]
  for _index_0 = 1, #_list_1 do
    local t = _list_1[_index_0]
    if t > last_accent and t ~= owner and formula[t].open and not assigned[t] then
      assigned[t] = {
        note
      }
    end
  end
end
local assign_spans
assign_spans = function(st, assigned, k, run, owner)
  local segments = { }
  for _index_0 = 1, #run do
    local i = run[_index_0]
    local ti = st.eu_token[i]
    if #segments == 0 or segments[#segments].ti ~= ti then
      segments[#segments + 1] = {
        ti = ti,
        notes = {
          i
        }
      }
    else
      table.insert(segments[#segments].notes, i)
    end
  end
  local targets, seen = { }, { }
  local _list_1 = st.owners[k]
  for _index_0 = 1, #_list_1 do
    local t = _list_1[_index_0]
    if not (seen[t]) then
      seen[t] = true
      if not (t == #st.formula) then
        targets[#targets + 1] = t
      end
    end
  end
  local si = 1
  for _index_0 = 1, #targets do
    local t = targets[_index_0]
    if si > #segments then
      break
    end
    local _update_0 = t
    assigned[_update_0] = assigned[_update_0] or { }
    local _list_2 = segments[si].notes
    for _index_1 = 1, #_list_2 do
      local i = _list_2[_index_1]
      table.insert(assigned[t], i)
    end
    si = si + 1
  end
  if seen[#st.formula] then
    local _update_0 = #st.formula
    assigned[_update_0] = assigned[_update_0] or { }
    table.insert(assigned[#st.formula], run[#run])
  end
  return share_open_after_accent(st, assigned, k, owner, run[#run])
end
local assign_run
assign_run = function(st, assigned, k, run, owner)
  local notes = { }
  for _index_0 = 1, #run do
    local i = run[_index_0]
    notes[#notes + 1] = i
  end
  if st.formula[owner].open and #notes > 1 then
    notes = {
      notes[#notes]
    }
  end
  local _update_0 = owner
  assigned[_update_0] = assigned[_update_0] or { }
  for _index_0 = 1, #notes do
    local i = notes[_index_0]
    assigned[owner][#assigned[owner] + 1] = i
  end
  return share_open_after_accent(st, assigned, k, owner, notes[#notes])
end
local assign_formula
assign_formula = function(st, assigned)
  for k = 1, #st.fnotes do
    local owner = owner_of(st.formula, st.owners[k])
    local run = st.runs[st.offset + k]
    if run_spans(run, st.eu_token) and #run > 1 then
      assign_spans(st, assigned, k, run, owner)
    else
      assign_run(st, assigned, k, run, owner)
    end
  end
  return assigned
end
local consolidate_final
consolidate_final = function(st, tokens, eu, assigned)
  local formula = st.formula
  local last_token = #tokens
  local last_first = #eu
  while last_first > 1 and st.eu_token[last_first - 1] == last_token do
    last_first = last_first - 1
  end
  local merged = false
  local _list_1 = st.runs
  for _index_0 = 1, #_list_1 do
    local run = _list_1[_index_0]
    if run[1] < last_first and run[#run] >= last_first then
      merged = true
      break
    end
  end
  local final_owner = #formula
  local final = { }
  for i = last_first, #eu do
    final[#final + 1] = i
  end
  if merged and #final > 0 and not formula[final_owner].open then
    for t = 1, #formula do
      if assigned[t] then
        local kept = { }
        local _list_2 = assigned[t]
        for _index_0 = 1, #_list_2 do
          local i = _list_2[_index_0]
          if i < last_first then
            kept[#kept + 1] = i
          end
        end
        assigned[t] = #kept > 0 and kept or nil
      end
    end
    assigned[final_owner] = final
    for t = st.last_accent + 1, final_owner - 1 do
      if formula[t].open and not assigned[t] then
        assigned[t] = {
          final[1]
        }
      end
    end
  end
end
local render_termination
render_termination = function(formula, assigned, eu)
  local parts = { }
  for t = 1, #formula do
    local _continue_0 = false
    repeat
      local tok, notes = formula[t], assigned[t]
      if not (notes) then
        _continue_0 = true
        break
      end
      if #notes == 0 then
        if not (tok.accent) then
          _continue_0 = true
          break
        end
        return nil
      end
      local s = table.concat((function()
        local _accum_0 = { }
        local _len_0 = 1
        for _index_0 = 1, #notes do
          local i = notes[_index_0]
          _accum_0[_len_0] = eu[i]
          _len_0 = _len_0 + 1
        end
        return _accum_0
      end)())
      if tok.accent then
        s = "'" .. s
      end
      s = s .. string.rep(".", tok.dots)
      if tok.open then
        s = s .. "r"
      end
      parts[#parts + 1] = s
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
  if #parts == 0 then
    return nil
  end
  return table.concat(parts, " ")
end
local euouae_termination
euouae_termination = function(gabc, mode)
  local tokens = euouae_tokens(gabc)
  if not (tokens) then
    return nil
  end
  local diff = difference_of(gabc, mode)
  if not (diff) then
    return nil
  end
  local tone = resolve(mode)
  local term = tone and tone.terminations[diff]
  if not (term) then
    return nil
  end
  local clef = euouae_clef(gabc)
  if not (clef) then
    return nil
  end
  local eu, eu_token = { }, { }
  for ti, tok in ipairs(tokens) do
    for c in tok:gmatch("[a-m]") do
      eu[#eu + 1] = letter_of(height_of(c, clef), tone.clef)
      eu_token[#eu_token + 1] = ti
    end
  end
  local formula = parse_notes(term.notes)
  local fnotes, owners = formula_runs(formula)
  local enotes, runs = euouae_runs(eu)
  local offset = #enotes - #fnotes
  if offset < 0 then
    return nil
  end
  for k = 1, #fnotes do
    if enotes[offset + k] ~= fnotes[k] then
      return nil
    end
  end
  local st = {
    formula = formula,
    owners = owners,
    runs = runs,
    eu_token = eu_token,
    offset = offset,
    fnotes = fnotes,
    last_accent = last_accent_of(formula)
  }
  local assigned = { }
  assign_formula(st, assigned)
  consolidate_final(st, tokens, eu, assigned)
  return render_termination(formula, assigned, eu)
end
gabc_tones.euouae_termination = euouae_termination
local FIXED = {
  deus_festal = {
    id = 7417,
    page = "LU p. 250 (Deus in adjutorium, ton festif)",
    gabc = [[(c3) DE(h)us(h'_) (,) in(h) ad(h)ju(h)tó(hi)ri(h)um(h) me(h)um(h'_) in(h)tén(gh)de.(h.) (::)
<sp>R/</sp>. Dó(h)mi(h)ne(h'_) (,) ad(h) ad(h)ju(h)ván(h)dum(h) me(h'_) fe(h)stí(gh)na.(h.) (:)
Gló(h)ri(h)a(h) Pa(h)tri,(h) et(h) Fí(h)li(h)o,(h'_) (,) et(h) Spi(h)rí(h)tu(h)i(h) San(gh)cto.(h.) (:)
Sic(h)ut(h) e(h)rat(h) in(h) prin(h)cí(h)pi(h)o,(h) et(h) nunc,(h) et(h) sem(h)per,(h.) (,) et(h) in(h) saé(h)cu(h)la(h) sae(h)cu(h)ló(h)rum.(h) A(gh)men.(h.) (;)
Al(h)le(i)lú(hg~){ia}.(g.) (::) (Z-)
<alt>A Septuagesima usque ad Pascha, loco Alleluia, dicitur :</alt>
Laus(h) ti(h)bi(h) Dó(h)mi(h)ne(h'_) Rex(h) ae(h)tér(h)nae(i) gló(h')ri(h)ae.(g.) (::)]]
  },
  deus_simple = {
    id = 8235,
    page = "LU p. 263 (Deus in adjutorium, ton simple)",
    gabc = [[(c3) DE(h)us(h'_) (,) in(h) ad(h)ju(h)tó(i)ri(h)um(h) me(h)um(h'_) in(h)tén(g)de.(h.) (::)
<sp>R/</sp>. Dó(h)mi(h)ne(h'_) (,) ad(h) ad(h)ju(h)ván(h)dum(h) me(h'_) fe(h)stí(g)na.(h.) (:) Gló(h)ri(h)a(h) Pa(h)tri,(h) et(h) Fí(h)li(h)o,(h'_) (,) et(h) Spi(h)rí(h)tu(h)i(h) San(g)cto.(h.) (:) Sic(h)ut(h) e(h)rat(h) in(h) prin(h)cí(h)pi(h)o,(h) et(h) nunc,(h) et(h) sem(h)per,(h.) (,) et(h) in(h) saé(h)cu(h)la(h) sae(h)cu(h)ló(h)rum.(h) A(g)men.(h.) (;) Al(h)le(i)lú(hg~){ia}.(g.) (::) <i>Or :</i>() Laus(h) ti(h)bi(h) Dó(h)mi(h)ne(h'_) Rex(h) ae(h)tér(h)nae(i) gló(h')ri(h)ae.(g.) (::)]]
  },
  domine_labia = {
    id = 9173,
    page = "LU p. 368 (Domine labia mea aperies)",
    gabc = [[(c3) DO(h)mi(h)ne,(h'_) lá(h)bi(h)a(h) me(h)a(h) a(h)pé(g)ri(h)es.(h.) (::) <sp>R/</sp>. Et(h) os(h) me(h)um(h) an(h)nun(h)ti(h)á(h)bit(h) lau(h)dem(h) tu(g)am.(h.) (::)]]
  },
  adjutorium_nostrum = {
    id = 2426,
    page = "LU p. 285 (Adjutorium nostrum)",
    gabc = [[(c4) AD(f)ju(g)tó(h')ri(g)um(f') no(g)strum(f'_) *(,) in(f) nó(e_[uh:l]f)mi(g)ne(fe) Dó(d)mi(d)ni.(d.) (::) <eu>E(h) u(h) o(g) u(f) a(g) e.</eu>(ghg.) (::)]]
  },
  benedicamus_advent = {
    id = 9841,
    page = "LU p. 127 (Benedicamus Domino, dimanches d'Avent et de Carême)",
    gabc = [[(c4) BE(f)ne(f')di(g)cá(gv_[oh:h]FE)mus(d_c) Dó(ixf!gwhg/hih)mi(gf)no.(f.) (::) (Z-)
<sp>R/</sp>. De(fggvFE)o(d_c) grá(ixf!gwhg/hih)ti(gf)as.(f.) (::)]]
  },
  benedicamus_minor = {
    id = 9847,
    page = "LU p. 240 (Benedicamus Domino, heures mineures ; Fidelium animae)",
    gabc = [[(c3) <sp>V/</sp>. Be(h')ne(h)di(h)cá(hi)mus(i') Dó(i)mi(i)no.(ivHG.) (::)
<sp>R/</sp>. De(i)o(i') grá(i)ti(i)as.(ivHG.) (::) (e+Z-)
<sp>V/</sp>. Fi(e)dé(e)li(e)um(e) á(e)ni(e)mae(e) per(e) mi(e)se(e)ri(e)cór(e)di(e)am(e) De(e)i(e) re(e)qui(e)é(e)scant(e) in(e) pa(e)ce.(e.) (::)
<sp>R/</sp>. A(e.)men.(e.) (::)]]
  },
  gloria_patri_8 = {
    id = 4624,
    page = "Graduel 1961 p. 137* = mêmes formules que LU pp. 113–117 (Gloria Patri VIII)",
    gabc = [[(c4) GLó(g)ri(hg)a(gj) Pa(j)tri,(j) et(j) Fí(j)li(j)o,(j.) (,) et(j) Spi(j)rí(ji)tu(jk)i(k) San(jk)cto.(j.) *(:) Sic(jh)ut(hj) e(j)rat(j) in(j) prin(j)cí(j)pi(j)o,(j.) (,) et(ji) nunc,(jk) et(k) sem(jk)per,(j.) (:) et(jh) in(hj) saé(j)cu(j)la(j) sae(j)cu(jji)ló(gh)rum.(ji) A(h)men.(g.) <i>vel</i>(::) <eu>E(j) u(jji) o(gh) u(ji) a(h) e.</eu>(ghd___/ffg.) (::)]]
  },
  versus_minor = {
    id = 20918,
    page = "Antiphonale monasticum I, 2005, p. 532 (vers des heures mineures)",
    gabc = [[(c3) Ve(h)ni,(h) Dó(h)mi(h)ne,(h) et(h) no(h)li(h) tar(h)dá(h)(fr)re.(f) (::)]]
  }
}
gabc_tones.FIXED = FIXED
local parse_verse
parse_verse = function(text)
  local syls = latin.syllables(text)
  local flex_at = nil
  local med_at = nil
  for i, s in ipairs(syls) do
    if s.mark == "†" then
      flex_at = i
    end
    if s.mark == "*" then
      med_at = i
    end
  end
  local syllables = { }
  for _index_0 = 1, #syls do
    local s = syls[_index_0]
    syllables[#syllables + 1] = {
      text = s.text .. (s.mark or "") .. s.tail,
      accent = s.accent or s.implicit
    }
  end
  return {
    syllables = syllables,
    flex_at = flex_at,
    med_at = med_at,
    syls = syls
  }
end
gabc_tones.parse_verse = parse_verse
local in_cadence
in_cadence = function(syls, i, a)
  return a ~= nil and (i > a or syls[i].role == "prep" or syls[i].role == "accent")
end
local note_of
note_of = function(tok, i, a, syls, last_i)
  if tok.open and not tok.accent and i ~= last_i and in_cadence(syls, i, a) and syls[i].role ~= "prep" then
    return tok.notes
  end
  return (tok.notes:gsub("r", ""))
end
local accent_anchor
accent_anchor = function(syls, tokens, first_i, last_i)
  local acc_tok = nil
  for t = #tokens, 1, -1 do
    if tokens[t].accent then
      acc_tok = t
      break
    end
  end
  local anchor = nil
  for i = last_i, first_i, -1 do
    if syls[i].role == "accent" then
      anchor = i
      break
    end
  end
  return acc_tok, anchor
end
local place_tail
place_tail = function(syls, tokens, first_i, last_i)
  local best_k = math.min(#tokens, last_i - first_i + 1)
  for j = 0, best_k - 1 do
    syls[last_i - j].notes = note_of(tokens[#tokens - j], last_i - j, nil, syls, last_i)
  end
end
local place_after_accent
place_after_accent = function(syls, tokens, acc_tok, anchor, last_i)
  local t, i = #tokens, last_i
  while t > acc_tok and i > anchor do
    local tok = tokens[t]
    syls[i].notes = note_of(tok, i, anchor, syls, last_i)
    if tok.open and not tok.accent then
      while (i - anchor - 1) > (t - acc_tok - 1) and (i - 1) > anchor do
        i = i - 1
        syls[i].notes = note_of(tok, i, anchor, syls, last_i)
      end
    end
    i = i - 1
    t = t - 1
  end
end
local place_open_segment
place_open_segment = function(syls, tokens, tok, t, i, floor, open_used)
  local seg_tok = t - 1
  while seg_tok >= 1 and not tokens[seg_tok].accent do
    seg_tok = seg_tok - 1
  end
  local closed = tok.notes:gsub("r", "")
  syls[i].notes = closed
  while (i - floor - 1) > (t - seg_tok - 1) and (i - 1) > floor do
    i = i - 1
    syls[i].notes = closed
  end
  if not (open_used) then
    syls[i].notes = tok.notes
    open_used = true
  end
  return i, open_used
end
local place_before_accent
place_before_accent = function(syls, tokens, acc_tok, anchor, first_i, last_i)
  local t, i = acc_tok - 1, anchor - 1
  local open_floor, open_used = nil, false
  if t >= 1 and tokens[t].open and not tokens[t].accent and syls[anchor].accent then
    local has_prev_accent = false
    for x = 1, t - 1 do
      if tokens[x].accent then
        has_prev_accent = true
      end
    end
    if not (has_prev_accent) then
      t = t - 1
    end
  end
  while t >= 1 and i >= first_i do
    local tok = tokens[t]
    local floor = first_i - 1
    for x = i - 1, first_i, -1 do
      if syls[x].role == "accent" then
        floor = x
        break
      end
    end
    if floor ~= open_floor then
      open_floor = floor
      open_used = false
    end
    local consumed = true
    if tok.open and not tok.accent then
      if floor >= first_i then
        i, open_used = place_open_segment(syls, tokens, tok, t, i, floor, open_used)
      elseif syls[i].role == "prep" or (i == anchor - 1 and syls[i].role == "accent") then
        syls[i].notes = note_of(tok, i, anchor, syls, last_i)
        while (i - first_i) > (t - 1) and (i - 1) >= first_i and syls[i - 1].role == "prep" do
          i = i - 1
          syls[i].notes = note_of(tok, i, anchor, syls, last_i)
        end
      else
        consumed = false
      end
    elseif tok.accent then
      while i >= first_i and syls[i].role ~= "accent" do
        i = i - 1
      end
      if i >= first_i then
        syls[i].notes = note_of(tok, i, anchor, syls, last_i)
      end
    else
      local j = i
      while j > floor and syls[j].role ~= "prep" do
        j = j - 1
      end
      if j > floor and syls[j].role == "prep" then
        syls[j].notes = note_of(tok, j, anchor, syls, last_i)
        i = j
      else
        syls[i].notes = note_of(tok, i, anchor, syls, last_i)
      end
    end
    if consumed then
      i = i - 1
    end
    t = t - 1
  end
end
local apply_cadence
apply_cadence = function(syls, tokens, tone, first_i, last_i)
  for i = first_i, last_i do
    syls[i].notes = tone.tenor
  end
  if #tokens == 0 then
    return 
  end
  local acc_tok, anchor = accent_anchor(syls, tokens, first_i, last_i)
  if not (acc_tok and anchor) then
    place_tail(syls, tokens, first_i, last_i)
    return 
  end
  syls[anchor].notes = note_of(tokens[acc_tok], anchor, anchor, syls, last_i)
  place_after_accent(syls, tokens, acc_tok, anchor, last_i)
  return place_before_accent(syls, tokens, acc_tok, anchor, first_i, last_i)
end
local mark_roles
mark_roles = function(syls, tone, med_at)
  local med = tone.med_cad
  local term = tone.term_cad
  local first = { }
  for i = 1, med_at do
    first[#first + 1] = syls[i]
  end
  local second = { }
  for i = med_at + 1, #syls do
    second[#second + 1] = syls[i]
  end
  for _index_0 = 1, #syls do
    local s = syls[_index_0]
    if s.implicit then
      s.accent = false
      s.implicit = false
    end
  end
  latin.add_implicit_accents(first)
  latin.add_implicit_accents(second)
  latin.mark(first, med.accents, med.prep, med.after)
  latin.mark(second, term.accents, term.prep, term.after)
  return syls
end
local style_of
style_of = function(s)
  if s.role == "accent" then
    return "<b>", "</b>"
  end
  if s.role == "prep" then
    return "<i>", "</i>"
  end
  return "", ""
end
local verse_tone
verse_tone = function(tone_name, opts)
  local tone, err = resolve(tone_name)
  if not (tone) then
    return nil, err
  end
  local requested = (tostring(tone_name)):match("^%d+([A-Za-z0-9%*%-]+)$")
  local diff = opts.difference or (requested and tone.terminations[requested] and requested) or tone.final
  if tone.alt and not tone.terminations[diff] and TONES[tone.alt].terminations[diff] then
    tone = TONES[tone.alt]
  end
  return tone, diff
end
local intone_mediant
intone_mediant = function(tone, opts, syls, med_at, intone)
  local solemn = opts.solemn and tone.solemn and not (opts.mediant_alt and tone.mediant_alt)
  local med_source
  if solemn then
    med_source = tone.solemn
  else
    med_source = tone.mediant
  end
  if opts.mediant_alt and tone.mediant_alt then
    med_source = tone.mediant_alt
  end
  local med_notes = parse_notes(med_source)
  local intro = #(parse_notes(tone.intonation))
  local int_source = tone.intonation
  if solemn then
    int_source = med_source
    for i, tk in ipairs(med_notes) do
      if tk.open then
        intro = i - 1
        break
      end
    end
  end
  local med_cad = { }
  for i = intro + 1, #med_notes do
    med_cad[#med_cad + 1] = med_notes[i]
  end
  if intone then
    for i, tk in ipairs(parse_notes(int_source)) do
      if i > intro or i > med_at then
        break
      end
      syls[i].notes = (tk.notes:gsub("r", ""))
    end
  end
  local cad_start
  if intone then
    cad_start = intro + 1
  else
    cad_start = 1
  end
  if cad_start > med_at then
    cad_start = 1
  end
  return apply_cadence(syls, med_cad, tone, cad_start, med_at)
end
local termination_notes
termination_notes = function(tone, diff, tone_name, opts)
  local term = tone.terminations[diff]
  if not (term) then
    return nil, "différence inconnue pour le ton " .. tostring(tostring(tone_name)) .. " : " .. tostring(tostring(diff))
  end
  local term_notes = term.notes
  if opts.euouae then
    local exact = euouae_termination(opts.euouae, tone_name)
    if exact then
      term_notes = exact
    end
  end
  return term_notes
end
local split_tail
split_tail = function(tail)
  local cleaned = tail or ""
  return (cleaned:gsub("%s+", "")), (cleaned:gsub("[^%s]", ""))
end
local final_punctuation
final_punctuation = function(syls)
  local last = syls[#syls]
  local tail = (last.tail or ""):gsub("%-+%s*$", "")
  local trimmed = tail:gsub("%s+$", "")
  local final = trimmed:match("([%p]+)$")
  if final then
    local c = final:sub(-1)
    if c == "," or c == ";" or c == ":" then
      trimmed = trimmed:sub(1, #trimmed - 1) .. "."
    elseif c ~= "." and c ~= "!" and c ~= "?" then
      trimmed = trimmed .. "."
    end
  else
    trimmed = trimmed .. "."
  end
  last.tail = " "
  return trimmed
end
local hiatus_connector
hiatus_connector = function(s, nxt)
  if not (nxt and s.word and s.word == nxt.word and (nxt.index or 0) == (s.index or 0) + 1) then
    return ""
  end
  local cur_chars = latin.chars_of(s.gabc_text or s.text or "")
  local nxt_chars = latin.chars_of(nxt.gabc_text or nxt.text or "")
  if #cur_chars > 0 and #nxt_chars > 0 and latin.is_vowel(cur_chars[#cur_chars]) and latin.is_vowel(nxt_chars[1]) then
    return "-"
  end
  return ""
end
local verse_gabc
verse_gabc = function(syls, tone, med_at, trimmed)
  local out = {
    "(" .. tostring(tone.clef) .. ")"
  }
  for i, s in ipairs(syls) do
    local open, close = style_of(s)
    local punc, space = split_tail(s.tail)
    if i == #syls then
      punc = trimmed
    end
    local connector = hiatus_connector(s, syls[i + 1])
    out[#out + 1] = tostring(open) .. tostring(s.text or "") .. tostring(close) .. tostring(s.mark or "") .. tostring(punc) .. tostring(connector) .. "(" .. tostring(s.notes or tone.tenor) .. ")" .. tostring(space)
    if s.mark == "†" then
      out[#out + 1] = "(,)"
    end
    if s.mark == "*" then
      out[#out + 1] = "(;)"
    end
  end
  if med_at < #syls then
    out[#out + 1] = "(::)"
  else
    out[#out + 1] = "(;)"
  end
  return table.concat(out)
end
local psalm_verse
psalm_verse = function(text, tone_name, opts)
  if not (opts) then
    opts = { }
  end
  local tone, diff = verse_tone(tone_name, opts)
  if not (tone) then
    return nil, diff
  end
  local intone = opts.intone
  if intone == nil then
    intone = true
  end
  local parsed = parse_verse(text)
  local syls = parsed.syls
  if not (#syls > 0) then
    return nil, "verset vide"
  end
  local med_at = parsed.med_at or #syls
  if med_at == 0 then
    med_at = #syls
  end
  mark_roles(syls, tone, med_at)
  intone_mediant(tone, opts, syls, med_at, intone)
  local term_notes, err = termination_notes(tone, diff, tone_name, opts)
  if not (term_notes) then
    return nil, err
  end
  if med_at < #syls then
    apply_cadence(syls, parse_notes(term_notes), tone, med_at + 1, #syls)
  end
  local trimmed = final_punctuation(syls)
  return verse_gabc(syls, tone, med_at, trimmed)
end
gabc_tones.psalm_verse = psalm_verse
local pointed_text
pointed_text = function(text, tone_name, opts)
  local tone, err = resolve(tone_name)
  if not (tone) then
    return nil, err
  end
  if not (opts) then
    opts = { }
  end
  local syls = latin.syllables(text)
  local parsed = parse_verse(text)
  local med_at = parsed.med_at or #syls
  if med_at == 0 then
    med_at = #syls
  end
  mark_roles(syls, tone, med_at)
  return latin.segments(syls)
end
gabc_tones.pointed_text = pointed_text
local incipit_ending
incipit_ending = function(text)
  local s = (tostring(text or "")):lower()
  if (s:match("laus%s+tibi")) or (s:match("rex%s+eterne%s+glorie")) then
    return "laus"
  end
  if s:match("allel") then
    return "alleluia"
  end
  return nil
end
local incipit_variant
incipit_variant = function(gabc, ending)
  if not (gabc and (ending == "alleluia" or ending == "laus")) then
    return nil
  end
  local s = tostring(gabc)
  s = s:gsub("<alt>.-</alt>", "")
  s = s:gsub("<i>Or :</i>%s*%(%)", "")
  s = s:gsub("<i>Or :</i>", "")
  local a_start = s:find("Al%(")
  local l_start = s:find("Laus%(")
  if not (a_start and l_start and a_start < l_start) then
    return nil
  end
  if ending == "alleluia" then
    s = s:sub(1, l_start - 1)
  else
    s = s:sub(1, a_start - 1) .. s:sub(l_start)
  end
  return (s:gsub("%s+$", ""))
end
gabc_tones.incipit_ending = incipit_ending
gabc_tones.incipit_variant = incipit_variant
local fixed
fixed = function(key, opts)
  local entry = FIXED[key]
  if not (entry) then
    return nil, "formule inconnue : " .. tostring(tostring(key))
  end
  local gabc = entry.gabc
  if opts and opts.ending then
    gabc = incipit_variant(gabc, opts.ending)
    if not (gabc) then
      return nil, "variante d'Incipit indisponible : " .. tostring(tostring(opts.ending))
    end
  end
  return gabc, entry.id, entry.page
end
gabc_tones.fixed = fixed
local indication_of
indication_of = function(gabc)
  local source = tostring(gabc or "")
  local header = (source:match("^(.-)%%")) or source
  for line in header:gmatch("[^\n]+") do
    local _continue_0 = false
    repeat
      do
        local commentary = line:match("^%s*[Cc]ommentary%s*:%s*(.-)%s*$")
        if not (commentary) then
          _continue_0 = true
          break
        end
        local code = commentary:match("%f[%w][HhWw]%s*%d+")
        if not (code) then
          _continue_0 = true
          break
        end
        return (code:gsub("%s", "")):upper()
      end
      _continue_0 = true
    until true
    if not _continue_0 then
      break
    end
  end
end
gabc_tones.indication_of = indication_of
local VERSICLES = {
  festivus = {
    clef = "c3",
    tenor = "h",
    final = "g_'hvGF'Efgf."
  },
  simplex = {
    clef = "c3",
    tenor = "h",
    final = "f."
  },
  funebris = {
    clef = "c4",
    tenor = "h",
    final = "g."
  },
  solemnis = {
    clef = "c3",
    tenor = "h",
    final = "hiH'G/hih./ghG'FE'/fggf."
  }
}
local last_accent_index
last_accent_index = function(syls)
  local n = #syls
  if n < 2 then
    return nil
  end
  local penult = n - 1
  if syls[penult].accent then
    return penult
  end
  if n >= 3 and syls[n - 2].accent then
    return n - 2
  end
  return penult
end
local trim
trim = function(s)
  local t = tostring(s or "")
  t = t:gsub("^%s+", "")
  t = t:gsub("%s+$", "")
  return t
end
local alleluia_word
alleluia_word = function(word)
  local base = tostring(word or ""):gsub("[%p]+$", "")
  base = base:lower()
  return base == "allelúja" or base == "allelúia"
end
local solemnis_split
solemnis_split = function(text)
  local s = tostring(text or "")
  local bar = s:find(" | ", 1, true)
  if bar then
    local left = s:sub(1, bar - 1)
    local right = s:sub(bar + 3)
    left = left:gsub("|", "")
    right = right:gsub("|", "")
    return trim(left), trim(right)
  end
  local trimmed = trim(s)
  local word = trimmed:match("([^%s]+)$")
  if not (word) then
    return nil
  end
  if not (alleluia_word(word)) then
    return nil
  end
  local start = #trimmed - #word + 1
  local left = trimmed:sub(1, start - 1)
  return trim(left), word
end
local solemnis_member
solemnis_member = function(text)
  local parsed = parse_verse(text)
  local syls = parsed.syls
  if not (#syls > 0) then
    return nil, "membre vide"
  end
  if not (#syls >= 2) then
    return nil, "membre de moins de deux syllabes"
  end
  for _index_0 = 1, #syls do
    local s = syls[_index_0]
    s.role = nil
    s.mark = nil
  end
  latin.add_implicit_accents(syls)
  return syls
end
local solemnis_syllables_gabc
solemnis_syllables_gabc = function(syls, trimmed)
  local out = { }
  for i, s in ipairs(syls) do
    local open, close = style_of(s)
    local punc, space = split_tail(s.tail)
    if trimmed and i == #syls then
      punc = trimmed
    end
    local connector = hiatus_connector(s, syls[i + 1])
    out[#out + 1] = tostring(open) .. tostring(s.text or "") .. tostring(close) .. tostring(s.mark or "") .. tostring(punc) .. tostring(connector) .. "(" .. tostring(s.notes) .. ")" .. tostring(space)
  end
  return table.concat(out)
end
local versicle_solemnis
versicle_solemnis = function(text, tone)
  local left_text, right_text = solemnis_split(text)
  if not (left_text) then
    return nil, "césure absente"
  end
  if left_text == "" or right_text == "" then
    return nil, "membre vide"
  end
  local left_syls, err = solemnis_member(left_text)
  if not (left_syls) then
    return nil, err
  end
  local right_syls
  right_syls, err = solemnis_member(right_text)
  if not (right_syls) then
    return nil, err
  end
  local n1 = #left_syls
  for i = 1, n1 do
    left_syls[i].notes = "h"
  end
  local acc1 = last_accent_index(left_syls)
  if acc1 then
    left_syls[acc1].notes = "hi"
  end
  left_syls[n1].notes = "h_'"
  local n2 = #right_syls
  local acc2 = last_accent_index(right_syls)
  right_syls[acc2].notes = "f_h"
  for i = acc2 + 1, n2 - 1 do
    right_syls[i].notes = "h"
  end
  right_syls[n2].notes = tone.final
  local before = acc2 - 1
  if right_text:match("%s") == nil and alleluia_word(right_text) then
    for i = 1, before - 1 do
      right_syls[i].notes = "h"
    end
    if before >= 1 then
      right_syls[before].notes = "fe"
    end
  elseif before == 1 then
    right_syls[1].notes = "fe"
  elseif before >= 2 then
    for i = 1, before - 2 do
      right_syls[i].notes = "h"
    end
    right_syls[before - 1].notes = "f'"
    right_syls[before].notes = "e"
  end
  local trimmed = final_punctuation(right_syls)
  local left_gabc = solemnis_syllables_gabc(left_syls, nil)
  left_gabc = left_gabc:gsub("%s+$", "")
  local right_gabc = solemnis_syllables_gabc(right_syls, trimmed)
  return "(" .. tostring(tone.clef) .. ")" .. tostring(left_gabc) .. " (,) " .. tostring(right_gabc) .. "(::)"
end
local versicle
versicle = function(text, kind)
  local tone = VERSICLES[kind]
  if not (tone) then
    return nil, "type de versicule inconnu : " .. tostring(tostring(kind))
  end
  if kind == "solemnis" then
    return versicle_solemnis(text, tone)
  end
  local parsed = parse_verse(text)
  local syls = parsed.syls
  if not (#syls > 0) then
    return nil, "versicule vide"
  end
  for _index_0 = 1, #syls do
    local s = syls[_index_0]
    s.role = nil
    s.mark = nil
  end
  latin.add_implicit_accents(syls)
  if kind == "festivus" then
    for i = 1, #syls - 1 do
      syls[i].notes = "h"
    end
    syls[#syls].notes = tone.final
  elseif kind == "simplex" then
    local acc = last_accent_index(syls)
    if not (acc) then
      syls[1].notes = tone.final
    else
      for i = 1, acc do
        syls[i].notes = "h"
      end
      for i = acc + 1, #syls - 1 do
        syls[i].notes = "f"
      end
      syls[#syls].notes = "f."
    end
  elseif kind == "funebris" then
    local acc = last_accent_index(syls)
    if not (acc) then
      syls[1].notes = tone.final
    else
      for i = 1, acc - 1 do
        syls[i].notes = "h"
      end
      if acc - 2 >= 1 then
        syls[acc - 2].notes = "i'"
      end
      if acc == #syls - 1 then
        syls[acc].notes = "g."
        syls[#syls].notes = "g."
      else
        syls[acc].notes = "g'"
        syls[acc + 1].notes = "g"
        syls[#syls].notes = "g."
      end
    end
  end
  local trimmed = final_punctuation(syls)
  return verse_gabc(syls, tone, 0, trimmed)
end
gabc_tones.versicle = versicle
return gabc_tones
