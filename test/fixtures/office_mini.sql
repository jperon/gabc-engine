-- Miniature de la base produite par l'autre chantier. Les GABC sont des
-- extraits réels de gregobase.sqlite (chants 18777, 18774, 18396, 18794,
-- 18786) ; les versions et les proofread sont ceux du test de préférence.
CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT);
INSERT INTO meta VALUES
  ('schema_version', '1'),
  ('do_label', 'fixture'),
  ('do_commit', 'test'),
  ('build_date', '2026-12-06'),
  ('snapshot_sha256', '0000000000000000000000000000000000000000000000000000000000000000');

CREATE TABLE chants (
  id INTEGER PRIMARY KEY,
  version TEXT, mode TEXT, proofread INTEGER NOT NULL, gabc TEXT NOT NULL
);
INSERT INTO chants VALUES
  (1, 'Solesmes 1961', '8', 0, 'name:Tu Domine;
office-part:Antiphona;
mode:8;
%%
(c3) Tu(f) Dó(d!e)mi(E)ne.(e) (::) E(h) u(h) o(g) u(h) a(f) e.(e) (::)'),
  (2, 'Solesmes', '8', 1, 'name:Confortate;
office-part:Antiphona;
mode:2;
%%
(f3) Con(f)for(f)tá(f)te.(f!e) (::) E(h) u(h) o(h) u(g) a(e) e.(f) (::)'),
  (3, 'Vatican', '8', 1, 'name:Jubilate Deo;
office-part:Antiphona;
mode:4;
%%
(c4)Ju(e)bi(f)la(g)te(f) *() De(f)o(f) om(f)nis(d) ter(f)ra.(e) (::)'),
  (4, 'Vatican', '2', 0, 'name:In adventu;
office-part:Antiphona;
mode:4;
%%
(c3) In(e) ad(f)vén(efh)tu.(h) (::) E(j) u(i) o(j) u(k) a(i) e.(g) (::)'),
  (5, 'Solesmes 1961', '2', 1, 'name:Diligam te;
office-part:Antiphona;
mode:6;
%%
(f3) Dí(hv)li(I)gam(j) te.(h) (::) E(j) U(j) O(h) U(i!j) A(i) E.(h) (::)');

CREATE TABLE texts (key TEXT PRIMARY KEY, genre TEXT NOT NULL);
INSERT INTO texts VALUES
  ('423cee09968b126a', 'antiphona'),
  ('a17f99b8979d43c2', 'antiphona'),
  ('6d87075ce839f432', 'hymnus');

CREATE TABLE matches (key TEXT NOT NULL, chant_id INTEGER NOT NULL,
  PRIMARY KEY(key, chant_id));
INSERT INTO matches VALUES
  ('423cee09968b126a', 1),
  ('423cee09968b126a', 2),
  ('423cee09968b126a', 3),
  ('a17f99b8979d43c2', 4),
  ('a17f99b8979d43c2', 5),
  ('6d87075ce839f432', 3);
