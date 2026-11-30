-- Comment se rendre aux lieux de minage dont le nom (tiré du préréglage du jeu) ne correspond
-- à aucun marqueur de la carte stellaire. Source : star-citizen.wiki (préréglage HPP_ de chaque point),
-- vérifié sur un ou deux points par planète (données 4.8).
local H = {
  ["Pyro Belt (Warm 1)"] = { "PYR1 L1–L5 (Pyro I)", "PYR2 L1–L5 (Monox)" },
  ["Pyro Belt (Warm 2)"] = { "PYR3 L1–L5 (Bloom)" },
  ["Pyro Belt (Cool 1)"] = { "PYR5 L1–L5 (Pyro V)" },
  ["Pyro Belt (Cool 2)"] = { "PYR6 L1–L5 (Terminus)" },
}
-- texte libre (lieux qui ne sont pas des points de Lagrange)
local FREE = {
  -- le jeu relie ce préréglage au modèle de lieu « AsteroidClusters_Pyro_DeepSpace » (nom affiché « Asteroid Cluster ») :
  -- ce sont les amas « Cluster ABC-123 » de l'espace profond de Pyro. Correspondance probable, non confirmée en jeu.
  ["Pyro Deep Space Asteroids"] = "amas d'astéroïdes « Cluster ABC-123 » de l'espace profond (à confirmer)",
}
local L = require("lib.i18n").L
local M = {}
-- texte « Points de Lagrange PYR5 L1–L5 (Pyro V) » ou nil
function M.text(name)
  if FREE[name] then return L(FREE[name]) end
  local h = H[name]
  if not h then return nil end
  return L("Points de Lagrange ") .. table.concat(h, L(" et "))
end
return M
