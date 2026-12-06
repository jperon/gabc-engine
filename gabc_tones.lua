local gabc_tones = { }
local TONES = {
  ["1D"] = {
    id = 18352,
    page = "LU p. 113 (Tonus I) ; GregoBase 18352",
    clef = "c4",
    tenor = "h",
    intonation = {
      "f",
      "gh"
    },
    flex = "gr",
    mediant = {
      "h",
      "g",
      "hr",
      "h"
    },
    termination = {
      "g",
      "f hr",
      "hg",
      "d"
    },
    final = "d"
  },
  ["4E"] = {
    id = 18357,
    page = "LU p. 115 (Tonus IV) ; GregoBase 18357",
    clef = "c4",
    tenor = "h",
    intonation = {
      "h",
      "gh"
    },
    flex = "gr",
    mediant = {
      "g",
      "h",
      "i hr",
      "h"
    },
    termination = {
      "h",
      "ih gr",
      "gf",
      "e"
    },
    final = "e"
  },
  ["8G"] = {
    id = 18362,
    page = "LU p. 117 (Tonus VIII) ; GregoBase 18362",
    clef = "c4",
    tenor = "j",
    intonation = {
      "g",
      "h"
    },
    flex = "hr",
    mediant = {
      "j",
      "j",
      "k jr",
      "j"
    },
    termination = {
      "i",
      "j",
      "h gr",
      "g"
    },
    final = "g"
  }
}
gabc_tones.TONES = TONES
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
local accented
accented = function(word)
  if word:find("[áéíóúýǽ]") then
    return true
  end
  if word:find("́", 1, true) then
    return true
  end
  return false
end
local parse_verse
parse_verse = function(text)
  local t = tostring(text or "")
  t = t:gsub("^/:[^%s]+%s*", "")
  t = t:gsub("/:%b():%s*", "")
  local syllables = { }
  local flex_at = nil
  local med_at = nil
  for word in t:gmatch("%S+") do
    if word == "†" then
      flex_at = #syllables
    elseif word == "*" then
      med_at = #syllables
    else
      syllables[#syllables + 1] = {
        text = word,
        accent = accented(word)
      }
    end
  end
  return {
    syllables = syllables,
    flex_at = flex_at,
    med_at = med_at
  }
end
gabc_tones.parse_verse = parse_verse
local note_for
note_for = function(syllable, notes)
  return tostring(syllable.text) .. "(" .. tostring(notes) .. ")"
end
local psalm_verse
psalm_verse = function(text, tone_name, opts)
  local tone = TONES[tone_name]
  if not (tone) then
    return nil, "ton inconnu : " .. tostring(tostring(tone_name))
  end
  if not (opts) then
    opts = { }
  end
  local intone = opts.intone
  if intone == nil then
    intone = true
  end
  local parsed = parse_verse(text)
  local syllables = parsed.syllables
  if not (#syllables > 0) then
    return nil, "verset vide"
  end
  local med_at = parsed.med_at or #syllables
  local first = { }
  for i = 1, med_at do
    first[#first + 1] = syllables[i]
  end
  local second = { }
  for i = med_at + 1, #syllables do
    second[#second + 1] = syllables[i]
  end
  local out = {
    "(" .. tostring(tone.clef) .. ")"
  }
  local med_start = med_at - 3
  for i = 1, #first do
    local s = first[i]
    local notes = tone.tenor
    if intone and i <= #tone.intonation then
      notes = tone.intonation[i]
    end
    if parsed.flex_at and i == parsed.flex_at then
      notes = tone.flex
    end
    if i >= med_start and i <= med_at then
      notes = tone.mediant[i - med_start + 1]
    end
    out[#out + 1] = note_for(s, notes)
    if parsed.flex_at and i == parsed.flex_at then
      out[#out + 1] = "(,)"
    end
  end
  out[#out + 1] = "(;)"
  local last_accent = 0
  for i, s in ipairs(second) do
    if s.accent then
      last_accent = i
    end
  end
  if last_accent == 0 then
    last_accent = #second
  end
  local term_start = last_accent - 2
  for i, s in ipairs(second) do
    local notes = tone.tenor
    if i >= term_start and i <= last_accent then
      notes = tone.termination[i - term_start + 1]
      if i == last_accent and i == #second then
        notes = notes .. (" " .. tone.final)
      end
    elseif i > last_accent then
      notes = tone.final
    end
    out[#out + 1] = note_for(s, notes)
  end
  out[#out + 1] = "(::)"
  return table.concat(out, " ", 1, #out)
end
gabc_tones.psalm_verse = psalm_verse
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
