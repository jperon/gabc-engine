-- Poids d'importance des barres pour la préférence de coupure
-- (barBreakPreference), partagés par le découpeur optimal
-- (exsurge/linebreaking.moon) et le glouton (exsurge/chantline.moon).
-- Voir docs/agents/linebreaking.md.

weights = {
  ["bar@virgula"]: 1
  ["bar@minimis"]: 1
  ["bar@minima"]: 1.5
  ["bar@minor"]: 2
  ["bar@maior"]: 3
  ["bar@finalis"]: 4
  ["bar@dominican"]: 2
}

weight = (divider) -> weights[divider.spaceName] or 1

return { :weights, :weight }
