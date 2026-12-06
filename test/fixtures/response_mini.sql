-- Miniature de la base v1 + extension répons, construite à partir de
-- lignes réelles : GABC de chants_principal (ids 18119, 13127, 3102,
-- 11818, 15726, 7667), versions et proofread de chants, découpes de
-- src/segments.coffee, textes DO réels (Psalterium/Special/Prima Special,
-- Minor Special) et verset propre de Noël documenté dans le README.
-- Générée par tmp/gen_fixture.cjs (non commité), jamais depuis un réseau.

PRAGMA foreign_keys=OFF;
CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT);
INSERT INTO meta VALUES ('schema_version','1'), ('do_label','fixture-response'), ('do_commit','real rows'), ('build_date','2026-12-06'), ('snapshot_sha256','0000000000000000000000000000000000000000000000000000000000000000');
CREATE TABLE chants (id INTEGER PRIMARY KEY, version TEXT, mode TEXT, proofread INTEGER NOT NULL, gabc TEXT NOT NULL);
CREATE TABLE texts (key TEXT PRIMARY KEY, genre TEXT NOT NULL);
CREATE TABLE matches (key TEXT NOT NULL, chant_id INTEGER NOT NULL, PRIMARY KEY(key, chant_id));
CREATE TABLE segments (chant_id INTEGER NOT NULL, idx INTEGER NOT NULL, kind TEXT NOT NULL, key TEXT NOT NULL, gabc TEXT NOT NULL, PRIMARY KEY(chant_id, idx));
CREATE TABLE segment_texts (key TEXT PRIMARY KEY, genre TEXT NOT NULL, text TEXT NOT NULL);
CREATE TABLE segment_matches (key TEXT NOT NULL, chant_id INTEGER NOT NULL, idx INTEGER NOT NULL, PRIMARY KEY(key, chant_id, idx));
CREATE TABLE response_parts (key TEXT NOT NULL, ord INTEGER NOT NULL, kind TEXT NOT NULL, part_key TEXT NOT NULL, text TEXT NOT NULL, PRIMARY KEY(key, ord));

INSERT INTO texts VALUES ('26719c522b0a70fd', 'responsorium');

INSERT INTO texts VALUES ('4666c6df973e9ace', 'responsorium');

INSERT INTO texts VALUES ('10f0f2891fca6f9a', 'responsorium');


INSERT INTO chants VALUES ('18119', 'Solesmes 2000s', '', '0', 'name:Christe Fili Dei vivi ... Qui natus es;
office-part:Responsorium breve;
book:Antiphonale Romanum I, 2020, p. 70;
transcriber:Musica Sacra;
commentary:Cf. Mt 16, 16;
%%
(c4) CHrís(f)te(f) Fí(f)li(fg) Dé(g)i(gf) ví(g)vi,(gh) (;)Mi(f)se(gh)ré(gvFD)re(fg) nó(g)bis.(f) (::)
<c><sp>V/</sp>.</c> Qui(h) na(ixhi)tus(g) es(g) de(g) Ma(g)rí(h)a(g) Vír(gf)gi(g)ne(gh) (::)
<c><sp>V/</sp>.</c> Gló(h)ri(h)a(h) Pá(ixhi)tri,(h) et(g) Fí(gh)li(g)o,(g) (,) et(g) Spi(g)rí(h)tu(g)i(gf) Sánc(g)to.(gh) (::)');

INSERT INTO segments VALUES ('18119', '0', 'corpus', 'c210f90d378ee662', 'name:Christe Fili Dei vivi ... Qui natus es;
office-part:Responsorium breve;
book:Antiphonale Romanum I, 2020, p. 70;
transcriber:Musica Sacra;
commentary:Cf. Mt 16, 16;
%%
(c4) CHrís(f)te(f) Fí(f)li(fg) Dé(g)i(gf) ví(g)vi,(gh) (;)Mi(f)se(gh)ré(gvFD)re(fg) nó(g)bis.(f) (::)
');

INSERT INTO segment_matches VALUES ('c210f90d378ee662', '18119', '0');

INSERT INTO segments VALUES ('18119', '1', 'versus', 'df6a4b76909c65cc', 'name:Christe Fili Dei vivi ... Qui natus es;
office-part:Responsorium breve;
book:Antiphonale Romanum I, 2020, p. 70;
transcriber:Musica Sacra;
commentary:Cf. Mt 16, 16;
initial-style: 0;
%%
(c4)<c><sp>V/</sp>.</c> Qui(h) na(ixhi)tus(g) es(g) de(g) Ma(g)rí(h)a(g) Vír(gf)gi(g)ne(gh) (::)
');

INSERT INTO segment_matches VALUES ('df6a4b76909c65cc', '18119', '1');

INSERT INTO segments VALUES ('18119', '2', 'gloria', '1f5678cb07ff75ef', 'name:Christe Fili Dei vivi ... Qui natus es;
office-part:Responsorium breve;
book:Antiphonale Romanum I, 2020, p. 70;
transcriber:Musica Sacra;
commentary:Cf. Mt 16, 16;
initial-style: 0;
%%
(c4)<c><sp>V/</sp>.</c> Gló(h)ri(h)a(h) Pá(ixhi)tri,(h) et(g) Fí(gh)li(g)o,(g) (,) et(g) Spi(g)rí(h)tu(g)i(gf) Sánc(g)to.(gh) (::)');

INSERT INTO segment_matches VALUES ('1f5678cb07ff75ef', '18119', '2');

INSERT INTO chants VALUES ('13127', 'Solesmes', '8', '0', 'name:Christe Fili Dei vivi (Tempore Adventus);
office-part:Responsorium breve;
mode:8;
book:Liber antiphonarius, 1960, p. 20;
transcriber:Andrew Hinkley;
%%
(f3) CHri(h)ste(h) Fi(h)li(h) De(h)i(hf) vi(gh)vi,(i.) *(;) Mi(g)se(h)ré(fe)re(fh) no(h)bis.(g.) (::) Chri(h)ste.(h) <v>\P</v> <sp>V/</sp>.(::) Qui(e) ven(fh)tú(h)rus(h) es(h) in(hf) mun(gh)dum.(i.) *(::) Mi(g)se(h)ré(fe)re(fh) no(h)bis.(g.) <sp>V/</sp>.(::) Gló(i)ri(i)a(i) Pa(ij)tri,(j''_) (,) et(j) Fí(i)li(j)o,(g''_) (,) et(h) Spi(h)rí(h)tu(h)i(hf) San(gh)cto.(i.) (::) Chri(h)ste.(h) (::) (h+) (Z)
() <sp>V/</sp>.() <alt>In Festo Immaculatae Conceptionis B. M. V. et per ejus Octavam (non vero in Dominica infra Octavam vel die Octava occurrente) dicitur:</alt> Qui(e) na(fh)tus(h) es(h''_) (,) de(h) Ma(h)rí(h)a(hf) Vír(g'')gi(h)ne.(i.) (::)');

INSERT INTO segments VALUES ('13127', '0', 'corpus', 'c210f90d378ee662', 'name:Christe Fili Dei vivi (Tempore Adventus);
office-part:Responsorium breve;
mode:8;
book:Liber antiphonarius, 1960, p. 20;
transcriber:Andrew Hinkley;
%%
(f3) CHri(h)ste(h) Fi(h)li(h) De(h)i(hf) vi(gh)vi,(i.) *(;) Mi(g)se(h)ré(fe)re(fh) no(h)bis.(g.) (::)');

INSERT INTO segment_matches VALUES ('c210f90d378ee662', '13127', '0');

INSERT INTO segments VALUES ('13127', '1', 'repetitio', '939f660d92b667c5', 'name:Christe Fili Dei vivi (Tempore Adventus);
office-part:Responsorium breve;
mode:8;
book:Liber antiphonarius, 1960, p. 20;
transcriber:Andrew Hinkley;
initial-style: 0;
%%
(f3) Chri(h)ste.(h) <v>\P</v> ');

INSERT INTO segment_matches VALUES ('939f660d92b667c5', '13127', '1');

INSERT INTO segments VALUES ('13127', '2', 'versus', 'cfed0bc100162524', 'name:Christe Fili Dei vivi (Tempore Adventus);
office-part:Responsorium breve;
mode:8;
book:Liber antiphonarius, 1960, p. 20;
transcriber:Andrew Hinkley;
initial-style: 0;
%%
(f3)<sp>V/</sp>.(::) Qui(e) ven(fh)tú(h)rus(h) es(h) in(hf) mun(gh)dum.(i.) *(::)');

INSERT INTO segment_matches VALUES ('cfed0bc100162524', '13127', '2');

INSERT INTO segments VALUES ('13127', '3', 'repetitio', 'd47528ea026d85d0', 'name:Christe Fili Dei vivi (Tempore Adventus);
office-part:Responsorium breve;
mode:8;
book:Liber antiphonarius, 1960, p. 20;
transcriber:Andrew Hinkley;
initial-style: 0;
%%
(f3) Mi(g)se(h)ré(fe)re(fh) no(h)bis.(g.) ');

INSERT INTO segment_matches VALUES ('d47528ea026d85d0', '13127', '3');

INSERT INTO segments VALUES ('13127', '4', 'gloria', '1f5678cb07ff75ef', 'name:Christe Fili Dei vivi (Tempore Adventus);
office-part:Responsorium breve;
mode:8;
book:Liber antiphonarius, 1960, p. 20;
transcriber:Andrew Hinkley;
initial-style: 0;
%%
(f3)<sp>V/</sp>.(::) Gló(i)ri(i)a(i) Pa(ij)tri,(j''_) (,) et(j) Fí(i)li(j)o,(g''_) (,) et(h) Spi(h)rí(h)tu(h)i(hf) San(gh)cto.(i.) (::)');

INSERT INTO segment_matches VALUES ('1f5678cb07ff75ef', '13127', '4');

INSERT INTO segments VALUES ('13127', '5', 'repetitio', '939f660d92b667c5', 'name:Christe Fili Dei vivi (Tempore Adventus);
office-part:Responsorium breve;
mode:8;
book:Liber antiphonarius, 1960, p. 20;
transcriber:Andrew Hinkley;
initial-style: 0;
%%
(f3) Chri(h)ste.(h) (::) (h+) (Z)
() ');

INSERT INTO segment_matches VALUES ('939f660d92b667c5', '13127', '5');

INSERT INTO segments VALUES ('13127', '6', 'versus', 'df6a4b76909c65cc', 'name:Christe Fili Dei vivi (Tempore Adventus);
office-part:Responsorium breve;
mode:8;
book:Liber antiphonarius, 1960, p. 20;
transcriber:Andrew Hinkley;
initial-style: 0;
%%
(f3)<sp>V/</sp>.() <alt>In Festo Immaculatae Conceptionis B. M. V. et per ejus Octavam (non vero in Dominica infra Octavam vel die Octava occurrente) dicitur:</alt> Qui(e) na(fh)tus(h) es(h''_) (,) de(h) Ma(h)rí(h)a(hf) Vír(g'')gi(h)ne.(i.) (::)');

INSERT INTO segment_matches VALUES ('df6a4b76909c65cc', '13127', '6');

INSERT INTO chants VALUES ('3102', 'Solesmes 1961', '6', '0', 'name:Christe Fili Dei vivi;
office-part:Responsorium breve;
mode:6;
book:The Liber Usualis, 1961, p. 229 & Liber antiphonarius, 1960, p. 19;
transcriber:Andrew Hinkley;
%%
(c4) CHri(f)ste(f) Fi(f)li(f) De(g'')i(f) vi(g_[uh:l]h)vi,(hg..) *(;) Mi(f)se(gh)ré(gv_[oh:h]FD)re(fg) no(g.)bis.(f.) (::) 
Chri(f)ste.(f) <v>\P</v> (::) 
<sp>V/</sp>. Qui(h) se(ixhi)des(g''_[oh:h]) (,) ad(g) déx(h)te(g'')ram(f) Pa(g_[uh:l]h)tris.(hg..) *(::) Mi(f)se(gh)ré(gv_[oh:h]FD)re(fg) no(g.)bis.(f.) (::) 
<sp>V/</sp>. Gló(h)ri(h)a(h) Pa(ixhi)tri,(h''_) (,) et(h) Fí(gh)li(g)o,(g''_[oh:h]) (,) et(g) Spi(g)ri(h'')tu(g)i(f'') San(g)cto.(gh..) (::) Chri(f)ste.(f) (::) (f+) (Z-) 

<sp>V/</sp>. Ex(f)súr(f)ge(f) Chri(f)ste,(f) ád(f)ju(f)va(f) nos.(e''_[oh:h]//fvED''Cded.) (::) (Z-) 
<sp>R/</sp>. Et(f) lí(f)be(f)ra(f) nos(f) pro(f)pter(f) no(f)men(f) tu(f)um.(e''_[oh:h]//fvED''Cded.) (::)');

INSERT INTO segments VALUES ('3102', '0', 'corpus', 'c210f90d378ee662', 'name:Christe Fili Dei vivi;
office-part:Responsorium breve;
mode:6;
book:The Liber Usualis, 1961, p. 229 & Liber antiphonarius, 1960, p. 19;
transcriber:Andrew Hinkley;
%%
(c4) CHri(f)ste(f) Fi(f)li(f) De(g'')i(f) vi(g_[uh:l]h)vi,(hg..) *(;) Mi(f)se(gh)ré(gv_[oh:h]FD)re(fg) no(g.)bis.(f.) (::)');

INSERT INTO segment_matches VALUES ('c210f90d378ee662', '3102', '0');

INSERT INTO segments VALUES ('3102', '1', 'repetitio', '939f660d92b667c5', 'name:Christe Fili Dei vivi;
office-part:Responsorium breve;
mode:6;
book:The Liber Usualis, 1961, p. 229 & Liber antiphonarius, 1960, p. 19;
transcriber:Andrew Hinkley;
initial-style: 0;
%%
(c4) 
Chri(f)ste.(f) <v>\P</v> (::) 
');

INSERT INTO segment_matches VALUES ('939f660d92b667c5', '3102', '1');

INSERT INTO segments VALUES ('3102', '2', 'versus', '8caf34d3a5e6347c', 'name:Christe Fili Dei vivi;
office-part:Responsorium breve;
mode:6;
book:The Liber Usualis, 1961, p. 229 & Liber antiphonarius, 1960, p. 19;
transcriber:Andrew Hinkley;
initial-style: 0;
%%
(c4)<sp>V/</sp>. Qui(h) se(ixhi)des(g''_[oh:h]) (,) ad(g) déx(h)te(g'')ram(f) Pa(g_[uh:l]h)tris.(hg..) *(::)');

INSERT INTO segment_matches VALUES ('8caf34d3a5e6347c', '3102', '2');

INSERT INTO segments VALUES ('3102', '3', 'repetitio', 'd47528ea026d85d0', 'name:Christe Fili Dei vivi;
office-part:Responsorium breve;
mode:6;
book:The Liber Usualis, 1961, p. 229 & Liber antiphonarius, 1960, p. 19;
transcriber:Andrew Hinkley;
initial-style: 0;
%%
(c4) Mi(f)se(gh)ré(gv_[oh:h]FD)re(fg) no(g.)bis.(f.) (::) 
');

INSERT INTO segment_matches VALUES ('d47528ea026d85d0', '3102', '3');

INSERT INTO segments VALUES ('3102', '4', 'gloria', '1f5678cb07ff75ef', 'name:Christe Fili Dei vivi;
office-part:Responsorium breve;
mode:6;
book:The Liber Usualis, 1961, p. 229 & Liber antiphonarius, 1960, p. 19;
transcriber:Andrew Hinkley;
initial-style: 0;
%%
(c4)<sp>V/</sp>. Gló(h)ri(h)a(h) Pa(ixhi)tri,(h''_) (,) et(h) Fí(gh)li(g)o,(g''_[oh:h]) (,) et(g) Spi(g)ri(h'')tu(g)i(f'') San(g)cto.(gh..) (::)');

INSERT INTO segment_matches VALUES ('1f5678cb07ff75ef', '3102', '4');

INSERT INTO segments VALUES ('3102', '5', 'repetitio', '939f660d92b667c5', 'name:Christe Fili Dei vivi;
office-part:Responsorium breve;
mode:6;
book:The Liber Usualis, 1961, p. 229 & Liber antiphonarius, 1960, p. 19;
transcriber:Andrew Hinkley;
initial-style: 0;
%%
(c4) Chri(f)ste.(f) (::) (f+) (Z-) 

');

INSERT INTO segment_matches VALUES ('939f660d92b667c5', '3102', '5');

INSERT INTO chants VALUES ('11818', 'Solesmes', '6', '0', 'name:Christe Fili Dei vivi (per Annum);
office-part:Responsorium breve;
mode:6;
book:Liber antiphonarius, 1960, p. 19;
transcriber:Andrew Hinkley;
%%
(c4) CHri(f)ste(f) Fi(f)li(f) De(g'')i(f) vi(g_h)vi,(hg..) *(;) Mi(f)se(gh)ré(gv_FD)re(fg) no(g.)bis.(f.) (::) Chri(f)ste.(f) <v>\P.</v> <sp>V/</sp>.(::) Qui(h) se(ixhi)des(g''_) (,) ad(g) déx(h)te(g'')ram(f) Pa(g_h)tris.(hg..) *(::) Mi(f)se(gh)ré(gv_FD)re(fg) no(g.)bis.(f.) <sp>V/</sp>.(::) Gló(h)ri(h)a(h) Pa(ixhi)tri,(h''_) (,) et(h) Fí(gh)li(g)o,(g''_) (,) et(g) Spi(g)rí(h'')tu(g)i(f'') San(g)cto.(gh..) (::) Chri(f)ste.(f) (::) (f+) (Z)
() <sp>V</sp>.() Ex(f)súr(f)ge(f) Chri(f)ste,(f) ád(f)ju(f)va(f) nos.(e''_//fvED''C/ded.) (::) (Z) 
<sp>R/</sp>.() Et() lí()be()ra() nos() prop()ter() no()men() tu()um.() ()');

INSERT INTO segments VALUES ('11818', '0', 'corpus', 'c210f90d378ee662', 'name:Christe Fili Dei vivi (per Annum);
office-part:Responsorium breve;
mode:6;
book:Liber antiphonarius, 1960, p. 19;
transcriber:Andrew Hinkley;
%%
(c4) CHri(f)ste(f) Fi(f)li(f) De(g'')i(f) vi(g_h)vi,(hg..) *(;) Mi(f)se(gh)ré(gv_FD)re(fg) no(g.)bis.(f.) (::)');

INSERT INTO segment_matches VALUES ('c210f90d378ee662', '11818', '0');

INSERT INTO segments VALUES ('11818', '1', 'repetitio', '939f660d92b667c5', 'name:Christe Fili Dei vivi (per Annum);
office-part:Responsorium breve;
mode:6;
book:Liber antiphonarius, 1960, p. 19;
transcriber:Andrew Hinkley;
initial-style: 0;
%%
(c4) Chri(f)ste.(f) <v>\P.</v> ');

INSERT INTO segment_matches VALUES ('939f660d92b667c5', '11818', '1');

INSERT INTO segments VALUES ('11818', '2', 'versus', '8caf34d3a5e6347c', 'name:Christe Fili Dei vivi (per Annum);
office-part:Responsorium breve;
mode:6;
book:Liber antiphonarius, 1960, p. 19;
transcriber:Andrew Hinkley;
initial-style: 0;
%%
(c4)<sp>V/</sp>.(::) Qui(h) se(ixhi)des(g''_) (,) ad(g) déx(h)te(g'')ram(f) Pa(g_h)tris.(hg..) *(::)');

INSERT INTO segment_matches VALUES ('8caf34d3a5e6347c', '11818', '2');

INSERT INTO segments VALUES ('11818', '3', 'repetitio', 'd47528ea026d85d0', 'name:Christe Fili Dei vivi (per Annum);
office-part:Responsorium breve;
mode:6;
book:Liber antiphonarius, 1960, p. 19;
transcriber:Andrew Hinkley;
initial-style: 0;
%%
(c4) Mi(f)se(gh)ré(gv_FD)re(fg) no(g.)bis.(f.) ');

INSERT INTO segment_matches VALUES ('d47528ea026d85d0', '11818', '3');

INSERT INTO segments VALUES ('11818', '4', 'gloria', '1f5678cb07ff75ef', 'name:Christe Fili Dei vivi (per Annum);
office-part:Responsorium breve;
mode:6;
book:Liber antiphonarius, 1960, p. 19;
transcriber:Andrew Hinkley;
initial-style: 0;
%%
(c4)<sp>V/</sp>.(::) Gló(h)ri(h)a(h) Pa(ixhi)tri,(h''_) (,) et(h) Fí(gh)li(g)o,(g''_) (,) et(g) Spi(g)rí(h'')tu(g)i(f'') San(g)cto.(gh..) (::)');

INSERT INTO segment_matches VALUES ('1f5678cb07ff75ef', '11818', '4');

INSERT INTO segments VALUES ('11818', '5', 'repetitio', '939f660d92b667c5', 'name:Christe Fili Dei vivi (per Annum);
office-part:Responsorium breve;
mode:6;
book:Liber antiphonarius, 1960, p. 19;
transcriber:Andrew Hinkley;
initial-style: 0;
%%
(c4) Chri(f)ste.(f) (::) (f+) (Z)
() ');

INSERT INTO segment_matches VALUES ('939f660d92b667c5', '11818', '5');

INSERT INTO chants VALUES ('15726', 'Solesmes 2000s', '', '0', 'name:Christe Fili Dei vivi... Qui sedes;
office-part:Responsorium breve;
book:Antiphonale Romanum I, 2020, p. 313;
transcriber:Musica Sacra;
commentary:Cf. Mt 16, 16;
%%
(c4) CHri(f)ste(f) Fi(f)li(f) De(g)i(f) vi(gh)vi,(hg) <c>*</c>(;) Mi(f)se(gh)ré(gvFD)re(fg) no(g)bis.(f) (::) <c><sp>V/</sp>.</c> Qui(h) se(ixhi)des(g) (,) ad(g) déx(h)te(g)ram(gf) Pa(g)tris.(gh) <c><sp>V/</sp>.</c> (::) Gló(h)ri(h)a(h) Pa(ixhi)tri,(h) et(g) Fí(gh)li(g)o,(g) (,) et(g) Spi(g)rí(h)tu(g)i(gf) San(g)cto.(gh) (::) ');

INSERT INTO segments VALUES ('15726', '0', 'corpus', 'c210f90d378ee662', 'name:Christe Fili Dei vivi... Qui sedes;
office-part:Responsorium breve;
book:Antiphonale Romanum I, 2020, p. 313;
transcriber:Musica Sacra;
commentary:Cf. Mt 16, 16;
%%
(c4) CHri(f)ste(f) Fi(f)li(f) De(g)i(f) vi(gh)vi,(hg) <c>*</c>(;) Mi(f)se(gh)ré(gvFD)re(fg) no(g)bis.(f) (::) ');

INSERT INTO segment_matches VALUES ('c210f90d378ee662', '15726', '0');

INSERT INTO segments VALUES ('15726', '1', 'versus', '8caf34d3a5e6347c', 'name:Christe Fili Dei vivi... Qui sedes;
office-part:Responsorium breve;
book:Antiphonale Romanum I, 2020, p. 313;
transcriber:Musica Sacra;
commentary:Cf. Mt 16, 16;
initial-style: 0;
%%
(c4)<c><sp>V/</sp>.</c> Qui(h) se(ixhi)des(g) (,) ad(g) déx(h)te(g)ram(gf) Pa(g)tris.(gh) ');

INSERT INTO segment_matches VALUES ('8caf34d3a5e6347c', '15726', '1');

INSERT INTO segments VALUES ('15726', '2', 'gloria', '1f5678cb07ff75ef', 'name:Christe Fili Dei vivi... Qui sedes;
office-part:Responsorium breve;
book:Antiphonale Romanum I, 2020, p. 313;
transcriber:Musica Sacra;
commentary:Cf. Mt 16, 16;
initial-style: 0;
%%
(c4)<c><sp>V/</sp>.</c> (::) Gló(h)ri(h)a(h) Pa(ixhi)tri,(h) et(g) Fí(gh)li(g)o,(g) (,) et(g) Spi(g)rí(h)tu(g)i(gf) San(g)cto.(gh) (::)');

INSERT INTO segment_matches VALUES ('1f5678cb07ff75ef', '15726', '2');

INSERT INTO chants VALUES ('7667', 'Solesmes 1961', '6', '1', 'name:In manus tuas;
office-part:Responsorium breve;
mode:6;
book:The Liber Usualis, 1961, p. 269 & Liber antiphonarius, 1960, p. 62;
transcriber:Ben Yanke;
%%
(c4) IN(f) ma(f)nus(f) tu(fg)as(g) Dó(gf)mi(g)ne,(gh..) *(;)  Com(h'')mén(f)do(gh) spí(g)ri(fd)tum(fg) me(g.)um.(f.) (::) In(f) ma(f)nus.(f) (::) 
<sp>V/</sp>. Red(h)e(h)mí(ixhi)sti(h) nos(h) Dó(gh)mi(g)ne,(g''_[oh:h]) (,) De(h)us(g'') ve(g)ri(gf)tá(g)tis.(gh..) (::) * Com(h'')mén(f)do.(gh) (::) 
<sp>V/</sp>. Gló(h)ri(h)a(h) Pa(ixhi)tri,(h''_) (,) et(h) Fí(gh)li(g)o,(g''_[oh:h]) (,) et(g) Spi(g)rí(h'')tu(g)i(f'') San(g)cto.(gh..) (::) In(f) ma(f)nus.(f) (::) (f+)');

INSERT INTO segments VALUES ('7667', '0', 'corpus', '0d4f8e606b94d009', 'name:In manus tuas;
office-part:Responsorium breve;
mode:6;
book:The Liber Usualis, 1961, p. 269 & Liber antiphonarius, 1960, p. 62;
transcriber:Ben Yanke;
%%
(c4) IN(f) ma(f)nus(f) tu(fg)as(g) Dó(gf)mi(g)ne,(gh..) *(;)  Com(h'')mén(f)do(gh) spí(g)ri(fd)tum(fg) me(g.)um.(f.) (::)');

INSERT INTO segment_matches VALUES ('0d4f8e606b94d009', '7667', '0');

INSERT INTO segments VALUES ('7667', '1', 'repetitio', '029bb0a0a3fae428', 'name:In manus tuas;
office-part:Responsorium breve;
mode:6;
book:The Liber Usualis, 1961, p. 269 & Liber antiphonarius, 1960, p. 62;
transcriber:Ben Yanke;
initial-style: 0;
%%
(c4) In(f) ma(f)nus.(f) (::) 
');

INSERT INTO segment_matches VALUES ('029bb0a0a3fae428', '7667', '1');

INSERT INTO segments VALUES ('7667', '2', 'versus', '17779a3141d0538d', 'name:In manus tuas;
office-part:Responsorium breve;
mode:6;
book:The Liber Usualis, 1961, p. 269 & Liber antiphonarius, 1960, p. 62;
transcriber:Ben Yanke;
initial-style: 0;
%%
(c4)<sp>V/</sp>. Red(h)e(h)mí(ixhi)sti(h) nos(h) Dó(gh)mi(g)ne,(g''_[oh:h]) (,) De(h)us(g'') ve(g)ri(gf)tá(g)tis.(gh..) (::) *');

INSERT INTO segment_matches VALUES ('17779a3141d0538d', '7667', '2');

INSERT INTO segments VALUES ('7667', '3', 'repetitio', 'f50903f548bbc3e5', 'name:In manus tuas;
office-part:Responsorium breve;
mode:6;
book:The Liber Usualis, 1961, p. 269 & Liber antiphonarius, 1960, p. 62;
transcriber:Ben Yanke;
initial-style: 0;
%%
(c4) Com(h'')mén(f)do.(gh) (::) 
');

INSERT INTO segment_matches VALUES ('f50903f548bbc3e5', '7667', '3');

INSERT INTO segments VALUES ('7667', '4', 'gloria', '1f5678cb07ff75ef', 'name:In manus tuas;
office-part:Responsorium breve;
mode:6;
book:The Liber Usualis, 1961, p. 269 & Liber antiphonarius, 1960, p. 62;
transcriber:Ben Yanke;
initial-style: 0;
%%
(c4)<sp>V/</sp>. Gló(h)ri(h)a(h) Pa(ixhi)tri,(h''_) (,) et(h) Fí(gh)li(g)o,(g''_[oh:h]) (,) et(g) Spi(g)rí(h'')tu(g)i(f'') San(g)cto.(gh..) (::)');

INSERT INTO segment_matches VALUES ('1f5678cb07ff75ef', '7667', '4');

INSERT INTO segments VALUES ('7667', '5', 'repetitio', '029bb0a0a3fae428', 'name:In manus tuas;
office-part:Responsorium breve;
mode:6;
book:The Liber Usualis, 1961, p. 269 & Liber antiphonarius, 1960, p. 62;
transcriber:Ben Yanke;
initial-style: 0;
%%
(c4) In(f) ma(f)nus.(f) (::) (f+)');

INSERT INTO segment_matches VALUES ('029bb0a0a3fae428', '7667', '5');


INSERT INTO segment_texts VALUES ('c210f90d378ee662', 'responsorium_corpus', 'christe fili dei uiui miserere nobis');

INSERT INTO segment_texts VALUES ('df6a4b76909c65cc', 'responsorium_versus', 'qui natus es de maria uirgine');

INSERT INTO segment_texts VALUES ('1f5678cb07ff75ef', 'responsorium_gloria', 'gloria patri et filio et spiritui sancto');

INSERT INTO segment_texts VALUES ('939f660d92b667c5', 'responsorium_repetitio', 'christe');

INSERT INTO segment_texts VALUES ('cfed0bc100162524', 'responsorium_versus', 'qui uenturus es in mundum');

INSERT INTO segment_texts VALUES ('d47528ea026d85d0', 'responsorium_repetitio', 'miserere nobis');

INSERT INTO segment_texts VALUES ('8caf34d3a5e6347c', 'responsorium_versus', 'qui sedes ad dexteram patris');

INSERT INTO segment_texts VALUES ('0d4f8e606b94d009', 'responsorium_corpus', 'in manus tuas domine commendo spiritum meum');

INSERT INTO segment_texts VALUES ('029bb0a0a3fae428', 'responsorium_repetitio', 'in manus');

INSERT INTO segment_texts VALUES ('17779a3141d0538d', 'responsorium_versus', 'redemisti nos domine deus ueritatis');

INSERT INTO segment_texts VALUES ('f50903f548bbc3e5', 'responsorium_repetitio', 'commendo');


INSERT INTO matches VALUES ('10f0f2891fca6f9a', '3102');

INSERT INTO matches VALUES ('10f0f2891fca6f9a', '11818');

INSERT INTO matches VALUES ('10f0f2891fca6f9a', '15726');


INSERT INTO response_parts VALUES ('26719c522b0a70fd', '1', 'corpus', 'c210f90d378ee662', 'christe fili dei uiui miserere nobis');

INSERT INTO response_parts VALUES ('26719c522b0a70fd', '2', 'versus', 'df6a4b76909c65cc', 'qui natus es de maria uirgine');

INSERT INTO response_parts VALUES ('26719c522b0a70fd', '3', 'repetitio', 'd47528ea026d85d0', 'miserere nobis');

INSERT INTO response_parts VALUES ('26719c522b0a70fd', '4', 'gloria', '1f5678cb07ff75ef', 'gloria patri et filio et spiritui sancto');

INSERT INTO response_parts VALUES ('26719c522b0a70fd', '5', 'corpus', 'c210f90d378ee662', 'christe fili dei uiui miserere nobis');

INSERT INTO response_parts VALUES ('4666c6df973e9ace', '1', 'corpus', '0d4f8e606b94d009', 'in manus tuas domine commendo spiritum meum');

INSERT INTO response_parts VALUES ('4666c6df973e9ace', '2', 'versus', '17779a3141d0538d', 'redemisti nos domine deus ueritatis');

INSERT INTO response_parts VALUES ('4666c6df973e9ace', '3', 'repetitio', '9b2a56d74a07ee75', 'commendo spiritum meum');

INSERT INTO response_parts VALUES ('4666c6df973e9ace', '4', 'gloria', '1f5678cb07ff75ef', 'gloria patri et filio et spiritui sancto');

INSERT INTO response_parts VALUES ('4666c6df973e9ace', '5', 'corpus', '0d4f8e606b94d009', 'in manus tuas domine commendo spiritum meum');

INSERT INTO response_parts VALUES ('10f0f2891fca6f9a', '1', 'corpus', 'c210f90d378ee662', 'christe fili dei uiui miserere nobis');

INSERT INTO response_parts VALUES ('10f0f2891fca6f9a', '2', 'versus', '8caf34d3a5e6347c', 'qui sedes ad dexteram patris');

INSERT INTO response_parts VALUES ('10f0f2891fca6f9a', '3', 'repetitio', 'd47528ea026d85d0', 'miserere nobis');

INSERT INTO response_parts VALUES ('10f0f2891fca6f9a', '4', 'gloria', '1f5678cb07ff75ef', 'gloria patri et filio et spiritui sancto');

INSERT INTO response_parts VALUES ('10f0f2891fca6f9a', '5', 'corpus', 'c210f90d378ee662', 'christe fili dei uiui miserere nobis');
