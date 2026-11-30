-- Données de l'app : chargement des fichiers Lua, inventaire, file de fabrication
local fetch = require("src.fetch")
local serialize = require("lib.serialize")
local L = require("lib.i18n").L

local S = { mining = nil, crafting = nil, inv = {}, queue = {}, config = { channel = "live" } }

-- Dossier "data" à côté de l'exe (portable), sinon dossier de sauvegarde LÖVE ; lit la configuration
-- (appelé tôt, avant le chargement des écrans, pour connaître la langue)
function S.locate()
  if S.dir then return end
  local base
  if love.filesystem.isFused() then base = love.filesystem.getSourceBaseDirectory()
  else base = love.filesystem.getSource() end
  local dir = base .. "/data"
  -- créer le dossier seulement s'il manque (évite une fenêtre noire au démarrage)
  local okw, winfs = pcall(require, "src.winfs")
  if not (okw and winfs.available and winfs.isdir(dir)) then fetch.mkdir(dir) end
  local probe = io.open(dir .. "/.ecriture_test", "wb")
  if probe then
    probe:close(); os.remove(dir .. "/.ecriture_test")
  else
    love.filesystem.createDirectory("data")
    dir = love.filesystem.getSaveDirectory() .. "/data"
  end
  S.dir = dir
  local cfg = S.loadfile("config.lua")
  S.firstRun = cfg == nil            -- nouvelle installation (aucun réglage encore)
  S.config = cfg or S.config
  local I = require("lib.i18n")
  I.set(S.config.lang, S.config.names)
  if S.config.names == "fr" then I.load_names(S.dir) end
end

function S.init()
  local mark = BOOT and BOOT.mark or function() end
  S.locate(); mark("configuration et noms FR")
  S.reload(); mark("données du jeu")
  S.inv = S.loadfile("inventaire.lua") or {}
  S.queue = S.loadfile("file_craft.lua") or {}
  S.owned = S.loadfile("plans_possedes.lua") or {}
  S.shipcfg = S.loadfile("vaisseaux_configs.lua") or { ships = {} }
end

function S.loadfile(name)
  local t0 = love.timer.getTime()
  local r, size = S._loadfile(name)
  if size and size > 50000 then
    S.bootLoads = S.bootLoads or {}
    S.bootLoads[#S.bootLoads + 1] = { name, love.timer.getTime() - t0, size }
  end
  return r
end
function S._loadfile(name)
  local src = fetch.readfile(S.dir .. "/" .. name)
  if not src then return nil end
  -- données = texte seulement (un bytecode pourrait sortir du bac à sable)
  if src:byte(1) == 27 then print(L("Erreur de lecture ") .. name .. ": format refusé"); return nil end
  local fn, err = loadstring(src, "=" .. name)
  if not fn then print(L("Erreur de lecture ") .. name .. ": " .. tostring(err)); return nil end
  setfenv(fn, {})
  local ok, res = pcall(fn)
  if ok and type(res) == "table" then return res, #src end
  print(L("Erreur dans ") .. name .. ": " .. tostring(res))
  return nil
end

function S.savefile(name, t, header)
  return fetch.writefile(S.dir .. "/" .. name, "-- " .. (header or name) .. L("\nreturn ") .. serialize.value(t) .. L("\n"))
end

function S.reload()
  S.mining = S.loadfile("mining.lua")
  S.crafting = S.loadfile("crafting.lua")
  S.missions = S.loadfile("missions.lua")
  S.ships = S.loadfile("vaisseaux.lua")
  S.shops = S.loadfile("boutiques.lua")
  S.index()
end

S.rev = 0
-- Horodatage des modifications locales (pour la synchronisation entre ordinateurs)
S.quiet = false
function S.touch(ds)
  if S.quiet then return end
  S.config.syncStamps = S.config.syncStamps or {}
  S.config.syncStamps[ds] = os.time()
  S.savefile("config.lua", S.config, "Configuration")
end
function S.save_inv() S.rev = S.rev + 1; S.savefile("inventaire.lua", S.inv, "Inventaire Versecraft (éditable à la main)"); S.touch("inventory") end
function S.save_queue() S.savefile("file_craft.lua", S.queue, "File de fabrication"); S.touch("queue") end
-- Entrées de la file à fabriquer (sans les achats, sans les setups décochés)
-- Une entrée : { name, n, q, grp = setup (nil = « Divers »), off = setup décoché, buy = article à acheter (cls) }
function S.craft_queue()
  local out = {}
  for _, e in ipairs(S.queue) do if not e.buy and not e.off then out[#out + 1] = e end end
  return out
end
-- groupes (setups) de la file, dans l'ordre d'arrivée : { {name, craft = {…}, buy = {…}, off} }
function S.queue_groups()
  local out, by = {}, {}
  for _, e in ipairs(S.queue) do
    local k = e.grp or ""
    local g = by[k]
    if not g then g = { name = e.grp, craft = {}, buy = {}, off = e.off }; by[k] = g; out[#out + 1] = g end
    if e.buy then g.buy[#g.buy + 1] = e else g.craft[#g.craft + 1] = e end
  end
  return out
end
-- remplace tout le contenu d'un setup dans la file (renvoyer un setup ne double pas les quantités)
function S.queue_set_group(grp, craft, buy)
  local off
  for i = #S.queue, 1, -1 do
    if S.queue[i].grp == grp then off = off or S.queue[i].off; table.remove(S.queue, i) end
  end
  for _, e in ipairs(craft) do S.queue[#S.queue + 1] = { name = e.name, n = e.n, q = e.q, grp = grp, off = off } end
  for _, e in ipairs(buy or {}) do S.queue[#S.queue + 1] = { buy = true, cls = e.cls, name = e.name, n = e.n, grp = grp, off = off } end
  S.save_queue()
end
function S.queue_remove_group(grp)
  for i = #S.queue, 1, -1 do if S.queue[i].grp == grp then table.remove(S.queue, i) end end
  S.save_queue()
end
function S.save_shipcfg()
  S.savefile("vaisseaux_configs.lua", S.shipcfg, "Configurations de vaisseaux (composants remplacés par emplacement)")
  S.touch("ships")
end
function S.save_owned() S.savefile("plans_possedes.lua", S.owned, "Plans possédés (nom du plan = true)"); S.touch("plans") end

function S.is_owned(bp) return bp and S.owned[bp.name] == true end
function S.set_owned(bp, v)
  S.owned[bp.name] = v and true or nil
  S.save_owned()
end

-- Plans qu'une mission peut donner (index de la mission dans S.missions.missions) :
-- { { bp, pick, chance, trigger }, ... } triés par chance, index inversé mis en cache
function S.mission_rewards(mi)
  if not S.missions then return {} end
  if S._mrSrc ~= S.missions or S._mrBp ~= S.crafting then
    S._mrSrc, S._mrBp, S._mr = S.missions, S.crafting, {}
    local byGuid = {}
    for _, b in ipairs(S.crafting and S.crafting.blueprints or {}) do if b.guid then byGuid[b.guid] = b end end
    for g, list in pairs(S.missions.sources or {}) do
      local b = byGuid[g]
      if b then
        for _, e in ipairs(list) do
          local t = S._mr[e.m]
          if not t then t = {}; S._mr[e.m] = t end
          t[#t + 1] = { bp = b, pick = e.pick, chance = e.chance, trigger = e.trigger, pn = e.pn }
        end
      end
    end
    for _, t in pairs(S._mr) do
      table.sort(t, function(a, b)
        local pa, pb = (a.chance or 1) * (a.pick or 1), (b.chance or 1) * (b.pick or 1)
        if pa ~= pb then return pa > pb end
        return a.bp.name < b.bp.name
      end)
    end
  end
  return S._mr[mi] or {}
end

-- Missions qui donnent ce plan : liste { mission, chance, trigger, pick, pool }
function S.sources(bp)
  if not (bp and S.missions and bp.guid) then return {} end
  local out = {}
  for _, e in ipairs(S.missions.sources[bp.guid] or {}) do
    local m = S.missions.missions[e.m]
    if m then out[#out + 1] = { mission = m, mi = e.m, pn = e.pn, chance = e.chance, trigger = e.trigger, pick = e.pick, pool = e.pool } end
  end
  table.sort(out, function(a, b)
    local pa, pb = (a.chance or 1) * (a.pick or 1), (b.chance or 1) * (b.pick or 1)
    if pa ~= pb then return pa > pb end
    return (a.mission.minRep or 0) < (b.mission.minRep or 0)
  end)
  return out
end

-- "owned", "mission" (obtenable par mission), "unknown" (aucune source connue)
function S.bp_source_state(bp)
  if S.is_owned(bp) then return "owned" end
  if bp and bp.guid and S.missions and S.missions.sources[bp.guid] then return "mission" end
  return "unknown"
end

function S.save_config() S.savefile("config.lua", S.config, "Configuration") end

-- Index pratiques
function S.index()
  S.oreByName, S.bpByName, S.materials = {}, {}, {}
  local seen = {}
  local function addmat(m, kind)
    if m and not seen[m] then seen[m] = true; S.materials[#S.materials + 1] = { name = m, kind = kind } end
  end
  if S.mining then
    for _, o in ipairs(S.mining.ores) do S.oreByName[o.name] = o; addmat(o.name, "resource") end
  end
  S.tree = nil
  if S.crafting then
    S.tree = require("src.taxonomy").build(S.crafting.blueprints)
    for _, b in ipairs(S.crafting.blueprints) do S.bpByName[b.name] = b end
    S.bpByEntity = {}
    for _, b in ipairs(S.crafting.blueprints) do if b.entity then S.bpByEntity[b.entity] = b end end
    for _, r in ipairs(S.crafting.resources or {}) do addmat(r, "resource") end
    for _, r in ipairs(S.crafting.items or {}) do addmat(r, "item") end
    for _, b in ipairs(S.crafting.blueprints) do
      for _, s in ipairs(b.slots) do for _, o in ipairs(s.opts) do addmat(o.mat, o.kind) end end
    end
  end
  table.sort(S.materials, function(a, b) return a.name < b.name end)
  S.matKind = {}
  for _, m in ipairs(S.materials) do S.matKind[m.name] = m.kind end
end

-- Inventaire ------------------------------------------------------------
function S.add_stack(mat, qty, q)
  q = math.max(0, math.min(1000, math.floor(q or 0)))
  for _, s in ipairs(S.inv) do
    if s.mat == mat and s.q == q then s.qty = s.qty + qty; S.save_inv(); return end
  end
  S.inv[#S.inv + 1] = { mat = mat, qty = qty, q = q }
  table.sort(S.inv, function(a, b) if a.mat ~= b.mat then return a.mat < b.mat end return a.q > b.q end)
  S.save_inv()
end

function S.have(mat, minQ)
  local n = 0
  for _, s in ipairs(S.inv) do if s.mat == mat and s.q >= (minQ or 0) then n = n + s.qty end end
  return n
end

function S.best_quality(mat)
  local b
  for _, s in ipairs(S.inv) do if s.mat == mat and s.qty > 0 and (not b or s.q > b) then b = s.q end end
  return b
end

-- Besoins agrégés d'une liste {bp, n} -> liste {mat, kind, minQ, need}
function S.needs(list)
  local acc, out = {}, {}
  for _, e in ipairs(list) do
    local bp = (not e.buy) and (S.bpByName[e.name] or e.bp)
    if bp then
      for si, slot in ipairs(bp.slots) do
        local o = slot.opts[1]
        if o then
          -- qualité visée (configurateur de vaisseau) : au moins la qualité choisie
          local minQ = math.max(o.minQ or 0, (e.q and e.q[si]) or 0)
          local k = o.mat .. "|" .. minQ
          local a = acc[k]
          if not a then a = { mat = o.mat, kind = o.kind, minQ = minQ, need = 0 }; acc[k] = a; out[#out + 1] = a end
          a.need = a.need + o.qty * (e.n or 1)
        end
      end
    end
  end
  table.sort(out, function(a, b) if a.mat ~= b.mat then return a.mat < b.mat end return a.minQ > b.minQ end)
  return out
end

-- Répartit l'inventaire sur les besoins (exigence de qualité la plus haute d'abord,
-- en prenant les piles de plus basse qualité admissible). Remplit have/missing.
-- Retourne le plan de consommation {pile -> quantité}.
function S.allocate(needs)
  local left = {}
  for i, s in ipairs(S.inv) do left[i] = s.qty end
  local plan = {}
  local order = {}
  for _, n in ipairs(needs) do order[#order + 1] = n end
  table.sort(order, function(a, b) return a.minQ > b.minQ end)
  for _, n in ipairs(order) do
    local cands = {}
    for i, s in ipairs(S.inv) do if s.mat == n.mat and s.q >= n.minQ then cands[#cands + 1] = i end end
    table.sort(cands, function(a, b) return S.inv[a].q < S.inv[b].q end)
    local rem = n.need
    for _, i in ipairs(cands) do
      if rem <= 1e-9 then break end
      local take = math.min(rem, left[i])
      if take > 0 then
        left[i] = left[i] - take
        plan[i] = (plan[i] or 0) + take
        rem = rem - take
      end
    end
    n.have = n.need - rem
    n.missing = rem > 1e-9 and rem or 0
  end
  return plan
end

-- Statut d'un plan : "ok", "partial", "none"
local statusCache = setmetatable({}, { __mode = "k" })
function S.status_cached(bp)
  local c = statusCache[bp]
  if c and c.rev == S.rev then return c.st end
  local st = S.status(bp, 1)
  statusCache[bp] = { rev = S.rev, st = st }
  return st
end

function S.status(bp, n, q)
  local needs = S.needs({ { bp = bp, n = n or 1, q = q } })
  S.allocate(needs)
  local okc, any = 0, false
  for _, x in ipairs(needs) do
    if x.missing == 0 then okc = okc + 1 end
    if x.have > 0 then any = true end
  end
  if #needs > 0 and okc == #needs then return "ok", needs end
  return any and "partial" or "none", needs
end

-- Retire de l'inventaire les matériaux d'une liste fabriquée
function S.consume(list)
  local needs = S.needs(list)
  local plan = S.allocate(needs)
  for _, x in ipairs(needs) do if x.missing > 0 then return false, "Matériaux insuffisants" end end
  for i, take in pairs(plan) do S.inv[i].qty = S.inv[i].qty - take end
  for i = #S.inv, 1, -1 do if S.inv[i].qty <= 1e-6 then table.remove(S.inv, i) end end
  S.save_inv()
  return true
end

-- Effet d'un modificateur à une qualité donnée
function S.modifier(m, q)
  local t = (m.q1 ~= m.q0) and (q - m.q0) / (m.q1 - m.q0) or 1
  t = math.max(0, math.min(1, t))
  return m.m0 + (m.m1 - m.m0) * t
end

-- Un effet = plusieurs segments de qualité (ex. 0-500 : ×0.8→×1 ; 501-1000 : ×1→×1.2,
-- ou paliers additifs 0-249 : -2 ; 250-499 : -1 …). On prend le segment qui contient q.
function S.effect_value(mods, q)
  local best, dist
  for _, m in ipairs(mods) do
    local d = 0
    if q < m.q0 then d = m.q0 - q elseif q > m.q1 then d = q - m.q1 end
    if not dist or d < dist then best, dist = m, d end
  end
  return best and S.modifier(best, q) or 1
end

-- Additif (ex. Power Pips -2…+2) ou multiplicateur (×0.8…×1.2)
function S.effect_additive(mods)
  for _, m in ipairs(mods) do
    if m.m0 <= 0 or m.m1 <= 0 then return true end
  end
  return false
end

function S.effect_fmt(v, additive)
  local function f(n)
    local s = string.format("%.3f", n):gsub("0+$", ""):gsub("%.$", "")
    return s
  end
  if additive then return (v > 0 and "+" or "") .. f(v) end
  return L("×") .. f(v)
end

return S
