-- Essais de minage entrés par le joueur : une roche, l'équipement, et si elle a cassé en jeu.
-- Sert à vérifier le calcul « Peut-on la casser ? » contre la réalité, et se partage en copier-coller.
local ui = require("lib.ui")
local S = require("src.store")
local T = ui.theme
local W = require("src.widgets")
local Icons = require("src.icons")
local L = require("lib.i18n").L

local M = { form = {} }
local FILE = "essais_minage.lua"
local HEADER = "Versecraft · mining tests v1"
local COLS = "ship | lasers used | heads and modules | gadget | mass (kg) | resistance (%) | instability | cracked | laser power (%) | game version | date"

function M.list()
  if not M.data then
    local ok, t = pcall(S.loadfile, FILE)
    M.data = (ok and type(t) == "table") and t or {}
  end
  return M.data
end
local function save() S.savefile(FILE, M.list(), "Essais de minage") end

local function num(v) return tonumber(((tostring(v or "")):gsub(",", "."))) end
local function game_version()
  local v = (S.mining and S.mining.version) or ""
  return v:match("(%d+%.%d+%.%d+)") or "?"
end

-- résumé de l'équipement : « Helix II Mining Laser (Surge*, Rieger-C3) + … » (* = module actif allumé)
function M.setup_text(Sh, list, c, k)
  local parts = {}
  for i, h in ipairs(Sh.mining_heads(list)) do
    if i <= k then
      local mods = {}
      for _, ms in ipairs(h.mods) do
        if ms.it then
          local m = ms.it.stats and ms.it.stats.mine or {}
          mods[#mods + 1] = (ms.it.name:gsub(" Module$", "")) .. ((m.active and c.mineOn and c.mineOn[ms.path]) and "*" or "")
        end
      end
      parts[#parts + 1] = (h.slot.it and h.slot.it.name or "?") .. (#mods > 0 and (" (" .. table.concat(mods, ", ") .. ")") or "")
    end
  end
  return table.concat(parts, " + ")
end

-- ce que prévoyait le calcul au moment de l'essai : rapport puissance utile ÷ puissance à fournir
local function predicted(e) return e.ratio and e.ratio >= 1 end

local function key_of(e)
  return table.concat({ e.ship or "", e.setup or "", e.gadget or "", e.mass or "", e.res or "", e.inst or "", tostring(e.cracked) }, "|"):lower()
end

function M.export(rows)
  local out = { HEADER, COLS }
  for _, e in ipairs(rows) do
    out[#out + 1] = table.concat({ e.ship or "?", tostring(e.k or 1), e.setup or "?", e.gadget or "-", tostring(e.mass), tostring(e.res),
      tostring(e.inst or "?"), e.cracked and "yes" or "no", e.thr and tostring(e.thr) or "-", e.ver or "?", e.date or "?" }, " | ")
  end
  return table.concat(out, "\n")
end

function M.import(text)
  local list = M.list()
  local seen = {}
  for _, e in ipairs(list) do seen[key_of(e)] = true end
  local added, skipped = 0, 0
  for line in tostring(text or ""):gmatch("[^\r\n]+") do
    local f = {}
    for part in (line .. "|"):gmatch("(.-)|") do f[#f + 1] = part:match("^%s*(.-)%s*$") end
    local mass, res = num(f[5]), num(f[6])
    local yes = (f[8] or ""):lower()
    if #f >= 8 and mass and res and (yes == "yes" or yes == "no" or yes == "oui" or yes == "non") then
      local e = { ship = f[1], k = num(f[2]) or 1, setup = f[3], gadget = (f[4] ~= "-" and f[4] ~= "") and f[4] or nil,
        mass = mass, res = res, inst = num(f[7]), cracked = (yes == "yes" or yes == "oui"), thr = num(f[9]),
        ver = f[10] ~= "" and f[10] or nil, date = f[11] ~= "" and f[11] or nil, shared = true }
      if seen[key_of(e)] then skipped = skipped + 1
      else list[#list + 1] = e; seen[key_of(e)] = true; added = added + 1 end
    end
  end
  if added > 0 then save() end
  return added, skipped
end

-- note un essai depuis le simulateur de roche (valeurs et équipement du simulateur)
function M.add(ship, list, c, Sh, cracked, mass, res, inst, ratio)
  local sim = c.sim or {}
  local k = #Sh.mining_heads(list)
  local gd = sim.gadget and S.ships.mining.gadgets[sim.gadget]
  local rows = M.list()
  rows[#rows + 1] = { ship = ship.name, k = k, setup = M.setup_text(Sh, list, c, k), gadget = gd and gd.name, mass = mass, res = res,
    inst = inst, cracked = cracked, ratio = ratio, ver = game_version(), date = os.date("%Y-%m-%d") }
  save()
  M.msg = cracked and L("Noté : cassée. Merci !") or L("Noté : pas cassée. Merci !")
end

-- ouvre un nouveau signalement GitHub déjà rempli avec les essais (le joueur clique « Submit »)
local function urlenc(t)
  return (t:gsub("[^%w%-%._~]", function(ch) return ("%%%02X"):format(ch:byte()) end))
end
function M.send_github(rows)
  -- les essais les plus récents qui tiennent dans une adresse web (GitHub refuse les adresses trop longues)
  local todo = {}
  for _, e in ipairs(rows) do if not e.sent and not e.shared then todo[#todo + 1] = e end end
  if #todo == 0 then return 0 end
  rows = todo
  local list, body = {}, ""
  for i = #rows, 1, -1 do
    local try = { rows[i] }
    for _, e in ipairs(list) do try[#try + 1] = e end
    local b = "Mining tests sent from Versecraft v" .. tostring(APP_VERSION) .. ".\n\n```\n" .. M.export(try) .. "\n```\n"
    if #list > 0 and #urlenc(b) > 6500 then break end
    list, body = try, b
  end
  local url = "https://github.com/viperhill1/Versecraft/issues/new?labels=mining-test&title="
    .. urlenc("Mining tests (" .. #list .. ")") .. "&body=" .. urlenc(body)
  love.system.openURL(url)
  for _, e in ipairs(list) do e.sent = true end   -- déjà envoyés : pas renvoyés la prochaine fois
  save()
  return #list
end
function M.unsent()
  local n = 0
  for _, e in ipairs(M.list()) do if not e.sent and not e.shared then n = n + 1 end end
  return n
end

-- combien de fois le calcul avait raison (essais notés dans l'app)
function M.score()
  local agree, total = 0, 0
  for _, e in ipairs(M.list()) do
    if e.ratio then total = total + 1; if predicted(e) == e.cracked then agree = agree + 1 end end
  end
  return agree, total
end

return M
