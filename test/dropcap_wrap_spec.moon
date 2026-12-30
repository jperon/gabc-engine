-- Habillage pur de la lettrine image : rectangle, triangle, cercle, bandes
-- vides, lignes courtes, décalage, recouvrement des bandes et dernière bande
-- prolongée jusqu'au bas de l'image.
package.path = "./?.lua;./?/init.lua;" .. package.path

Wrap = require "gabc_dropcap"

eq = (got, expected, label) ->
  assert got == expected, "#{label}: #{got} au lieu de #{expected}"

eq_list = (got, expected, label) ->
  eq #got, #expected, label .. " (taille)"
  for i = 1, #expected
    eq got[i], expected[i], "#{label} bande #{i}"

-- Rectangle plein 10x10 : chaque bande vaut 10.
rectangle = { width: 10, height: 10, rows: {} }
for y = 1, 10
  rectangle.rows[y] = "##########"
eq_list Wrap.band_rightmosts(rectangle, 2), { 10, 10 }, "rectangle 2 bandes"
eq_list Wrap.band_rightmosts(rectangle, 3), { 10, 10, 10 }, "rectangle 3 bandes"

-- Triangle : la ligne y a de l'encre en x = 1..y. Le bord droit de chaque
-- bande est celui de sa dernière ligne.
triangle = { width: 10, height: 10, rows: {} }
for y = 1, 10
  triangle.rows[y] = ("##########")\sub 1, y
eq_list Wrap.band_rightmosts(triangle, 2), { 5, 10 }, "triangle"
-- Cinq bandes de 2 : bords droits 2, 4, 6, 8, 10.
eq_list Wrap.band_rightmosts(triangle, 5), { 2, 4, 6, 8, 10 }, "triangle bandes de 2"

-- Cercle de rayon 5 centré en (5.5, 5.5) : le bord droit est maximal au
-- milieu. Cinq bandes de 2, sans marge : 9, 10, 10, 10, 9.
circle = { width: 10, height: 10, rows: {} }
for y = 1, 10
  row = {}
  for x = 1, 10
    row[x] = if (x - 5.5)^2 + (y - 5.5)^2 <= 25 then "#" else "."
  circle.rows[y] = row
eq_list Wrap.band_rightmosts(circle, 5), { 9, 10, 10, 10, 9 }, "cercle"
eq_list Wrap.band_rightmosts(circle, 2), { 10, 10 }, "cercle bandes de 5"

-- Bande vide : encre seulement sur la première ligne, puis 0 (pleine largeur).
sparse = { width: 4, height: 8, rows: { "####", "", "", "", "", "", "", "" } }
eq_list Wrap.band_rightmosts(sparse, 4), { 4, 0, 0, 0 }, "bandes vides"

-- Masque plus court que la largeur annoncée : les pixels absents sont vides.
short = { width: 6, height: 2, rows: { "##", "####" } }
eq_list Wrap.band_rightmosts(short, 2), { 2, 4 }, "lignes courtes"

-- Décalage : les bandes remontent, l'encre de la première ligne quitte la
-- première bande.
shifted = { width: 4, height: 10, rows: {} }
for y = 1, 10
  shifted.rows[y] = if y == 1 then "####" else ""
eq_list Wrap.band_rightmosts(shifted, 2), { 4, 0 }, "sans décalage"
eq_list Wrap.band_rightmosts(shifted, 2, 5), { 0, 4 }, "décalage de 5 pixels"

-- Recouvrement : l'encre posée sur la frontière est vue par les deux bandes.
border = { width: 4, height: 10, rows: {} }
for y = 1, 10
  border.rows[y] = if y == 5 then "####" else ""
eq_list Wrap.band_rightmosts(border, 2), { 4, 0 }, "sans recouvrement"
eq_list Wrap.band_rightmosts(border, 2, 0, 1), { 4, 4 }, "recouvrement d'un pixel"

-- Dernière bande prolongée : avec un décalage elle s'arrêterait avant le bas
-- de l'image et manquerait l'encre de la dernière ligne.
bottom = { width: 4, height: 10, rows: {} }
for y = 1, 10
  bottom.rows[y] = if y == 10 then "####" else ""
eq_list Wrap.band_rightmosts(bottom, 2, 2), { 0, 4 }, "dernière bande jusqu'au bas"

-- Seuil de couverture : alpha, ou 255 - luminance pour le non-blanc.
eq_list Wrap.mask_from_coverage({ { 0, 127, 128, 255 } }, 4, 1, 128).rows[1],
  { false, false, true, true }, "seuil 128"
eq_list Wrap.mask_from_coverage({ { 255, 200, 40 } }, 3, 1, 128).rows[1],
  { true, true, false }, "seuil sur luminance"

-- rightmosts précalculés : mêmes bandes que par les rangées, sans les lire
-- (rangées volontairement fausses ici).
precomputed = { width: 10, height: 10, rows: {}, rightmosts: { 0, 3, 10, 2, 0, 0, 7, 1, 0, 4 } }
for y = 1, 10
  precomputed.rows[y] = "##########"
eq_list Wrap.band_rightmosts(precomputed, 2), { 10, 7 }, "rightmosts 2 bandes"
eq_list Wrap.band_rightmosts(precomputed, 5), { 3, 10, 0, 7, 4 }, "rightmosts 5 bandes"
eq_list Wrap.band_rightmosts(precomputed, 10), { 0, 3, 10, 2, 0, 0, 7, 1, 0, 4 }, "rightmosts 10 bandes"
eq_list Wrap.band_rightmosts(precomputed, 2, 2, 1), { 10, 10 }, "rightmosts décalage et recouvrement"
-- Sans rightmosts sur le même masque, les rangées pleines donnent 10 partout.
eq_list Wrap.band_rightmosts({ width: 10, height: 10, rows: precomputed.rows }, 2), { 10, 10 }, "sans rightmosts"

print "dropcap_wrap_spec: ok"
