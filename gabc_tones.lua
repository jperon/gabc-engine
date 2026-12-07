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
        source = "jgabc 1.D ; GregoBase 18352 alt d ; LU p. 113"
      },
      ["D-"] = {
        notes = "hr g f 'g gr gvFED.",
        source = "jgabc 1.D- ; GregoBase 18352 alt d"
      },
      D2 = {
        notes = "hr g f gr 'gf d.",
        source = "jgabc 1.D2 ; GregoBase 18352 alt d2 ; LU p. 113"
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
        notes = "hr g f 'g gr g.",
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
    terminations = {
      d = {
        notes = "hr g 'e fr f.",
        source = "jgabc 2.termination ; GregoBase 18353 alt d ; LU p. 114"
      },
      ["--monasticus"] = {
        notes = "hr g er 'ef f.",
        source = "jgabc g_tones['2. monasticus'] (l. 121–125) ; GregoBase 18354/18355 Tonus II*"
      }
    }
  },
  ["3"] = {
    id = 18356,
    mode = 3,
    page = "LU p. 114 (Tonus III)",
    source = "jgabc psalmtone.js g_tones['3.'] (l. 126–135) ; GregoBase 18356 ; LU p. 114",
    clef = "c3",
    tenor = "i",
    flex = "hr",
    intonation = "g hi",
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
    final = "b",
    terminations = {
      b = {
        notes = "jr h 'j jr i.",
        source = "jgabc 3.b ; GregoBase 18356 alt b ; LU p. 114"
      },
      a = {
        notes = "jr h 'j jr ih..",
        source = "jgabc 3.a ; GregoBase 18356 alt a ; LU p. 114"
      },
      a2 = {
        notes = "jr ji hi 'h gr gh..",
        source = "jgabc 3.a2 ; GregoBase 18356 alt a2 ; LU p. 114"
      },
      g = {
        notes = "jr ji hi 'h gr g.",
        source = "jgabc 3.g ; GregoBase 18356 alt g"
      },
      g2 = {
        notes = "jr h j i 'h gr g.",
        source = "jgabc 3.g2 ; GregoBase 18356 alt g2"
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
    terminations = {
      E = {
        notes = "hr g h ih gr 'gf e.",
        source = "jgabc 4.E ; GregoBase 18357 alt e ; LU p. 115"
      },
      g = {
        notes = "hr 'h gr g.",
        source = "jgabc 4.g ; GregoBase 18357 alt g ; LU p. 115"
      },
      ["--alt"] = {
        notes = "ir h i j 'h fr f.",
        source = "jgabc g_tones['4. alt'] (l. 161–168) ; LU p. 115, « Another position of the same tone »"
      },
      ["--alt-A*"] = {
        notes = "ir h i j 'h fr fg..",
        source = "jgabc 4.alt A* ; LU p. 115"
      },
      ["--alt-c"] = {
        notes = "ir 'i hr h.",
        source = "jgabc 4.alt c ; LU p. 115"
      },
      ["--alt-d"] = {
        notes = "ir h i j 'h ir i.",
        source = "jgabc 4.alt d ; LU p. 115"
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
    mediant = "f gh hr 'ixi hr 'g hr h.",
    mediant_alt = "f gh hr g 'h fr f.",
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
    mediant = "hg hi ir 'k jr 'i jr j.",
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
        source = "jgabc 8.G* ; GregoBase 18362 alt g2 ; LU p. 117"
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
    page = "LU p. 124 (Tones for the Prayers)",
    source = "jgabc psalmtone.js g_tones['in dir. romanus'] (l. 227–230) ; LU p. 124",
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
        notes = "hr 'h fr f.",
        source = "jgabc in dir. romanus ; LU p. 124"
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
local EXTRA_DIFFERENCES = {
  ["1"] = {
    c = {
      notes = "c 'd d c.",
      source = "LU p. 113 ; GregoBase 18352 ; finale c sur 22 antiennes (ex. 5210) ; jgabc g_tones['1.'] ; cadence mesurée"
    },
    e = {
      notes = "d 'f g e.",
      source = "LU p. 113 ; GregoBase 18352 ; finale e sur 14 antiennes (ex. 5271) ; jgabc g_tones['1.'] ; cadence mesurée"
    },
    h = {
      notes = "c 'd i h.",
      source = "LU p. 113 ; GregoBase 18352 ; finale h sur 70 antiennes (ex. 4590) ; jgabc g_tones['1.'] ; cadence mesurée"
    }
  },
  ["2"] = {
    e = {
      notes = "f 'h g e.",
      source = "LU p. 114 ; GregoBase 18353 ; finale e sur 10 antiennes (ex. 5150) ; jgabc g_tones['2.'] ; cadence mesurée"
    },
    f = {
      notes = "f 'h f f.",
      source = "LU p. 114 ; GregoBase 18353 ; finale f sur 489 antiennes (ex. 1980) ; jgabc g_tones['2.'] ; cadence mesurée"
    },
    h = {
      notes = "h 'h g h.",
      source = "LU p. 114 ; GregoBase 18353 ; finale h sur 44 antiennes (ex. 1905) ; jgabc g_tones['2.'] ; cadence mesurée"
    }
  },
  ["3"] = {
    c = {
      notes = "c 'e e c.",
      source = "LU p. 114 ; GregoBase 18356 ; finale c sur 13 antiennes (ex. 7370) ; jgabc g_tones['3.'] ; cadence mesurée"
    },
    e = {
      notes = "g 'f e e.",
      source = "LU p. 114 ; GregoBase 18356 ; finale e sur 343 antiennes (ex. 1875) ; jgabc g_tones['3.'] ; cadence mesurée"
    },
    h = {
      notes = "c 'g g h.",
      source = "LU p. 114 ; GregoBase 18356 ; finale h sur 12 antiennes (ex. 5131) ; jgabc g_tones['3.'] ; cadence mesurée"
    },
    j = {
      notes = "c 'g j j.",
      source = "LU p. 114 ; GregoBase 18356 ; finale j sur 25 antiennes (ex. 5225) ; jgabc g_tones['3.'] ; cadence mesurée"
    }
  },
  ["4"] = {
    f = {
      notes = "f 'h f f.",
      source = "LU p. 115 ; GregoBase 18357 ; finale f sur 214 antiennes (ex. 1957) ; jgabc g_tones['4.'] ; cadence mesurée"
    },
    h = {
      notes = "e 'f h h.",
      source = "LU p. 115 ; GregoBase 18357 ; finale h sur 19 antiennes (ex. 4831) ; jgabc g_tones['4.'] ; cadence mesurée"
    },
    i = {
      notes = "e 'f i i.",
      source = "LU p. 115 ; GregoBase 18357 ; finale i sur 34 antiennes (ex. 5018) ; jgabc g_tones['4.'] ; cadence mesurée"
    }
  },
  ["5"] = {
    d = {
      notes = "f 'f d d.",
      source = "LU p. 115 ; GregoBase 18359 ; finale d sur 204 antiennes (ex. 1946) ; jgabc g_tones['5.'] ; cadence mesurée"
    },
    f = {
      notes = "h 'G g f.",
      source = "LU p. 115 ; GregoBase 18359 ; finale f sur 25 antiennes (ex. 9329) ; jgabc g_tones['5.'] ; cadence mesurée"
    },
    h = {
      notes = "e 'c d h.",
      source = "LU p. 115 ; GregoBase 18359 ; finale h sur 18 antiennes (ex. 6544) ; jgabc g_tones['5.'] ; cadence mesurée"
    }
  },
  ["6"] = {
    h = {
      notes = "f 'e g h.",
      source = "LU p. 116 ; GregoBase 18360 ; finale h sur 13 antiennes (ex. 6108) ; jgabc g_tones['6.'] ; cadence mesurée"
    }
  },
  ["7"] = {
    e = {
      notes = "g 'f e e.",
      source = "LU p. 116 ; GregoBase 18361 ; finale e sur 656 antiennes (ex. 173) ; jgabc g_tones['7.'] ; cadence mesurée"
    },
    f = {
      notes = "d 'g f f.",
      source = "LU p. 116 ; GregoBase 18361 ; finale f sur 19 antiennes (ex. 12009) ; jgabc g_tones['7.'] ; cadence mesurée"
    },
    g = {
      notes = "c 'e e g.",
      source = "LU p. 116 ; GregoBase 18361 ; finale g sur 28 antiennes (ex. 5325) ; jgabc g_tones['7.'] ; cadence mesurée"
    },
    h = {
      notes = "c 'e g h.",
      source = "LU p. 116 ; GregoBase 18361 ; finale h sur 16 antiennes (ex. 5800) ; jgabc g_tones['7.'] ; cadence mesurée"
    },
    i = {
      notes = "g 'h i i.",
      source = "LU p. 116 ; GregoBase 18361 ; finale i sur 49 antiennes (ex. 5203) ; jgabc g_tones['7.'] ; cadence mesurée"
    }
  },
  ["8"] = {
    a = {
      notes = "g 'i a a.",
      source = "LU p. 117 ; GregoBase 18362 ; finale a sur 13 antiennes (ex. 20063) ; jgabc g_tones['8.'] ; cadence mesurée"
    },
    f = {
      notes = "c 'e h f.",
      source = "LU p. 117 ; GregoBase 18362 ; finale f sur 50 antiennes (ex. 5014) ; jgabc g_tones['8.'] ; cadence mesurée"
    },
    h = {
      notes = "c 'g j h.",
      source = "LU p. 117 ; GregoBase 18362 ; finale h sur 45 antiennes (ex. 5161) ; jgabc g_tones['8.'] ; cadence mesurée"
    }
  }
}
for mode, diffs in pairs(EXTRA_DIFFERENCES) do
  for diff, entry in pairs(diffs) do
    if not (TONES[mode].terminations[diff]) then
      TONES[mode].terminations[diff] = entry
    end
  end
end
local ALIASES = {
  ["1D"] = "1",
  ["2f"] = "2",
  ["3a"] = "3",
  ["4E"] = "4",
  ["5a"] = "5",
  ["6f"] = "6",
  ["7a"] = "7",
  ["8G"] = "8",
  ["8e"] = "8",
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
  if key:match("^%d[a-z]$") then
    key = key:match("^(%d)" or key)
  end
  local tone = TONES[key]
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
Laus(h) ti(h)bi(h) Dó(h)mi(h)ne(h'_) Rex(h) ae(h)tér(h)nae(i) gló(h')ri(g)ae.(g.) (::)]]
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
local apply_cadence
apply_cadence = function(syls, tokens, tone, first_i, last_i, drop)
  local cad = { }
  for i = 1, #tokens do
    if i > (drop or 0) then
      cad[#cad + 1] = tokens[i]
    end
  end
  if #cad == 0 then
    for i = first_i, last_i do
      syls[i].notes = tone.tenor
    end
    return 
  end
  local best_k = math.min(#cad, last_i - first_i + 1)
  for i = first_i, last_i do
    syls[i].notes = tone.tenor
  end
  for j = 0, best_k - 1 do
    syls[last_i - j].notes = cad[#cad - j].notes
  end
end
local psalm_verse
psalm_verse = function(text, tone_name, opts)
  local tone, err = resolve(tone_name)
  if not (tone) then
    return nil, err
  end
  if not (opts) then
    opts = { }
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
  local med_source
  if opts.solemn and tone.solemn then
    med_source = tone.solemn
  else
    med_source = tone.mediant
  end
  if opts.mediant_alt and tone.mediant_alt then
    med_source = tone.mediant_alt
  end
  local med_notes = parse_notes(med_source)
  local intro = #(parse_notes(tone.intonation))
  local med_cad = { }
  for i = intro + 1, #med_notes do
    med_cad[#med_cad + 1] = med_notes[i]
  end
  if intone then
    for i, tk in ipairs(parse_notes(tone.intonation)) do
      if i > med_at then
        break
      end
      syls[i].notes = tk.notes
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
  apply_cadence(syls, med_cad, tone, cad_start, med_at, 0)
  local requested = (tostring(tone_name)):match("^%d+([A-Za-z%*]+)$")
  local diff = opts.difference or (requested and tone.terminations[requested] and requested) or tone.final
  local term = tone.terminations[diff]
  if not (term) then
    return nil, "différence inconnue pour le ton " .. tostring(tostring(tone_name)) .. " : " .. tostring(tostring(diff))
  end
  if med_at < #syls then
    apply_cadence(syls, parse_notes(term.notes), tone, med_at + 1, #syls, 0)
  end
  local out = {
    "(" .. tostring(tone.clef) .. ")"
  }
  for i, s in ipairs(syls) do
    out[#out + 1] = tostring(s.text or "") .. tostring(s.mark or "") .. "(" .. tostring(s.notes or tone.tenor) .. ")" .. tostring(s.tail or "")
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
  return latin.segments(syls)
end
gabc_tones.pointed_text = pointed_text
local fixed
fixed = function(key)
  local entry = FIXED[key]
  if not (entry) then
    return nil, "formule inconnue : " .. tostring(tostring(key))
  end
  return entry.gabc, entry.id, entry.page
end
gabc_tones.fixed = fixed
return gabc_tones
