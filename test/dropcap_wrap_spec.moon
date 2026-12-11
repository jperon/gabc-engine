-- Habillage pur de la lettrine image : rectangle, triangle, cercle, bandes
-- vides et seuil de couverture.
package.path = "./?.lua;./?/init.lua;" .. package.path

Wrap = require "gabc_dropcap"

eq = (got, expected, label) ->
  assert got == expected, "#{label}: #{got} au lieu de #{expected}"

eq_list = (got, expected, label) ->
  eq #got, #expected, label .. " (taille)"
  for i = 1, #expected
    eq got[i], expected[i], "#{label} bande #{i}"

-- Rectangle plein 10x10 : chaque bande de 5 vaut 10 + marge.
rectangle = { width: 10, height: 10, rows: {} }
for y = 1, 10
  rectangle.rows[y] = "##########"
eq_list Wrap.wrap_offsets(rectangle, 5, 0), { 10, 10 }, "rectangle sans marge"
eq_list Wrap.wrap_offsets(rectangle, 5, 3), { 13, 13 }, "rectangle avec marge"
eq_list Wrap.wrap_offsets(rectangle, 4, 1), { 11, 11, 11 }, "rectangle bandes de 4"

-- Triangle : la ligne y a de l'encre en x = 1..y. Le bord droit de chaque
-- bande est celui de sa dernière ligne.
triangle = { width: 10, height: 10, rows: {} }
for y = 1, 10
  triangle.rows[y] = ("##########")\sub 1, y
eq_list Wrap.wrap_offsets(triangle, 5, 0), { 5, 10 }, "triangle"
eq_list Wrap.wrap_offsets(triangle, 5, 2), { 7, 12 }, "triangle avec marge"
-- Bandes de 2 : bords droits 2, 4, 6, 8, 10.
eq_list Wrap.wrap_offsets(triangle, 2, 0), { 2, 4, 6, 8, 10 }, "triangle bandes de 2"

-- Cercle de rayon 5 centré en (5.5, 5.5) : le bord droit est maximal au
-- milieu. Bandes de 2, sans marge : 9, 10, 10, 10, 9.
circle = { width: 10, height: 10, rows: {} }
for y = 1, 10
  row = {}
  for x = 1, 10
    row[x] = if (x - 5.5)^2 + (y - 5.5)^2 <= 25 then "#" else "."
  circle.rows[y] = row
eq_list Wrap.wrap_offsets(circle, 2, 0), { 9, 10, 10, 10, 9 }, "cercle"
eq_list Wrap.wrap_offsets(circle, 5, 1), { 11, 11 }, "cercle bandes de 5"

-- Bande vide : encre seulement sur la première ligne, puis 0 (pleine largeur).
sparse = { width: 4, height: 8, rows: { "####", "", "", "", "", "", "", "" } }
eq_list Wrap.wrap_offsets(sparse, 2, 0), { 4, 0, 0, 0 }, "bandes vides"

-- Masque plus court que la largeur annoncée : les pixels absents sont vides.
short = { width: 6, height: 2, rows: { "##", "####" } }
eq_list Wrap.wrap_offsets(short, 1, 0), { 2, 4 }, "lignes courtes"

-- Seuil de couverture : alpha, ou 255 - luminance pour le non-blanc.
eq_list Wrap.mask_from_coverage({ { 0, 127, 128, 255 } }, 4, 1, 128).rows[1],
  { false, false, true, true }, "seuil 128"
eq_list Wrap.mask_from_coverage({ { 255, 200, 40 } }, 3, 1, 128).rows[1],
  { true, true, false }, "seuil sur luminance"

print "dropcap_wrap_spec: ok"
