-- Miniature de la base d'export réduite à l'Incipit « Deus in adjutorium » :
-- les deux variantes découpées des chants 7417 (ton festif) et 8235 (ton
-- simple), copiées de l'export réel (office-deusin.sqlite, 2026-12-07,
-- do_commit d1daf5948fb5fd455f5e43230170e6ad284dd68f). Même schéma que la
-- base complète ; les tables sans rapport sont vides ou absentes.
CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT);
INSERT INTO meta VALUES
  ('schema_version', '1'),
  ('do_label', 'fixture'),
  ('build_date', '2026-12-07');

CREATE TABLE chants (
  id INTEGER PRIMARY KEY,
  version TEXT, mode TEXT, proofread INTEGER NOT NULL, gabc TEXT NOT NULL
);
INSERT INTO chants VALUES
  (7417, 'Solesmes 1961', NULL, 1, 'name:Deus in adjutorium (Tonus festivus);'),
  (8235, 'Solesmes 1961', NULL, 1, 'name:Deus in adjutorium;');

CREATE TABLE texts (key TEXT PRIMARY KEY, genre TEXT NOT NULL);
CREATE TABLE matches (key TEXT NOT NULL, chant_id INTEGER NOT NULL,
  PRIMARY KEY(key, chant_id));

CREATE TABLE segments (
  chant_id INTEGER NOT NULL,
  idx      INTEGER NOT NULL,
  kind     TEXT NOT NULL,
  key      TEXT NOT NULL,
  gabc     TEXT NOT NULL,
  PRIMARY KEY (chant_id, idx)
);
CREATE INDEX idx_segments_key ON segments(key);

CREATE TABLE segment_texts (
  key   TEXT PRIMARY KEY,
  genre TEXT NOT NULL,
  text  TEXT NOT NULL
);

CREATE TABLE segment_matches (
  key      TEXT NOT NULL,
  chant_id INTEGER NOT NULL,
  idx      INTEGER NOT NULL,
  PRIMARY KEY (key, chant_id, idx)
);
CREATE INDEX idx_segment_matches_chant ON segment_matches(chant_id, idx);

INSERT INTO segments VALUES(7417,0,'incipit_alleluia','1f316f8efb8671cf','name:Deus in adjutorium (Tonus festivus);
office-part:Toni Communes;
book:The Liber Usualis, 1961, p. 250;
transcriber:Christopher Green;
%%
(c3) DE(h)us(h''_) (,) in(h) ad(h)ju(h)tó(hi)ri(h)um(h) me(h)um(h''_) in(h)tén(gh)de.(h.) (::) 
<sp>R/</sp>. Dó(h)mi(h)ne(h''_) (,) ad(h) ad(h)ju(h)ván(h)dum(h) me(h''_) fe(h)stí(gh)na.(h.) (:) 
Gló(h)ri(h)a(h) Pa(h)tri,(h) et(h) Fí(h)li(h)o,(h''_) (,) et(h) Spi(h)rí(h)tu(h)i(h) San(gh)cto.(h.) (:) 
Sic(h)ut(h) e(h)rat(h) in(h) prin(h)cí(h)pi(h)o,(h) et(h) nunc,(h) et(h) sem(h)per,(h.) (,) et(h) in(h) saé(h)cu(h)la(h) sae(h)cu(h)ló(h)rum.(h) A(gh)men.(h.) (;) 
Al(h)le(i)lú(hg~){ia}.(g.) (::) (Z-) 
 ');
INSERT INTO segments VALUES(7417,1,'incipit_laus','5490df6315209c74','name:Deus in adjutorium (Tonus festivus);
office-part:Toni Communes;
book:The Liber Usualis, 1961, p. 250;
transcriber:Christopher Green;
%%
(c3) DE(h)us(h''_) (,) in(h) ad(h)ju(h)tó(hi)ri(h)um(h) me(h)um(h''_) in(h)tén(gh)de.(h.) (::) 
<sp>R/</sp>. Dó(h)mi(h)ne(h''_) (,) ad(h) ad(h)ju(h)ván(h)dum(h) me(h''_) fe(h)stí(gh)na.(h.) (:) 
Gló(h)ri(h)a(h) Pa(h)tri,(h) et(h) Fí(h)li(h)o,(h''_) (,) et(h) Spi(h)rí(h)tu(h)i(h) San(gh)cto.(h.) (:) 
Sic(h)ut(h) e(h)rat(h) in(h) prin(h)cí(h)pi(h)o,(h) et(h) nunc,(h) et(h) sem(h)per,(h.) (,) et(h) in(h) saé(h)cu(h)la(h) sae(h)cu(h)ló(h)rum.(h) A(gh)men.(h.) (;) 
Laus(h) ti(h)bi(h) Dó(h)mi(h)ne(h''_) Rex(h) ae(h)tér(h)nae(i) gló(h'')ri(h)ae.(g.) (::)');
INSERT INTO segments VALUES(8235,0,'incipit_alleluia','1f316f8efb8671cf','name:Deus in adjutorium;
office-part:Toni Communes;
book:The Liber Usualis, 1961, p. 263;
%%
(c3) DE(h)us(h''_) (,) in(h) ad(h)ju(h)tó(i)ri(h)um(h) me(h)um(h''_) in(h)tén(g)de.(h.) (::)
<sp>R/</sp>. Dó(h)mi(h)ne(h''_) (,) ad(h) ad(h)ju(h)ván(h)dum(h) me(h''_) fe(h)stí(g)na.(h.) (:) Gló(h)ri(h)a(h) Pa(h)tri,(h) et(h) Fí(h)li(h)o,(h''_) (,) et(h) Spi(h)rí(h)tu(h)i(h) San(g)cto.(h.) (:) Sic(h)ut(h) e(h)rat(h) in(h) prin(h)cí(h)pi(h)o,(h) et(h) nunc,(h) et(h) sem(h)per,(h.) (,) et(h) in(h) saé(h)cu(h)la(h) sae(h)cu(h)ló(h)rum.(h) A(g)men.(h.) (;) Al(h)le(i)lú(hg~){ia}.(g.) (::) () ');
INSERT INTO segments VALUES(8235,1,'incipit_laus','5490df6315209c74','name:Deus in adjutorium;
office-part:Toni Communes;
book:The Liber Usualis, 1961, p. 263;
%%
(c3) DE(h)us(h''_) (,) in(h) ad(h)ju(h)tó(i)ri(h)um(h) me(h)um(h''_) in(h)tén(g)de.(h.) (::)
<sp>R/</sp>. Dó(h)mi(h)ne(h''_) (,) ad(h) ad(h)ju(h)ván(h)dum(h) me(h''_) fe(h)stí(g)na.(h.) (:) Gló(h)ri(h)a(h) Pa(h)tri,(h) et(h) Fí(h)li(h)o,(h''_) (,) et(h) Spi(h)rí(h)tu(h)i(h) San(g)cto.(h.) (:) Sic(h)ut(h) e(h)rat(h) in(h) prin(h)cí(h)pi(h)o,(h) et(h) nunc,(h) et(h) sem(h)per,(h.) (,) et(h) in(h) saé(h)cu(h)la(h) sae(h)cu(h)ló(h)rum.(h) A(g)men.(h.) (;) Laus(h) ti(h)bi(h) Dó(h)mi(h)ne(h''_) Rex(h) ae(h)tér(h)nae(i) gló(h'')ri(h)ae.(g.) (::)');
INSERT INTO segment_texts VALUES('1f316f8efb8671cf','incipit_alleluia','deus in adiutorium meum intende domine ad adiuuandum me festina gloria patri et filio et spiritui sancto sicut erat in principio et nunc et semper et in secula seculorum amen alleluia');
INSERT INTO segment_texts VALUES('5490df6315209c74','incipit_laus','deus in adiutorium meum intende domine ad adiuuandum me festina gloria patri et filio et spiritui sancto sicut erat in principio et nunc et semper et in secula seculorum amen laus tibi domine rex eterne glorie');
INSERT INTO segment_matches VALUES('1f316f8efb8671cf',7417,0);
INSERT INTO segment_matches VALUES('1f316f8efb8671cf',8235,0);
INSERT INTO segment_matches VALUES('5490df6315209c74',7417,1);
INSERT INTO segment_matches VALUES('5490df6315209c74',8235,1);
