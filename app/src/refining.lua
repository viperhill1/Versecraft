-- Estimation de la perte au raffinage : quantité de minerai brut à miner pour obtenir
-- une quantité de matériau raffiné, selon la méthode et la raffinerie choisies.
local S = require("src.store")
local L = require("lib.i18n").L

local R = {}

-- Rendements de base par méthode (sources communautaires 4.10, ex. scminer.rocks).
-- Les sources ne s'entendent pas toutes : l'utilisateur peut les corriger (calibrage).
R.METHODS = {
  { id = "dinyx",  name = "Dinyx Solventation",     yield = 0.45,   speed = "très lent", cost = "bas" },
  { id = "ferron", name = "Ferron Exchange",        yield = 0.45,   speed = "lent",      cost = "moyen" },
  { id = "pyro",   name = "Pyrometric Chromalysis", yield = 0.45,   speed = "lent",      cost = "élevé" },
  { id = "electro",name = "Electrostarolysis",      yield = 0.3825, speed = "moyen",     cost = "moyen" },
  { id = "thermo", name = "Thermonatic Deposition", yield = 0.3825, speed = "lent",      cost = "bas" },
  { id = "gaskin", name = "Gaskin Process",         yield = 0.3825, speed = "rapide",    cost = "élevé" },
  { id = "cormack",name = "Cormack Method",         yield = 0.315,  speed = "rapide",    cost = "moyen" },
  { id = "kazen",  name = "Kazen Winnowing",        yield = 0.315,  speed = "moyen",     cost = "bas" },
  { id = "xcr",    name = "XCR Reaction",           yield = 0.315,  speed = "très rapide", cost = "élevé" },
}
local byId = {}
for _, m in ipairs(R.METHODS) do byId[m.id] = m end

function R.cfg()
  local c = S.config.refine
  if not c then c = { method = "dinyx", station = "best", yields = {} }; S.config.refine = c end
  c.yields = c.yields or {}
  if c.margin == nil then c.margin = 0.2 end
  return c
end

function R.method() return byId[R.cfg().method] or R.METHODS[1] end

function R.yield(m)
  m = m or R.method()
  return R.cfg().yields[m.id] or m.yield
end

-- Bonus de la raffinerie pour ce minerai (en %), et nom de la raffinerie retenue
function R.bonus(ore)
  local st = R.cfg().station
  local o = S.oreByName[ore]
  if not o or st == "none" then return 0, nil end
  if st == "best" then
    local b = o.refineries and o.refineries[1]
    if b then return b.bonus, b.name end
    return 0, nil
  end
  for _, r in ipairs(o.refineries or {}) do if r.name == st then return r.bonus, r.name end end
  return 0, st
end

-- Le minerai passe-t-il par la raffinerie ? (les gemmes/objets non)
function R.refined(mat, kind)
  if kind == "item" then return false end
  local o = S.oreByName[mat]
  return o ~= nil
end

-- Facteur global (raffiné obtenu par SCU brut)
function R.factor(ore, m)
  local b = R.bonus(ore)
  return R.yield(m) * (1 + b / 100)
end

-- Quantité brute à miner pour obtenir `refined` (SCU) de ce minerai,
-- avec la marge de sécurité, arrondie vers le haut (mieux vaut trop que pas assez)
function R.raw_needed(ore, refined, m)
  local f = R.factor(ore, m)
  local raw = (f > 0) and (refined / f) or refined
  raw = raw * (1 + (R.cfg().margin or 0))
  if raw < 1 then return math.ceil(raw * 100 - 1e-9) / 100 end   -- au cSCU près
  return math.ceil(raw * 10 - 1e-9) / 10                           -- au 0,1 SCU près
end

R.MARGINS = { { 0, "Marge de sécurité : aucune" }, { 0.1, "Marge de sécurité : +10 %" }, { 0.2, "Marge de sécurité : +20 %" },
  { 0.3, "Marge de sécurité : +30 %" }, { 0.5, "Marge de sécurité : +50 %" }, { 1.0, "Marge de sécurité : le double" } }

-- Calibrage : un raffinage réel « brut -> raffiné » corrige le rendement de la méthode
function R.calibrate(raw, refined, ore)
  if not raw or not refined or raw <= 0 or refined <= 0 then return false end
  local b = ore and R.bonus(ore) or 0
  local y = refined / raw / (1 + b / 100)
  R.cfg().yields[R.method().id] = math.max(0.01, math.min(1, y))
  S.save_config()
  return true, y
end

function R.reset_yield()
  R.cfg().yields[R.method().id] = nil
  S.save_config()
end

function R.method_options()
  local out = {}
  for _, m in ipairs(R.METHODS) do
    local y = R.yield(m)
    out[#out + 1] = { m.id, L("%s · %d %% · %s · coût %s%s"):format(m.name, math.floor(y * 100 + 0.5), L(m.speed), L(m.cost),
      R.cfg().yields[m.id] and " (calibré)" or "") }
  end
  return out
end

function R.station_options()
  local out = { { "best", "Meilleure raffinerie pour chaque minerai" }, { "none", "Sans bonus de raffinerie" } }
  local seen = {}
  for _, r in ipairs((S.mining or {}).refineries or {}) do
    if not seen[r.name] then seen[r.name] = true; out[#out + 1] = { r.name, r.name .. " (" .. r.system .. ")" } end
  end
  return out
end

return R
