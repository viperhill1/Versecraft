-- Écran Vaisseaux : configurateur (équipement d'origine, remplacement des composants, totaux)
-- et envoi des composants à fabriquer vers la file de craft.
-- Données : data/vaisseaux.lua (lu dans les fichiers du jeu à la mise à jour).
local ui = require("lib.ui")
local W = require("src.widgets")
local S = require("src.store")
local Icons = require("src.icons")
local X = require("src.taxonomy")
local L = require("lib.i18n").L
local Pw = require("src.power")
local T = ui.theme

local Sh = { q = "", kind = os.getenv("SCC_SHIP_KIND") or "ship", sel = nil, picker = nil, pq = "", cfgName = "" }

-- types remplaçables dans l'écran (les supports, tourelles et lance-missiles restent fixes)
local SWAP = { Shield = true, Cooler = true, PowerPlant = true, QuantumDrive = true, Radar = true, WeaponGun = true,
  WeaponMining = true, Missile = true, TractorBeam = true, SalvageHead = true, MiningModifier = true }
-- groupes d'emplacements, dans l'ordre d'affichage
local GROUPS = {
  { id = "pilot", label = "Armes du pilote", icon = "shipgun" },
  { id = "crew", label = "Tourelles (équipage)", icon = "shipgun" },
  { id = "missile", label = "Missiles", icon = "launcher" },
  { id = "shield", label = "Boucliers", icon = "shield" },
  { id = "power", label = "Générateur", icon = "power" },
  { id = "cooler", label = "Refroidisseurs", icon = "cooler" },
  { id = "quantum", label = "Moteur quantique", icon = "quantum" },
  { id = "radar", label = "Radar", icon = "radar" },
  { id = "util", label = "Minage et utilitaires", icon = "mining" },
  { id = "cm", label = "Contre-mesures", icon = "armor" },
}
local GROUP_OF = { Shield = "shield", PowerPlant = "power", Cooler = "cooler", QuantumDrive = "quantum", Radar = "radar",
  WeaponMining = "util", MiningModifier = "util", TractorBeam = "util", SalvageHead = "util", WeaponDefensive = "cm" }
-- supports d'armes tenus par l'équipage
local CREW_SUB = { MannedTurret = true, BallTurret = true, TopTurret = true, BottomTurret = true, PDCTurret = true,
  MissileTurret = true, Utility = true }

------------------------------------------------------------------------ données
local function data()
  if S.ships and not S.ships._indexed then
    for cls, it in pairs(S.ships.items or {}) do it._cls = cls end
    S.ships._indexed = true
  end
  return S.ships
end

-- Armes de vaisseau : type (balistique, laser, distorsion) et famille (répéteur, canon, scattergun, gatling)
local WTYPE = { { "distortion", "dist" }, { "ballistic", "ball" }, { "massdriver", "ball" }, { "laser", "laser" },
  { "neutron", "laser" }, { "tachyon", "laser" }, { "plasma", "laser" } }
local WFAM = { { "scatter", "scatter" }, { "gatling", "gatling" }, { "repeater", "repeater" }, { "cannon", "cannon" },
  { "massdriver", "cannon" }, { "beam", "beam" }, { "rpod", "rockets" } }
Sh.WTYPE_FR = { ball = "Balistique", laser = "Laser", dist = "Distorsion" }
Sh.WFAM_FR = { repeater = "Répéteur", cannon = "Canon", scatter = "Scattergun", gatling = "Gatling", beam = "Rayon",
  rockets = "Roquettes" }
function Sh.weapon_kind(it)
  if not it or it.type ~= "WeaponGun" then return nil end
  if it._wk then return it._wk[1], it._wk[2] end
  local k = ((it._cls or "") .. " " .. (it.name or "")):lower()
  local wt, wf
  for _, e in ipairs(WTYPE) do if k:find(e[1], 1, true) then wt = e[2]; break end end
  if not wt then
    local d = (it.stats or {}).dmgTypes or {}
    wt = d.distortion and "dist" or (d.energy and "laser") or (d.physical and "ball") or nil
  end
  for _, e in ipairs(WFAM) do if k:find(e[1], 1, true) then wf = e[2]; break end end
  it._wk = { wt, wf }
  return wt, wf
end
local function weapon_label(it)
  local wt, wf = Sh.weapon_kind(it)
  local p = {}
  if wt then p[#p + 1] = ui.tr(Sh.WTYPE_FR[wt]) end
  if wf then p[#p + 1] = ui.tr(Sh.WFAM_FR[wf]) end
  return table.concat(p, " · ")
end
local function item(cls) return cls and S.ships and S.ships.items[cls] end

-- configuration courante d'un vaisseau : { swaps = { [chemin] = classe }, saved = { {name, swaps} } }
local function cfg_of(id)
  S.shipcfg = S.shipcfg or { ships = {} }
  S.shipcfg.ships = S.shipcfg.ships or {}
  local c = S.shipcfg.ships[id]
  if not c then c = { swaps = {}, saved = {} }; S.shipcfg.ships[id] = c end
  c.swaps, c.saved = c.swaps or {}, c.saved or {}
  return c
end
local function save_cfg() S.save_shipcfg() end

-- plan qui fabrique ce composant (via le GUID d'entité)
function Sh.bp_of(it)
  return it and it.guid and S.bpByEntity and S.bpByEntity[it.guid]
end
-- "owned" (plan possédé), "craft" (plan existant), "buy" (pas de plan)
local function craft_state(it)
  local bp = Sh.bp_of(it)
  if not bp then return "buy" end
  return S.is_owned(bp) and "owned" or "craft"
end
local DMG = { physical = "physique", energy = "énergie", distortion = "distorsion", thermal = "thermique",
  biochemical = "biochimique", stun = "étourdissant" }
local TRACK = { Infrared = "Infrarouge", Electromagnetic = "Électromagnétique", CrossSection = "Section transversale" }
local TYPEFR = { Turret = "Support d'arme", MissileLauncher = "Lance-missiles", WeaponGun = "Arme", WeaponMining = "Laser de minage", Missile = "Missile", Shield = "Bouclier",
  PowerPlant = "Générateur", Cooler = "Refroidisseur", QuantumDrive = "Moteur quantique", Radar = "Radar",
  TractorBeam = "Rayon tracteur", SalvageHead = "Tête de récupération", MiningModifier = "Module de minage" }
local CRAFT = { owned = { "✓ Plan", T.ok }, craft = { "Plan", T.accent }, buy = { "Achat", T.dim } }

-- Qualité des matériaux -------------------------------------------------
-- q = { [n° d'emplacement de la recette] = qualité 0-1000 } ; 500 = valeurs de base du jeu
function Sh.factors(bp, q)
  local out, order = {}, {}
  for i, s in ipairs(bp.slots or {}) do
    local qi = (q and q[i]) or 500
    local byKey, korder = {}, {}
    for _, m in ipairs(s.mods or {}) do
      local k = m.key or m.label
      if not byKey[k] then byKey[k] = {}; korder[#korder + 1] = k end
      table.insert(byKey[k], m)
    end
    for _, k in ipairs(korder) do
      local mods = byKey[k]
      local add = S.effect_additive(mods)
      local v = S.effect_value(mods, qi)
      local o = out[k]
      if not o then o = { key = k, v = add and 0 or 1, additive = add, label = mods[1].label }; out[k] = o; order[#order + 1] = o end
      if add then o.v = o.v + v else o.v = o.v * v end
    end
  end
  return out, order
end

-- copie du composant avec les effets de qualité appliqués à ses stats
function Sh.effective(it, f)
  if not (it and f) then return it end
  local function mul(k, v)
    local o = f[k]
    if not o or type(v) ~= "number" then return v end
    return o.additive and (v + o.v) or (v * o.v)
  end
  local e = {}
  for k, v in pairs(it) do e[k] = v end
  local s = {}
  for k, v in pairs(it.stats or {}) do s[k] = v end
  e.stats = s
  e.hp = mul("health_maxhealth", it.hp)
  e.pwrGen = mul("itemresource_powergeneration", it.pwrGen)
  -- bonus de fabrication du générateur, gardé à part (réduit de moitié s'il y a plusieurs générateurs)
  if it.pwrGen and e.pwrGen and f.itemresource_powergeneration and f.itemresource_powergeneration.additive then
    e.pwrBase, e.pwrBonus = it.pwrGen, e.pwrGen - it.pwrGen
  end
  e.coolGen = mul("itemresource_coolantgeneration", it.coolGen)
  if it.type == "Shield" then s.hp = mul("shield_maxhealth", s.hp) end
  if s.dps then s.dps = mul("weapon_damage", s.dps); s.alpha = mul("weapon_damage", s.alpha) end
  if it.type == "QuantumDrive" then s.speed = mul("quantum_speed", s.speed); s.fuelGm = mul("quantum_fuelrequirement", s.fuelGm) end
  -- laser de minage : la qualité (« Impact Force ») change sa puissance
  if s.mine then
    local m = {}
    for k, v in pairs(s.mine) do m[k] = v end
    m.power = mul("weapon_damage", m.power)
    s.mine = m
  end
  return e
end

local function q_set(q) return q and next(q) ~= nil end

Sh.EMPTY = "!vide"   -- valeur d'un emplacement retiré (composant déséquipé)

-- liste à plat des emplacements d'un vaisseau, avec la configuration appliquée
-- le composant entre-t-il dans ce port ? (type accepté et taille)
local function fits(ci, p)
  if not (ci and p) then return false end
  local okT = false
  for _, t in ipairs(p.types or {}) do if t == ci.type then okT = true end end
  return okT and (ci.size or 0) >= (p.min or 0) and (ci.size or 0) <= (p.max or 99)
end

-- sous-emplacements d'un support / lance-missiles : ceux du composant monté (s'il a été changé,
-- on garde les anciens sous-composants qui entrent encore, sinon son équipement par défaut)
local function kids_for(n, it, changed)
  if not (it and it.ports) then return n.kids end
  local old = {}
  for _, k in ipairs(n.kids or {}) do old[k.port] = k end
  local out, seen, used = {}, {}, {}
  for _, p in ipairs(it.ports) do
    local o = old[p.name]
    if changed and not (o and fits(item(o.item), p)) then
      -- noms de ports différents (ex. gimbal -> support fixe) : reprendre un ancien sous-composant qui entre
      for _, k in ipairs(n.kids or {}) do
        if not used[k] and fits(item(k.item), p) then o = k; break end
      end
    end
    if o then used[o] = true end
    local cand = o and o.item
    if changed and cand and not fits(item(cand), p) then cand = nil end
    if changed and not cand and it.defaults then cand = it.defaults[p.name] end
    out[#out + 1] = { port = p.name, item = cand, kids = o and o.kids }
    seen[p.name] = true
  end
  if not changed then
    for _, k in ipairs(n.kids or {}) do if not seen[k.port] then out[#out + 1] = k end end
  end
  return out
end

-- supports d'arme remplaçables (pas les tourelles d'équipage) et lance-missiles
local function holder_swappable(it)
  return it and ((it.type == "Turret" and (it.sub == "GunTurret" or it.sub == "NoseMounted" or it.sub == "CanardTurret"))
    or it.type == "MissileLauncher")
end
Sh.holder_swappable = holder_swappable

-- liste à plat des emplacements d'un vaisseau, avec la configuration appliquée
local function slots(ship, swaps, qual, modes)
  local out = {}
  qual = qual or {}
  modes = modes or {}
  local function walk(nodes, prefix, parentIt, parentSlot, crew, src)
    for _, n in ipairs(nodes or {}) do
      local path = prefix .. n.port
      local cls = swaps[path] or n.item
      if cls == Sh.EMPTY then cls = nil end   -- emplacement vidé par le joueur
      local it = item(cls)
      local def = item(n.item)
      local pdef
      for _, p in ipairs((parentIt and parentIt.ports) or {}) do if p.name == n.port then pdef = p end end
      local kind = def and def.type
      if not kind and pdef then
        for _, t in ipairs(pdef.types or {}) do if SWAP[t] then kind = t; break end end
        kind = kind or (pdef.types or {})[1]
      end
      local box = it or def
      local myCrew = crew
      if box and (box.type == "TurretBase" or box.type == "UtilityTurret" or (box.type == "Turret" and CREW_SUB[box.sub or ""])) then
        myCrew = true
      end
      if box and box.type == "Turret" and (box.name or ""):find("Remote") then myCrew = true end
      -- source des dégâts : pilote, tourelle habitée, tourelle téléguidée, PDC
      local mySrc = src
      if box and (box.type == "TurretBase" or box.type == "UtilityTurret") then mySrc = "manned"
      elseif box and box.type == "Turret" and box.sub == "PDCTurret" then mySrc = "pdc"
      elseif box and box.type == "Turret" and ((box.name or ""):find("Remote") or CREW_SUB[box.sub or ""]) then
        mySrc = (src == "manned") and "manned" or "remote"
      end
      local g
      if kind == "WeaponGun" then g = myCrew and "crew" or "pilot"
      elseif kind == "MissileLauncher" or kind == "Missile" then g = "missile"
      elseif kind then g = GROUP_OF[kind] end
      local baseIt = it
      local q = it and qual[path]
      local bp = q_set(q) and Sh.bp_of(it)
      if bp then it = Sh.effective(it, (Sh.factors(bp, q))) else q = nil end
      local hasBp = baseIt and Sh.bp_of(baseIt) ~= nil
      local sl = { path = path, port = n.port, node = n, cls = cls, def = n.item, it = it, base = baseIt, defIt = def, kind = kind,
        buy = (not hasBp) or modes[path] == "buy", q = q, crew = myCrew, src = mySrc or "pilot", group = g, pdef = pdef, parent = parentIt, holder = parentSlot, depth = prefix == "" and 0 or 1 }
      out[#out + 1] = sl
      walk(kids_for(n, baseIt, cls ~= n.item), path .. "/", baseIt or def, sl, myCrew, mySrc)
    end
  end
  walk(ship.loadout, "", nil, nil, false, "pilot")
  return out
end

-- mémoire du dernier calcul par vaisseau : l'écran est redessiné souvent, la configuration change rarement
do
  local raw = slots
  local memo = setmetatable({}, { __mode = "k" })
  slots = function(ship, swaps, qual, modes)
    local ser = require("lib.serialize").value
    local key = ser(swaps or {}) .. "|" .. ser(qual or {}) .. "|" .. ser(modes or {})
    local m = memo[ship]
    if not m or m.items ~= S.ships or m.bp ~= S.bpByEntity or m.n > 16 then
      m = { items = S.ships, bp = S.bpByEntity, n = 0, lists = {} }; memo[ship] = m
    end
    local list = m.lists[key]
    if not list then list = raw(ship, swaps, qual, modes); m.lists[key] = list; m.n = m.n + 1 end
    return list
  end
end

-- composants compatibles avec un emplacement
local function candidates(sl)
  local def = sl.defIt or (sl.kind and sl.pdef and { type = sl.kind, size = sl.pdef.max })
  if not def then return {} end
  local holder = holder_swappable(def)
  local types, lo, hi = { [def.type] = true }, def.size, def.size
  if sl.pdef then
    types = {}
    for _, t in ipairs(sl.pdef.types or {}) do types[t] = true end
    lo, hi = sl.pdef.min or def.size, sl.pdef.max or def.size
  end
  -- un même composant existe parfois en plusieurs variantes d'entité : on n'en garde qu'une
  -- (celle de l'équipement d'origine, sinon celle qui a un plan)
  local byKey = {}
  -- rayons tracteurs : pas dans la liste d'un emplacement d'arme (sauf si c'est l'équipement d'origine)
  local function tractor(cls, it) return it.type == "TractorBeam" or cls:lower():find("tractor") ~= nil end
  local slotTractor = sl.def and S.ships.items[sl.def] and tractor(sl.def, S.ships.items[sl.def])
  for cls, it in pairs(S.ships.items) do
    -- supports et lance-missiles : seulement les modèles génériques (VariPuck, supports fixes, MSD)
    -- ou celui d'origine ; ceux propres à un autre vaisseau ne s'y montent pas
    local generic = cls == sl.def or cls:find("^Mount_Gimbal_S%d+$") or cls:find("^Default_Fixed_Mount_S%d+$")
      or cls:find("^G?MRCK_S%d+_BEHR_[%a]+_S%d+$")
    local okType = types[it.type] and (SWAP[it.type] or (holder and holder_swappable(it) and generic))
    if okType and it.size and lo and it.size >= lo and it.size <= hi
      and (it.type ~= "WeaponGun" or it.sub == def.sub or not def.sub)
      and (it.type ~= "Turret" or it.sub == def.sub)
      and (slotTractor or not tractor(cls, it) or def.type == "TractorBeam") then
      local key = it.type .. "|" .. it.name .. "|" .. it.size .. "|" .. (it.grade or "")
      local cur = byKey[key]
      local score = (cls == sl.def and 4 or 0) + (cls == sl.cls and 2 or 0) + (Sh.bp_of(it) and 1 or 0)
      if not cur or score > cur.score or (score == cur.score and cls < cur.cls) then
        byKey[key] = { cls = cls, it = it, score = score }
      end
    end
  end
  local out = {}
  for _, v in pairs(byKey) do out[#out + 1] = v end
  return out
end
-- totaux de la configuration
local PWR_CAT = { Shield = "Boucliers", Cooler = "Refroidisseurs", QuantumDrive = "Quantique", Radar = "Radar",
  LifeSupportGenerator = "Support de vie", FlightController = "Propulseurs", WeaponGun = "Armes", WeaponMining = "Minage",
  TractorBeam = "Rayon tracteur", SalvageHead = "Récupération" }
local PWR_ORDER = { "Armes", "Propulseurs", "Boucliers", "Quantique", "Radar", "Support de vie", "Refroidisseurs", "Minage",
  "Rayon tracteur", "Récupération" }

local function totals(list)
  local t = { dpsPilot = 0, dpsCrew = 0, alpha = 0, msl = 0, mslN = 0, shield = 0, regen = 0, pwrGen = 0, pwrUse = 0,
    cool = 0, em = 0, ir = 0, h2 = 0, src = {}, pwr = {}, cm = { decoy = 0, noise = 0 }, alphaAll = 0, dpsAll = 0 }
  for _, sl in ipairs(list) do
    local it, s = sl.it, sl.it and sl.it.stats or {}
    if it then
      if it.type == "WeaponGun" then
        if sl.crew then t.dpsCrew = t.dpsCrew + (s.dps or 0) else t.dpsPilot = t.dpsPilot + (s.dps or 0); t.alpha = t.alpha + (s.alpha or 0) end
        local e = t.src[sl.src] or { alpha = 0, dps = 0, n = 0 }
        t.src[sl.src] = e
        e.alpha, e.dps, e.n = e.alpha + (s.alpha or 0), e.dps + (s.dps or 0), e.n + 1
        t.alphaAll, t.dpsAll = t.alphaAll + (s.alpha or 0), t.dpsAll + (s.dps or 0)
      elseif it.type == "Missile" then t.msl = t.msl + (s.dmg or 0); t.mslN = t.mslN + 1
      elseif it.type == "Shield" then
        t.shield = t.shield + (s.hp or 0); t.regen = t.regen + (s.regen or 0)
        t.shieldIt = t.shieldIt or it
      elseif it.type == "FlightController" then t.flight = s
      elseif it.type == "QuantumDrive" then t.qd = s
      elseif it.type == "QuantumFuelTank" then t.qtank = (t.qtank or 0) + (s.scu or 0)
      elseif it.type == "FuelTank" then t.h2 = t.h2 + (s.scu or 0)
      elseif it.type == "Armor" then t.armor = { hp = it.hp, s = s }
      elseif it.type == "Radar" then t.radar = it
      elseif it.type == "WeaponDefensive" then
        local nm = (it.name or ""):lower()
        if nm:find("noise") then t.cm.noise = t.cm.noise + (s.ammo or 0) else t.cm.decoy = t.cm.decoy + (s.ammo or 0) end
      end
      if it.pwrGen then t.pwrGen = t.pwrGen + it.pwrGen end
      local cat = PWR_CAT[it.type]
      if it.pwr and cat then
        t.pwr[cat] = (t.pwr[cat] or 0) + it.pwr
        if it.type ~= "WeaponGun" and it.type ~= "WeaponMining" and it.type ~= "FlightController" then t.pwrUse = t.pwrUse + it.pwr end
      end
      if it.coolGen then t.cool = t.cool + it.coolGen end
      t.em = t.em + (it.em or 0); t.ir = t.ir + (it.ir or 0)
    end
  end
  -- le blindage multiplie les signatures
  local sm = t.armor and t.armor.s.sigMul
  if sm then t.ir, t.em = t.ir * (sm[1] or 1), t.em * (sm[2] or 1) end
  return t
end

-- texte court des stats principales d'un composant
function Sh.key_stats(it)
  local s = it and it.stats or {}
  if not it then return "" end
  local t = it.type
  if t == "WeaponGun" or t == "WeaponMining" then
    local parts = {}
    if s.dps then parts[#parts + 1] = ui.fmt(s.dps, 0) .. L(" DPS") end
    if s.alpha then parts[#parts + 1] = ui.fmt(s.alpha, 1) .. L(" par coup") end
    if s.range then parts[#parts + 1] = ui.fmt(s.range / 1000, 1) .. " km" end
    if s.dmgTypes and t ~= "WeaponGun" then
      local k = {}
      for d in pairs(s.dmgTypes) do k[#k + 1] = ui.tr(DMG[d] or d) end
      table.sort(k); parts[#parts + 1] = table.concat(k, "+")
    end
    return table.concat(parts, "  ·  ")
  elseif t == "Missile" then
    return ui.fmt(s.dmg, 0) .. L(" dégâts") .. "  ·  " .. ui.tr(TRACK[s.track or ""] or s.track or "?") .. "  ·  " .. ui.fmt(s.speed, 0) .. " m/s"
  elseif t == "Shield" then
    return ui.fmt(s.hp, 0) .. L(" PV") .. "  ·  " .. ui.fmt(s.regen, 0) .. L(" PV/s")
  elseif t == "PowerPlant" then
    return ui.fmt(it.pwrGen, 0) .. L(" segments")
  elseif t == "Cooler" then
    return ui.fmt(it.coolGen, 0) .. L(" refroid.")
  elseif t == "QuantumDrive" then
    return ui.fmt(s.speed, 0) .. " km/s  ·  " .. L("préparation ") .. ui.fmt(s.spool, 1) .. " s"
      .. (s.fuelGm and ("  ·  " .. s.fuelGm .. L(" mSCU/Gm")) or "")
  elseif t == "Radar" then
    local a = 0
    for _, v in ipairs(s.sens or {}) do a = math.max(a, v) end
    return L("sensibilité ") .. ui.pct(a, 0)
  end
  if t == "MissileLauncher" then
    local p = (it.ports or {})[1]
    return #(it.ports or {}) .. L(" missile(s)") .. (p and (" S" .. (p.max or "?")) or "")
  elseif t == "Turret" then
    local p = (it.ports or {})[1]
    return p and (L("arme ") .. "S" .. (p.min or "?") .. ((p.max and p.max ~= p.min) and ("–S" .. p.max) or "")) or ""
  end
  return it.pwr and (ui.fmt(it.pwr, 1) .. L(" énergie")) or ""
end

local function class_col(it)
  local ci = it and X.CLASS[it.cls or ""]
  return ci and Icons.COLORS[ci[2]] or T.text
end
local function meta(it)
  local m = {}
  if it.size then m[#m + 1] = "S" .. it.size end
  if it.type == "WeaponGun" then
    local wl = weapon_label(it)
    if wl ~= "" then m[#m + 1] = wl end
  elseif it.type == "Missile" then
    local k = (it.stats or {}).track
    if k then m[#m + 1] = ui.tr(TRACK[k] or k) end
  elseif it.grade and SWAP[it.type] then m[#m + 1] = L("Grade ") .. it.grade end
  local ci = X.CLASS[it.cls or ""]
  if ci then m[#m + 1] = ui.tr(ci[1]) end
  if it.mfr then m[#m + 1] = it.mfr end
  return table.concat(m, "  ·  ")
end

------------------------------------------------------------------------ affichage
function Sh.select(id) Sh.sel = id; Sh.picker = nil; Sh.cfgName = "" end

-- Hangar ---------------------------------------------------------------
local function copy(t) local o = {}; for k, v in pairs(t or {}) do o[k] = type(v) == "table" and copy(v) or v end; return o end

function Sh.save_current(id, name)
  local c = cfg_of(id)
  local entry
  for _, sv in ipairs(c.saved) do if sv.name == name then entry = sv end end
  if not entry then entry = { name = name }; c.saved[#c.saved + 1] = entry end
  entry.swaps, entry.qual, entry.mode, entry.at = copy(c.swaps), copy(c.qual), copy(c.mode), os.date("%Y-%m-%d %H:%M")
  entry.pips = c.pips and copy(c.pips) or nil
  c.active = name
  save_cfg()
end

function Sh.load_saved(id, sv)
  local c = cfg_of(id)
  c.swaps, c.qual, c.mode, c.active = copy(sv.swaps), copy(sv.qual), copy(sv.mode), sv.name
  c.pips = sv.pips and copy(sv.pips) or nil
  c.qname = nil
  Sh.cfgName = sv.name
  save_cfg()
end

-- toutes les configurations enregistrées, tous vaisseaux confondus
local function hangar_rows()
  local out = {}
  local byId = {}
  for _, s2 in ipairs(data().ships) do byId[s2.id] = s2 end
  for id, c in pairs((S.shipcfg or {}).ships or {}) do
    local ship = byId[id]
    if ship then
      for _, sv in ipairs(c.saved or {}) do
        out[#out + 1] = { ship = ship, sv = sv, id = id }
      end
    end
  end
  table.sort(out, function(a, b)
    if a.ship.name ~= b.ship.name then return a.ship.name < b.ship.name end
    return a.sv.name < b.sv.name
  end)
  return out
end

local function hangar_list(x, y, w, h)
  local rows = hangar_rows()
  if #rows == 0 then
    ui.wrap("Ton hangar est vide.\n\nChoisis un vaisseau, change ses composants et leurs qualités, puis donne un nom et clique « Enregistrer au hangar ».",
      x + 8, y + 8, w - 16, T.dim)
    return
  end
  local summ = Sh.summary_of
  ui.scroll_begin("ship_hangar", x, y, w, h)
  local yy = y
  local del
  for i, r in ipairs(rows) do
    if W.search_match(r.ship.name, Sh.q) or W.search_match(r.sv.name, Sh.q) then
      local sel = Sh.sel == r.id and cfg_of(r.id).active == r.sv.name
      local hov = ui.hover(x, yy, w, 58)
      ui.rect(x, yy, w, 58, sel and T.sel or (hov and T.hover or T.panel2), 4)
      if sel then ui.rect(x, yy + 4, 3, 50, T.accent) end
      ui.text(r.sv.name, x + 10, yy + 4, T.text, "bold", w - 112)
      ui.text(r.ship.name, x + 10, yy + 22, T.accent, "small", w - 50)
      local st = summ and summ(r.ship, r.sv) or ""
      ui.text(st, x + 10, yy + 38, T.dim, "small", w - 20)
      local sendB = ui.button("→ Craft", x + w - 96, yy + 4, 62, 22, { font = "small", color = T.accent })
      if sendB and Sh.app then
        local lst = slots(r.ship, r.sv.swaps or {}, r.sv.qual or {}, r.sv.mode or {})
        Sh.send_to_queue(lst, Sh.app, Sh.group_name(r.ship, cfg_of(r.id), r.sv.name))
      elseif ui.button("✕", x + w - 30, yy + 4, 24, 22, { font = "small", color = T.dim }) then del = r
      elseif ui.clicked(x, yy, w - 100, 58) then
        Sh.select(r.id); Sh.load_saved(r.id, r.sv); ui.scroll_reset("ship_slots")
      end
      yy = yy + 62
    end
  end
  ui.scroll_end(yy - y)
  if del then
    local c = cfg_of(del.id)
    for j, sv in ipairs(c.saved) do if sv == del.sv then table.remove(c.saved, j); break end end
    if c.active == del.sv.name then c.active = nil end
    save_cfg()
  end
end

local function ship_list(x, y, w, h)
  local cy = ui.panel(x, y, w, h, "Vaisseaux")
  Sh.q = ui.input("ships_q", x + 12, cy, w - 24, 28, Sh.q, { placeholder = "Rechercher un vaisseau…" })
  -- onglets : vaisseaux / véhicules au sol / mon hangar
  local nH = 0
  for _, c in pairs((S.shipcfg or {}).ships or {}) do nH = nH + #(c.saved or {}) end
  local tabs = { { "ship", L("Vaisseaux") }, { "ground", L("Au sol") }, { "hangar", L("Mon hangar") .. " (" .. nH .. ")" } }
  local tw = math.floor((w - 24 - 8) / 3)
  for i, tb in ipairs(tabs) do
    if ui.button(tb[2], x + 12 + (i - 1) * (tw + 4), cy + 36, tw, 28, { active = Sh.kind == tb[1], font = "small" }) then
      Sh.kind = tb[1]; ui.scroll_reset("ships_list")
    end
  end
  if Sh.kind == "hangar" then
    hangar_list(x + 8, cy + 72, w - 16, h - (cy - y) - 80)
    return
  end
  local rows = {}
  for _, s in ipairs(data().ships) do
    if s.kind == Sh.kind and (W.search_match(s.name, Sh.q) or W.search_match(s.role or "", Sh.q)) then rows[#rows + 1] = s end
  end
  local r = W.table("ships_list", x + 8, cy + 72, w - 16, h - (cy - y) - 80, {
    { label = "Vaisseau", w = 0.62, text = function(s) return s.name end, sort = function(s) return s.name end },
    { label = "Rôle", w = 0.38, text = function(s) return s.role or "—", T.dim end, sort = function(s) return s.role or "" end },
  }, rows, { selected = function(s) return s.id == Sh.sel end })
  if r then Sh.select(r.id); ui.scroll_reset("ship_slots") end
end

function Sh.summary_of(ship, sv)
  local t = totals(slots(ship, sv.swaps or {}, sv.qual or {}, sv.mode or {}))
  return L("DPS ") .. ui.fmt(t.dpsPilot + t.dpsCrew, 0) .. "  ·  " .. L("bouclier ") .. ui.fmt(t.shield, 0)
    .. "  ·  " .. (t.qd and (ui.fmt(t.qd.speed, 0) .. " km/s") or "")
end

local function stat_tile(label, value, sub, x, y, w, col)
  ui.rect(x, y, w, 52, T.panel2, 4)
  ui.text(label, x + 10, y + 5, T.dim, "small", w - 20)
  ui.text(value, x + 10, y + 21, col or T.text, "bold", w - 20)
  if sub then ui.text(sub, x + 10, y + 38, T.dim, "small", w - 20) end
end

local function summary(t, x, y, w)
  local n = 6
  local tw = math.floor((w - (n - 1) * 8) / n)
  local function tx(i) return x + (i - 1) * (tw + 8) end
  stat_tile("DPS pilote", ui.fmt(t.dpsPilot, 0), t.dpsCrew > 0 and (L("équipage ") .. ui.fmt(t.dpsCrew, 0)) or
    (L("par salve ") .. ui.fmt(t.alpha, 0)), tx(1), y, tw, T.bad)
  stat_tile("Missiles", ui.fmt(t.msl, 0), t.mslN > 0 and (t.mslN .. L(" missile(s)")) or nil, tx(2), y, tw)
  stat_tile("Bouclier", ui.fmt(t.shield, 0) .. L(" PV"), ui.fmt(t.regen, 0) .. L(" PV/s"), tx(3), y, tw, T.accent2)
  stat_tile("Énergie", ui.fmt(t.pwrGen, 0) .. L(" segments"),
    L("demande max ") .. ui.fmt(t.pwrUse, 1), tx(4), y, tw)
  stat_tile("Refroidissement", ui.fmt(t.cool, 0), nil, tx(5), y, tw)
  stat_tile("Quantique", t.qd and (ui.fmt(t.qd.speed, 0) .. " km/s") or "—",
    t.qd and ((t.qtank and t.qd.fuelGm and t.qd.fuelGm > 0) and (L("portée ") .. ui.fmt(t.qtank * 1000 / t.qd.fuelGm, 0) .. " Gm  ·  ")
      or "") .. L("préparation ") .. ui.fmt(t.qd.spool, 1) .. " s" or nil, tx(6), y, tw)
  local y2 = y + 60
  local f = t.flight
  stat_tile("SCM / boost / NAV", f and (ui.fmt(f.scm, 0) .. " / " .. ui.fmt(f.boostFwd, 0) .. " / " .. ui.fmt(f.nav, 0) .. " m/s") or "—",
    nil, tx(1), y2, tw * 2 + 8)
  stat_tile("Tangage / lacet / roulis", f and (ui.fmt(f.pitch, 0) .. " / " .. ui.fmt(f.yaw, 0) .. " / " .. ui.fmt(f.roll, 0) .. " °/s") or "—",
    f and (L("boost ") .. ui.fmt(f.boostPitch, 0) .. " / " .. ui.fmt(f.boostYaw, 0) .. " / " .. ui.fmt(f.boostRoll, 0)) or nil,
    tx(3), y2, tw * 2 + 8)
  local a = t.armor
  stat_tile("Blindage", a and (ui.fmt(a.hp, 0) .. L(" PV")) or "—",
    a and a.s.dmgMul and (L("physique ") .. ui.pct((a.s.dmgMul[1] or 1) - 1, 0) .. L(" · énergie ") .. ui.pct((a.s.dmgMul[2] or 1) - 1, 0)) or nil,
    tx(5), y2, tw * 2 + 8)
  return y2 + 60
end

-- regroupe les missiles d'un même lance-missiles sur une ligne
local rows_raw
local rowsMemo = setmetatable({}, { __mode = "k" })
local function rows_of(list)
  local e = rowsMemo[list]
  if not e then e = { groups = rows_raw(list), merged = {} }; rowsMemo[list] = e end
  return e.groups, e.merged
end
rows_raw = function(list)
  local groups, byRack = {}, {}
  for _, g in ipairs(GROUPS) do groups[g.id] = {} end
  for _, sl in ipairs(list) do
    local g = sl.group
    if g and groups[g] then
      local k = sl.kind
      if k == "MissileLauncher" then
        local row = { rack = sl, kids = {} }
        byRack[sl.path] = row
        groups.missile[#groups.missile + 1] = row
      elseif k == "Missile" then
        local row = byRack[sl.path:match("^(.*)/[^/]+$") or ""]
        if row then row.kids[#row.kids + 1] = sl else groups.missile[#groups.missile + 1] = { slot = sl } end
      elseif k and (SWAP[k] or k == "WeaponDefensive") then
        local h = sl.holder
        local hit = h and (h.it or h.defIt)
        groups[g][#groups[g] + 1] = { slot = sl, holder = holder_swappable(hit) and h or nil }
      end
    end
  end
  return groups
end

-- regroupe les lignes identiques (même composant, même qualité, même support) : « 4 × CF-447 »
local function merge_rows(rows)
  local ser = require("lib.serialize").value
  local function sk(sl) return (sl.cls or "-") .. "/" .. ser(sl.q or {}) .. "/" .. (sl.buy and "b" or "") end
  local out, byKey = {}, {}
  for _, row in ipairs(rows) do
    local key
    if row.rack then
      local ks = {}
      for _, k in ipairs(row.kids) do ks[#ks + 1] = sk(k) end
      key = "r|" .. (row.rack.cls or "-") .. "|" .. table.concat(ks, ",")
    elseif row.slot then
      local sl = row.slot
      local sz = sl.pdef and sl.pdef.max or (sl.defIt and sl.defIt.size) or "?"
      key = "s|" .. sk(sl) .. "|" .. tostring(sz) .. "|" .. (row.holder and ((row.holder.it or row.holder.defIt or {}).name or row.holder.cls or "-") or "")
    end
    local m = key and byKey[key]
    if m then
      for _, k in ipairs(row.kids or { row.slot }) do m.kids[#m.kids + 1] = k end
      local h = row.rack or row.holder
      if h then m.holders[#m.holders + 1] = h end
      m.count = m.count + 1
    else
      m = { kids = {}, holders = {}, count = 1, rack = row.rack, holder = row.holder }
      for _, k in ipairs(row.kids or { row.slot }) do m.kids[#m.kids + 1] = k end
      local h = row.rack or row.holder
      if h then m.holders[1] = h end
      out[#out + 1] = m
      if key then byKey[key] = m end
    end
  end
  return out
end

local function open_picker(list)
  Sh.picker = { slots = list, q = "" }
  ui.state.focus = nil
  ui.scroll_reset("ship_pick")
end

local function q_label(q, bp)
  if not q_set(q) then return L("Q 500") end
  local lo, hi
  for _, v in pairs(q) do lo = math.min(lo or v, v); hi = math.max(hi or v, v) end
  -- emplacements de la recette sans qualité choisie = 500
  for i, s2 in ipairs(bp and bp.slots or {}) do
    if #(s2.mods or {}) > 0 and q[i] == nil then lo = math.min(lo, 500); hi = math.max(hi, 500) end
  end
  return lo == hi and (L("Q ") .. lo) or (L("Q ") .. lo .. "–" .. hi)
end

local function slot_row(row, x, y, w, swaps, qual, modes)
  local sl = row.slot or (row.kids and row.kids[1])
  local holder = row.rack or row.holder
  local holders = (row.holders and #row.holders > 0) and row.holders or (holder and { holder }) or nil
  local h = 38
  local hov = ui.hover(x, y, w, h)
  ui.rect(x, y, w, h, hov and T.hover or T.panel2, 4)
  local it = sl and sl.it
  local n = row.kids and #row.kids or 1
  local changed = false
  for _, k in ipairs(row.kids or { sl }) do if k.cls ~= k.def or k.q then changed = true end end
  for _, hd in ipairs(holders or {}) do if hd.cls ~= hd.def then changed = true end end
  if changed then ui.rect(x, y + 3, 3, h - 6, T.warn) end           -- liseré : modifié
  -- taille de l'emplacement
  local sz = sl and (sl.pdef and sl.pdef.max or (sl.defIt and sl.defIt.size)) or "?"
  ui.rect(x + 6, y + 7, 40, 24, T.bg, 3)
  ui.text("S" .. tostring(sz), x + 6, y + 10, T.accent, "bold", 40, "center")
  local nameTxt = it and ((n > 1 and (n .. " × ") or "") .. it.name) or (L("— vide —") .. (n > 1 and ("  (" .. n .. ")") or ""))
  ui.text(nameTxt, x + 56, y + 3, it and class_col(it) or T.dim, nil, w * 0.36)
  local sub = it and meta(it) or ""
  local hit = holder and (holder.it or holder.defIt)
  if hit then sub = ((#holders > 1) and (#holders .. " × ") or "") .. hit.name .. (sub ~= "" and ("  ·  " .. sub) or "") end
  ui.text(sub, x + 56, y + 20, T.dim, "small", w * 0.36)
  -- colonnes de droite : [support] [qualité] [plan] [↺]
  local rx = x + w - 36
  local bx = rx - 84                                                   -- état du plan
  local qx = bx - 80                                                   -- qualité
  local hx = qx - 102                                                  -- support / lance-missiles
  local sx = x + 56 + w * 0.38
  ui.text(it and Sh.key_stats(it) or "", sx, y + 11, sl and sl.q and T.accent2 or T.text, "small", hx - sx - 8)
  local cs = it and SWAP[it.type] and craft_state(sl.base or it)
  if cs then
    local c = CRAFT[cs]
    if cs ~= "buy" then
      -- plan connu : clic = fabriquer <-> acheter
      local buying = sl.buy
      if ui.button(buying and "Acheter" or c[1], bx + 6, y + 8, 72, 22,
          { font = "small", color = buying and T.accent2 or c[2], border = buying and T.accent2 or nil }) then
        for _, k in ipairs(row.kids or { sl }) do modes[k.path] = (not buying) and "buy" or nil end
        save_cfg()
      end
    else
      ui.text(c[1], bx, y + 11, c[2], "small", 78, "right")
    end
    if cs ~= "buy" and not sl.buy then
      if ui.button(q_label(sl.q, Sh.bp_of(sl.base or it)), qx, y + 8, 72, 22, { font = "small", color = sl.q and T.accent2 or T.dim,
          border = sl.q and T.accent2 or nil }) then
        -- ligne regroupée : la qualité choisie s'applique à tous les exemplaires
        local others = {}
        for _, k in ipairs(row.kids or {}) do if k.path ~= sl.path then others[#others + 1] = k.path end end
        Sh.picker = { mode = "quality", slot = sl, others = others }
        ui.state.focus = nil
      end
    end
  end
  if holder and holder_swappable(holder.defIt or holder.it) then
    local lab = (hit and hit.type == "MissileLauncher") and "Lance-missiles" or "Support"
    if holder.cls ~= holder.def then lab = lab .. " ✓" end
    if ui.button(lab, hx, y + 8, 96, 22, { font = "small", color = T.dim }) then open_picker(holders) end
  end
  if changed then
    if ui.button("↺", rx + 4, y + 9, 26, 20, { font = "small", color = T.warn }) then
      for _, k in ipairs(row.kids or { sl }) do swaps[k.path] = nil; qual[k.path] = nil end
      for _, hd in ipairs(holders or {}) do swaps[hd.path] = nil end
      save_cfg()
      return h
    end
  end
  local swappable = sl and SWAP[sl.kind or ""]
  if swappable and ui.clicked(x, y, hx - x, h) then
    open_picker(row.kids or { sl })
  end
  return h
end

-- composants changés par rapport à l'origine -> { {it, n, bp} }
-- composant changé (ou dont on a choisi la qualité) qu'il faut se procurer ?
local function wanted(sl)
  return sl.it and (sl.cls ~= sl.def or sl.q) and (SWAP[sl.it.type] or holder_swappable(sl.it))
end

-- à fabriquer : plan connu et mode « Fabriquer »
function Sh.changes(list)
  local acc, order = {}, {}
  for _, sl in ipairs(list) do
    if wanted(sl) and SWAP[sl.it.type] and not sl.buy then
      local sig = sl.cls
      if sl.q then
        local ks = {}
        for i, v in pairs(sl.q) do ks[#ks + 1] = i .. "=" .. v end
        table.sort(ks); sig = sig .. "|" .. table.concat(ks, ",")
      end
      local e = acc[sig]
      if not e then e = { it = sl.base or sl.it, n = 0, bp = Sh.bp_of(sl.it), q = sl.q }; acc[sig] = e; order[#order + 1] = e end
      e.n = e.n + 1
    end
  end
  return order
end

-- à acheter : pas de plan, ou mode « Acheter » -> { {cls, it, n} }
function Sh.buy_list(list)
  local acc, order = {}, {}
  for _, sl in ipairs(list) do
    if wanted(sl) and sl.buy then
      local e = acc[sl.cls]
      if not e then e = { cls = sl.cls, it = sl.base or sl.it, n = 0 }; acc[sl.cls] = e; order[#order + 1] = e end
      e.n = e.n + 1
    end
  end
  table.sort(order, function(a, b) return a.it.name < b.it.name end)
  return order
end

-- nom court d'un vaisseau (sans le fabricant) : « Anvil Paladin » -> « Paladin »
local function short_name(ship)
  local nm = ship.name
  local first = (ship.mfr or ""):match("^(%S+)")
  if first and nm:sub(1, #first + 1) == first .. " " then nm = nm:sub(#first + 2) end
  return nm
end

-- nom du setup dans la file de craft : nom de la configuration enregistrée,
-- sinon un nom générique « Paladin #1 », « Paladin #2 »… (gardé tant que ce setup est dans la file)
function Sh.group_name(ship, c, svName)
  local sh = short_name(ship)
  if svName then
    return svName:lower():find(sh:lower(), 1, true) and svName or (sh .. " · " .. svName)
  end
  local used = {}
  for _, g in ipairs(S.queue_groups()) do if g.name then used[g.name] = true end end
  if c.qname and used[c.qname] then return c.qname end
  local k = 1
  while used[sh .. " #" .. k] do k = k + 1 end
  c.qname = sh .. " #" .. k
  save_cfg()
  return c.qname
end

-- envoie un setup à la file : plans à fabriquer + articles à acheter, sous un même groupe
local function send_to_queue(list, app, grp)
  local craft, buy = {}, {}
  for _, e in ipairs(Sh.changes(list)) do
    if e.bp then craft[#craft + 1] = { name = e.bp.name, n = e.n, q = e.q } end
  end
  for _, e in ipairs(Sh.buy_list(list)) do buy[#buy + 1] = { cls = e.cls, name = e.it.name, n = e.n } end
  S.queue_set_group(grp, craft, buy)
  app.toast(L("Envoyé à la file de craft : ") .. grp .. "  ·  " .. #craft .. L(" plan(s)") .. (#buy > 0 and ("  ·  " .. #buy .. L(" à acheter")) or ""))
end
Sh.send_to_queue = send_to_queue

-- Tableau de bord du vaisseau (cartes) ------------------------------------
local function card(x, y, w, h, title, icon)
  ui.rect(x, y, w, h, T.panel2, 6)
  ui.outline(x, y, w, h, T.line, 6)
  if icon then Icons.draw(icon, x + 16, y + 15, 7, T.accent) end
  ui.text(ui.upper(title), x + (icon and 30 or 12), y + 7, T.accent, "small", w - 40)
  return y + 30
end
local function big(value, label, x, y, w, col)
  ui.rect(x, y, w, 50, T.bg, 4)
  ui.text(value, x + 10, y + 4, col or T.text, "bold", w - 16)
  ui.text(label, x + 10, y + 30, T.dim, "small", w - 16)
end
local function kv(label, value, x, y, w, col)
  ui.text(label, x, y, T.dim, "small", w * 0.36)
  ui.text(value, x + w * 0.36, y, col or T.text, "small", w * 0.64, "right")
end
local function pct(v) return ui.fmt(v * 100, 0) .. " %" end
local function signed(v) return (v >= 0 and "+" or "") .. ui.fmt(v * 100, 0) .. " %" end

-- Énergie : état des pastilles ------------------------------------------
local KIND_FR = { weapon = "Armes", engine = "Moteurs", shield = "Bouclier", cooler = "Refroid.", radar = "Radar",
  life = "Vie", qdrive = "Quant.", mining = "Minage", tractor = "Tracteur", salvage = "Récup.", emp = "IEM", qed = "QED" }

-- répartition en cours : manuelle (enregistrée dans la config) ou automatique
local pwMemo = setmetatable({}, { __mode = "k" })
function Sh.power_state(ship, list, c)
  local key = require("lib.serialize").value(c.pips or {})
  local e = pwMemo[list]
  if e and e.key == key and e.mods == data().powerMods then return e.res end
  local res = Sh.power_state_raw(ship, list, c)
  pwMemo[list] = { key = key, mods = data().powerMods, res = res }
  return res
end
function Sh.power_state_raw(ship, list, c)
  Pw.powerMods = data().powerMods
  local m = Pw.columns(ship, list)
  local mode = (c.pips and c.pips.mode) or "SCM"
  local a
  if c.pips and c.pips.manual then
    a = { mode = mode, seg = {}, wsel = c.pips.wsel or 0 }
    for _, col in ipairs(m.cols) do
      local n = (c.pips.seg or {})[col.key]
      if n then a.seg[col.key] = Pw.snap(col, math.min(col.units, n)) end
    end
    if m.pool then a.wsel = math.min(a.wsel, m.pool.size) else a.wsel = 0 end
    -- composants changés : si la répartition dépasse la production, on repart de l'automatique
    if Pw.used(m, a) > m.total then a = Pw.auto(m, mode) end
  else
    a = Pw.auto(m, mode)
  end
  return { m = m, a = a, r = Pw.compute(m, a), manual = c.pips and c.pips.manual }
end

local function pips_changed(c, a)
  c.pips = { mode = a.mode, manual = true, wsel = a.wsel, seg = copy(a.seg) }
  save_cfg()
end

function Sh.power_card(ship, pw, c, x, y, w, h, app)
  local m, a, r = pw.m, pw.a, pw.r
  local cy = card(x, y, w, h, "Énergie", "power")
  -- en-tête : total, mode, automatique
  local over = r.used > m.total
  ui.text(r.used .. " / " .. ui.fmt(m.total, 0), x + 12, cy - 4, over and T.bad or T.text, "big", 120)
  local sub = L("pastilles utilisées")
  if #m.plants > 1 then
    local sh = {}
    for i in ipairs(m.plants) do sh[i] = ui.fmt(m.plantShare[i], 0) end
    sub = sub .. "  ·  " .. table.concat(sh, " + ")
  end
  ui.text(sub, x + 12, cy + 26, T.dim, "small", 300)
  local bx = x + 150
  for _, md in ipairs({ "SCM", "NAV" }) do
    if ui.button(md, bx, cy - 2, 52, 26, { font = "small", active = a.mode == md }) and a.mode ~= md then
      c.pips = { mode = md }; save_cfg()
    end
    bx = bx + 56
  end
  if ui.button("Auto", bx, cy - 2, 60, 26, { font = "small", active = not pw.manual }) and pw.manual then
    c.pips = { mode = a.mode }; save_cfg()
  end
  -- refroidissement et signatures
  local rx = x + w - 214
  local cr = r.coolRatio
  local ccol = cr > 1 and T.bad or (cr > 0.9 and T.warn or T.ok)
  ui.text(L("Refroidissement ") .. (cr == math.huge and "—" or ui.fmt(cr * 100, 0) .. " %"), rx, cy - 4, ccol, "small", 200, "right")
  ui.bar(rx + 40, cy + 14, 160, 6, math.min(1, cr == math.huge and 1 or cr), ccol)
  ui.text("EM " .. ui.fmt(r.em / 1000, 1) .. "k   IR " .. ui.fmt(r.ir / 1000, 1) .. "k", rx, cy + 24, T.dim, "small", 200, "right")

  -- colonnes de pastilles (le minimum d'un composant = un seul bloc, marqué de sa taille)
  local cols = {}
  if m.pool then
    local bl = {}
    for i = 1, m.pool.size do bl[i] = { size = 1, from = i - 1 } end
    cols[1] = { key = "weapon", kind = "weapon", units = m.pool.size, limit = m.pool.points, blocks = bl }
  end
  for _, col in ipairs(m.cols) do cols[#cols + 1] = col end
  local n = math.max(1, #cols)
  local top, bottom = cy + 48, y + h - 38
  local cw = math.max(30, math.min(56, math.floor((w - 24) / n)))
  local maxU = 1
  for _, col in ipairs(cols) do maxU = math.max(maxU, col.units) end
  local unit = math.max(7, math.min(18, math.floor((bottom - top - 30) / maxU)))
  local hoverName
  for i, col in ipairs(cols) do
    local cx = x + 12 + (i - 1) * cw
    local okMode = Pw.allowed(col.kind, a.mode)
    local set = col.key == "weapon" and (a.wsel or 0) or (a.seg[col.key] or 0)
    local pw2 = cw - 12
    local base = bottom - 16
    for bi, b in ipairs(col.blocks) do
      local by = base - (b.from + b.size) * unit
      local bh = b.size * unit - 2
      local disabled = col.limit and b.from >= col.limit
      local on = b.from + b.size <= set
      local fill
      if not okMode or disabled then fill = T.line
      elseif on then fill = T.accent
      else fill = T.bg end
      ui.rect(cx + 6, by, pw2, bh, fill, 2)
      ui.outline(cx + 6, by, pw2, bh, b.crit and T.accent2 or T.line, 2, b.crit and 0.9 or 0.6)
      if b.crit and b.size > 1 then
        ui.text(tostring(b.size), cx + 6, by + bh / 2 - 8, on and T.bg or T.dim, "small", pw2, "center")
      end
      if okMode and not disabled and ui.hover(cx + 2, by - 1, pw2 + 8, bh + 2) then
        ui.outline(cx + 4, by - 1, pw2 + 4, bh + 2, T.text, 2)
        if ui.clicked(cx + 2, by - 1, pw2 + 8, bh + 2) then
          local nb = { mode = a.mode, seg = copy(a.seg), wsel = a.wsel }
          if Pw.click(m, nb, col, bi) then pips_changed(c, nb)
          else app.toast("Pas assez de pastilles libres") end
        end
      end
    end
    -- nombre de pastilles au-dessus de la colonne
    if okMode and set > 0 then
      ui.text(tostring(set), cx, base - set * unit - 18, T.accent, "small", cw, "center")
    end
    -- étiquette et effet
    local frac
    if col.key == "weapon" then frac = r.poolRatio
    elseif col.kind == "shield" then frac = r.shieldRegenMax > 0 and r.shieldRegen / r.shieldRegenMax or 0
    else frac = (r.cols[col.key] or {}).frac or 0 end
    local lab = KIND_FR[col.kind] or col.kind
    if col.kind == "shield" and #col.members > 1 then lab = L("Boucliers") end
    ui.text(lab, cx - 2, bottom - 12, okMode and T.text or T.dim, "small", cw + 4, "center")
    ui.text(okMode and (ui.fmt(frac * 100, 0) .. "%") or "—", cx, bottom + 4, frac > 0 and T.dim or T.bad, "small", cw, "center")
    if ui.hover(cx, top, cw, bottom - top + 20) then
      if col.key == "weapon" then
        hoverName = L("Réserve des armes : ") .. r.wsel .. " / " .. col.limit .. L(" pastilles utiles (") .. col.units .. ")"
      else
        local parts = {}
        local act = Pw.members_active(col, a)
        for k, mb in ipairs(col.members) do
          parts[#parts + 1] = (mb.it.name or "") .. " " .. act[k] .. "/" .. mb.units .. " (" .. L("min. ") .. mb.floor .. ")"
        end
        hoverName = table.concat(parts, "  ·  ")
        if col.off and col.off > 0 then hoverName = hoverName .. "  ·  " .. col.off .. L(" bouclier(s) de plus non alimenté(s)") end
      end
    end
  end
  ui.text(hoverName or "Clique un bloc pour monter ou descendre la colonne. Bloc bleu chiffré = minimum pour allumer le composant.",
    x + 12, y + h - 18, hoverName and T.text or T.dim, "small", w - 24)
end

local SRC = { { "pilot", "Pilote" }, { "manned", "Tourelles habitées" }, { "remote", "Tourelles téléguidées" }, { "pdc", "PDC" } }

local function dashboard(ship, t, x, y, w, pw, c, app)
  local r = pw.r
  local gap = 10
  local h1 = 268
  local w1 = math.floor(w * 0.30)
  local w2 = math.floor(w * 0.32)
  local w3 = w - w1 - w2 - 2 * gap
  -- vaisseau + description
  local cy = card(x, y, w1, h1, "Vaisseau", "ship")
  ui.text(ship.name, x + 12, cy - 2, T.text, "bold", w1 - 24)
  local chips = {}
  if ship.role then chips[#chips + 1] = ship.role end
  if ship.career then chips[#chips + 1] = ship.career end
  if ship.crew then chips[#chips + 1] = L("équipage ") .. ship.crew end
  local cx = x + 12
  for _, c in ipairs(chips) do
    local cw = ui.fonts.small:getWidth(ui.tr(c)) + 14
    if cx + cw > x + w1 - 8 then break end
    ui.rect(cx, cy + 22, cw, 20, T.sel, 3)
    ui.text(c, cx + 7, cy + 24, T.accent, "small")
    cx = cx + cw + 6
  end
  ui.text(ship.mfr or "", x + 12, cy + 46, T.dim, "small", w1 - 24)
  -- description sans l'en-tête « Manufacturer: … Focus: … »
  local lines = {}
  local raw = (ship.desc or ""):gsub("\\n", "\n")
  for line in (raw .. "\n"):gmatch("(.-)\n") do
    if not line:match("^%s*[%a ]+:%s") or #line > 90 then lines[#lines + 1] = line end
  end
  local desc = table.concat(lines, " "):gsub("^%s+", "")
  -- (les retours à la ligne sont déjà des espaces : « Manufacturer: X Focus: Y  Texte… »)
  desc = desc:gsub("^Manufacturer:.-Focus:.-%s%s+", "", 1):gsub("^Manufacturer:.-%s%s+", "", 1)
  if #desc > 420 then desc = desc:sub(1, 417):gsub("[\128-\191]*$", "") .. "…" end
  local lg = love.graphics
  lg.push("all")
  local sx, sy2 = lg.transformPoint(x + 8, cy + 66)
  lg.intersectScissor(sx, sy2, w1 - 16, h1 - (cy - y) - 72)
  ui.wrap(desc, x + 12, cy + 66, w1 - 24, T.text, "small")
  lg.pop()

  -- dégâts
  local dx = x + w1 + gap
  cy = card(dx, y, w2, h1, "Dégâts", "shipgun")
  local bw = math.floor((w2 - 34) / 2)
  big(ui.fmt(t.alphaAll, 0), L("Σ dégâts par salve"), dx + 12, cy, bw)
  big(ui.fmt(t.dpsAll, 0), L("DPS en rafale"), dx + 22 + bw, cy, bw, T.bad)
  local ry = cy + 60
  ui.text("SOURCE", dx + 12, ry, T.dim, "small")
  ui.text("Σ SALVE", dx + w2 * 0.50, ry, T.dim, "small", w2 * 0.2, "right")
  ui.text("DPS", dx + w2 * 0.72, ry, T.dim, "small", w2 * 0.24, "right")
  ry = ry + 18
  for _, sr in ipairs(SRC) do
    local e = t.src[sr[1]]
    ui.text(sr[2], dx + 12, ry, e and T.text or T.dim, "small", w2 * 0.45)
    ui.text(e and ui.fmt(e.alpha, 0) or "—", dx + w2 * 0.50, ry, T.text, "small", w2 * 0.2, "right")
    ui.text(e and ui.fmt(e.dps, 0) or "—", dx + w2 * 0.72, ry, T.text, "small", w2 * 0.24, "right")
    ry = ry + 19
  end
  if pw.m.pool then
    local pool = pw.m.pool
    kv("DPS soutenu", ui.fmt(r.dpsSustain, 0) .. "  ·  " .. L("réserve ") .. r.wsel .. " / " .. pool.points,
      dx + 12, y + h1 - 84, w2 - 24, r.dpsSustain < r.dpsBurst - 0.5 and T.warn or T.ok)
  end
  big(ui.fmt(t.msl, 0), L("dégâts des missiles") .. (t.mslN > 0 and ("  ·  " .. t.mslN .. L(" missile(s)")) or ""),
    dx + 12, y + h1 - 62, w2 - 24)

  -- défense
  local fx = dx + w2 + gap
  cy = card(fx, y, w3, h1, "Défense", "shield")
  bw = math.floor((w3 - 34) / 2)
  big(ui.fmt(r.shieldHp, 0), L("PV du bouclier"), fx + 12, cy, bw, r.shieldHp > 0 and T.accent2 or T.dim)
  big(ui.fmt(r.shieldRegen, 0) .. (r.shieldRegen < r.shieldRegenMax - 0.5 and (" / " .. ui.fmt(r.shieldRegenMax, 0)) or ""),
    L("régénération PV/s"), fx + 22 + bw, cy, bw, r.shieldRegen < r.shieldRegenMax - 0.5 and T.warn or nil)
  ry = cy + 60
  local kw = w3 - 24
  local ss = t.shieldIt and t.shieldIt.stats or {}
  if ss.resist then
    kv("Résistance", L("phys. ") .. pct(ss.resist[1]) .. L("  én. ") .. pct(ss.resist[2]) .. L("  dist. ") .. pct(ss.resist[3]), fx + 12, ry, kw); ry = ry + 19
  end
  if ss.absorb then
    kv("Absorption", L("phys. ") .. pct(ss.absorb[1]) .. L("  én. ") .. pct(ss.absorb[2]) .. L("  dist. ") .. pct(ss.absorb[3]), fx + 12, ry, kw); ry = ry + 19
  end
  local a = t.armor
  if a then
    kv("Blindage", ui.fmt(a.hp, 0) .. L(" PV"), fx + 12, ry, kw); ry = ry + 19
    local d = a.s.deflect or {}
    kv("Déflexion", L("phys. ") .. ui.fmt(d[1], 0) .. L("  én. ") .. ui.fmt(d[2], 0), fx + 12, ry, kw); ry = ry + 19
    local m = a.s.dmgMul or {}
    if m[1] then
      kv("Réduction des dégâts", L("phys. ") .. pct(1 - m[1]) .. L("  én. ") .. pct(1 - (m[2] or 1)), fx + 12, ry, kw); ry = ry + 19
    end
    local sg = a.s.sigMul or {}
    if sg[1] then
      kv("Signature", "EM " .. signed((sg[2] or 1) - 1) .. "  IR " .. signed((sg[1] or 1) - 1) .. "  CS " .. signed((sg[3] or 1) - 1), fx + 12, ry, kw); ry = ry + 19
    end
  end
  kv("Contre-mesures", L("leurres ") .. t.cm.decoy .. L("  ·  bruit ") .. t.cm.noise, fx + 12, ry, kw)

  -- rangée 2 : énergie (pastilles interactives) / vol et quantique
  local y2 = y + h1 + gap
  local h2 = 262
  local we = math.floor(w * 0.60)
  Sh.power_card(ship, pw, c, x, y2, we, h2, app)

  local vx = x + we + gap
  local wv = w - we - gap
  cy = card(vx, y2, wv, h2, "Vol et quantique", "quantum")
  local f = t.flight
  bw = math.floor((wv - 44) / 3)
  if f then
    big(ui.fmt(f.pitch, 0) .. " › " .. ui.fmt(f.boostPitch, 0), L("tangage °/s"), vx + 12, cy, bw)
    big(ui.fmt(f.yaw, 0) .. " › " .. ui.fmt(f.boostYaw, 0), L("lacet °/s"), vx + 22 + bw, cy, bw)
    big(ui.fmt(f.roll, 0) .. " › " .. ui.fmt(f.boostRoll, 0), L("roulis °/s"), vx + 32 + 2 * bw, cy, bw)
    ry = cy + 60
    kv("SCM / boost", ui.fmt(f.scm, 0) .. " › " .. ui.fmt(f.boostFwd, 0) .. " m/s  (" .. ui.fmt(f.boostBack, 0) .. L(" arrière)"), vx + 12, ry, wv - 24); ry = ry + 19
    kv("NAV", ui.fmt(f.nav, 0) .. " m/s", vx + 12, ry, wv - 24); ry = ry + 19
  else
    ry = cy
  end
  kv("Hydrogène", ui.fmt(t.h2, 2) .. " SCU", vx + 12, ry, wv - 24); ry = ry + 19
  local qd = t.qd
  local range = (qd and t.qtank and qd.fuelGm and qd.fuelGm > 0) and (t.qtank * 1000 / qd.fuelGm)
  kv("Carburant quantique", ui.fmt(t.qtank, 2) .. " SCU" .. (range and ("  ·  " .. L("portée ") .. ui.fmt(range, 1) .. " Gm") or ""), vx + 12, ry, wv - 24); ry = ry + 19
  if qd then kv("Moteur quantique", ui.fmt(qd.speed, 0) .. " km/s  ·  " .. L("préparation ") .. ui.fmt(qd.spool, 1) .. " s", vx + 12, ry, wv - 24); ry = ry + 19 end
  if r.engine then
    local slow = r.boostTime and r.boostTimeMax and r.boostTime > r.boostTimeMax + 0.05
    kv("Recharge du boost", r.boostTime and (ui.fmt(r.boostTime, 1) .. " s" .. (slow and ("  (" .. L("max ") .. ui.fmt(r.boostTimeMax, 1) .. " s)") or "")) or L("moteurs coupés"),
      vx + 12, ry, wv - 24, (not r.boostTime) and T.bad or (slow and T.warn or nil))
  end
  return y2 + h2 + gap
end


------------------------------------------------------------------------ fiche « Minage »
-- modificateurs de minage, dans l'ordre d'affichage : clé, libellé, sens favorable (+1 = plus haut est mieux)
local MINE_ROWS = {
  { "resistance", "Résistance de la roche", -1 },
  { "instability", "Instabilité", -1 },
  { "window", "Taille de la fenêtre optimale", 1 },
  { "rate", "Vitesse de charge", 1 },
  { "shatter", "Dégâts si la roche éclate", -1 },
  { "catastrophic", "Vitesse de surcharge", -1 },
  { "cluster", "Regroupement des fragments", 1 },
  { "inert", "Filtre des matériaux inertes", 1 },
}
local CAB = { front = "Tourelle avant", left = "Tourelle gauche", right = "Tourelle droite" }

local function mine_of(it) return it and it.stats and it.stats.mine end

-- têtes de minage d'un vaisseau (pas les multi-outils S0) avec leurs emplacements de modules
function Sh.mining_heads(list)
  local heads = {}
  for _, sl in ipairs(list) do
    if sl.kind == "WeaponMining" and (sl.pdef == nil or (sl.pdef.max or 1) > 0) then
      local m = mine_of(sl.it) or mine_of(sl.defIt)
      if not m or (sl.it and (sl.it.size or 0) > 0) or not sl.it then
        heads[#heads + 1] = { slot = sl, mods = {} }
      end
    end
  end
  for _, sl in ipairs(list) do
    if sl.kind == "MiningModifier" then
      for _, h in ipairs(heads) do if sl.holder == h.slot then h.mods[#h.mods + 1] = sl end end
    end
  end
  return heads
end

-- stats combinées d'une tête : multiplicateurs de puissance / extraction, pourcentages cumulés
function Sh.mining_calc(h, on, allActive)
  local hm = mine_of(h.slot.it)
  if not hm then return nil end
  local r = { power = hm.power or 0, extract = hm.extract or 0, pct = {}, actives = 0 }
  local function add(key, v)
    if type(v) ~= "number" or v == 0 then return end
    if key == "inert" then r.pct.inert = (r.pct.inert or 0) + v; return end   -- filtre : s'additionne
    local a = (r.pct[key] or 0) / 100
    r.pct[key] = ((1 + a) * (1 + v / 100) - 1) * 100
  end
  for k, v in pairs(hm.mods or {}) do add(k, v) end
  add("inert", hm.inert)
  for _, sl in ipairs(h.mods) do
    local m = mine_of(sl.it)
    if m then
      if m.active then r.actives = r.actives + 1 end
      if not m.active or allActive or (on and on[sl.path]) then
        r.power = r.power * (m.power or 1)
        r.extract = r.extract * (m.extract or 1)
        for k, v in pairs(m.mods or {}) do add(k, v) end
        add("inert", m.inert)
      end
    end
  end
  return r
end

local function pct_txt(v) return (v > 0 and "+" or "") .. ui.fmt(v, (math.abs(v) < 10 and math.abs(v - math.floor(v)) > 0.05) and 1 or 0) .. " %" end

local function head_label(h)
  local hold = h.slot.holder
  local port = (hold and hold.port) or ""
  for k, v in pairs(CAB) do if port:find(k, 1, true) then return v end end
  return "Tête de minage"
end

-- hauteur d'une colonne (pour aligner les colonnes du MOLE)
local function mining_col_h(h)
  return 30 + 34 + 58 + 2 * 19 + 8 + 18 + #MINE_ROWS * 18 + 12 + 20 + math.max(1, #h.mods) * 32
end

function Sh.mining_card(ship, list, c, x, y, w)
  local heads = Sh.mining_heads(list)
  if #heads == 0 then return y end
  c.mineOn = c.mineOn or {}
  local gap = 10
  local n = #heads
  local colH = 0
  for _, h in ipairs(heads) do colH = math.max(colH, mining_col_h(h)) end
  local topH = n > 1 and 62 or 0          -- totaux du vaisseau seulement s'il y a plusieurs têtes
  local hh = 30 + topH + colH + 26
  local cy = card(x, y, w, hh, "Minage", "mining")
  -- totaux du vaisseau
  local totP, totE, totPmax, anyAct = 0, 0, 0, false
  for _, h in ipairs(heads) do
    local r = Sh.mining_calc(h, c.mineOn)
    local rm = Sh.mining_calc(h, nil, true)
    if r then totP, totE = totP + r.power, totE + r.extract; totPmax = totPmax + rm.power; anyAct = anyAct or r.actives > 0 end
  end
  local bw = math.floor((w - 24 - 2 * gap) / 3)
  if n > 1 then
  big(ui.fmt(totP, 0), n > 1 and L("puissance combinée (") .. n .. L(" têtes)") or L("puissance du laser"), x + 12, cy, bw, T.accent)
  big(ui.fmt(totE, 0), n > 1 and L("extraction combinée") or L("puissance d'extraction"), x + 12 + bw + gap, cy, bw, T.accent2)
  big(ui.fmt(totPmax, 0), L("puissance max avec tous les modules actifs"), x + 12 + 2 * (bw + gap), cy, bw, anyAct and T.warn or T.dim)
  end
  if anyAct then
    local allOn = true
    for _, h in ipairs(heads) do for _, sl in ipairs(h.mods) do
      local m = mine_of(sl.it); if m and m.active and not c.mineOn[sl.path] then allOn = false end
    end end
    if ui.button(allOn and "Éteindre les modules actifs" or "Activer tous les modules actifs", x + w - 252, y + 4, 240, 22,
        { font = "small", color = allOn and T.warn or T.accent }) then
      for _, h in ipairs(heads) do for _, sl in ipairs(h.mods) do
        local m = mine_of(sl.it); if m and m.active then c.mineOn[sl.path] = (not allOn) or nil end
      end end
      save_cfg()
    end
  end
  -- une colonne par tête
  local cw = math.floor((w - 24 - (n - 1) * gap) / n)
  local top = cy + topH
  for i, h in ipairs(heads) do
    local hx = x + 12 + (i - 1) * (cw + gap)
    local yy = top
    ui.rect(hx, yy, cw, colH, T.bg, 5)
    ui.text(ui.upper(L(head_label(h))), hx + 10, yy + 7, T.dim, "small", cw - 20)
    yy = yy + 26
    local sl = h.slot
    local it = sl.it
    local nm = it and ((it.name or sl.cls) .. "  ·  S" .. (it.size or "?")) or L("— aucune tête —")
    local hasBp = sl.base and Sh.bp_of(sl.base) ~= nil
    local qw = hasBp and 74 or 0
    if ui.button(nm, hx + 8, yy, cw - 16 - (qw > 0 and qw + 6 or 0), 28, { font = "bold", color = it and T.text or T.dim, align = "left",
        border = (sl.cls ~= sl.def) and T.accent or nil }) then
      open_picker({ sl })
    end
    -- qualité de fabrication du laser : change sa puissance
    if hasBp then
      local qv, same = nil, true
      for _, v in pairs(sl.q or {}) do if qv and v ~= qv then same = false end; qv = qv or v end
      local ql = not qv and "Q 500" or (same and ("Q " .. qv) or "Q ~")
      if ui.button(ql, hx + cw - 8 - qw, yy, qw, 28, { font = "small", color = sl.q and T.accent or T.text,
          border = sl.q and T.accent or nil }) then
        Sh.picker = { mode = "quality", slot = sl }
      end
    end
    yy = yy + 36
    local r = Sh.mining_calc(h, c.mineOn)
    local hm = mine_of(it)
    if r and hm then
      local nt = n == 1 and 3 or 2
      local bw2 = math.floor((cw - 16 - (nt - 1) * 10) / nt)
      big(ui.fmt(r.power, 0), L("puissance du laser"), hx + 8, yy, bw2, T.accent)
      big(ui.fmt(r.extract, 0), L("extraction"), hx + 18 + bw2, yy, bw2, T.accent2)
      if nt == 3 then
        big(ui.fmt(totPmax, 0), L("puissance max avec tous les modules actifs"), hx + 28 + 2 * bw2, yy, bw2, anyAct and T.warn or T.dim)
      end
      yy = yy + 58
      kv("Portée", ui.fmt(hm.optRange, 0) .. L(" m optimale · ") .. ui.fmt(hm.maxRange, 0) .. L(" m max"), hx + 10, yy, cw - 20); yy = yy + 19
      kv("Puissance min.", hm.throttleMin and hm.throttleMin > 0 and (ui.fmt(hm.throttleMin * 100, 0) .. " %") or "—", hx + 10, yy, cw - 20); yy = yy + 19
      yy = yy + 8
      ui.text("EFFETS SUR LA ROCHE", hx + 10, yy, T.dim, "small"); yy = yy + 18
      for _, mr in ipairs(MINE_ROWS) do
        local v = r.pct[mr[1]]
        local col = T.dim
        if v and math.abs(v) > 0.05 then col = (v * mr[3] > 0) and T.ok or T.bad end
        ui.text(mr[2], hx + 10, yy, v and T.text or T.dim, "small", cw * 0.62)
        ui.text(v and math.abs(v) > 0.05 and pct_txt(v) or "—", hx + cw * 0.62, yy, col, "small", cw * 0.38 - 10, "right")
        yy = yy + 18
      end
    else
      yy = yy + 58 + 38 + 8 + 18 + #MINE_ROWS * 18
    end
    yy = yy + 12
    -- modules
    ui.text(L("MODULES (") .. #h.mods .. ")", hx + 10, yy, T.dim, "small")
    yy = yy + 20
    if #h.mods == 0 then
      ui.text("Cette tête n'a pas d'emplacement de module.", hx + 10, yy + 6, T.dim, "small", cw - 20)
    end
    for _, ms in ipairs(h.mods) do
      local m = mine_of(ms.it)
      local tw = cw - 16
      local right = 0
      if m and m.active then right = 86 elseif m then right = 54 end
      local label = ms.it and ms.it.name or L("+ Ajouter un module")
      if ui.button(label, hx + 8, yy, tw - right - (right > 0 and 4 or 0), 28, { font = "small", align = "left",
          color = ms.it and T.text or T.accent, border = (ms.cls ~= ms.def) and T.accent or nil }) then
        open_picker({ ms })
      end
      if m and m.active then
        local on = c.mineOn[ms.path]
        if ui.button(on and "● Activé" or "○ Éteint", hx + 8 + tw - right, yy, right, 28,
            { font = "small", color = on and T.ok or T.dim, active = on }) then
          c.mineOn[ms.path] = (not on) or nil; save_cfg()
        end
      elseif m then
        ui.text("passif", hx + 8 + tw - right, yy + 6, T.dim, "small", right, "center")
      end
      yy = yy + 32
    end
  end
  -- modules actifs : durée et charges
  local notes = {}
  for _, h in ipairs(heads) do for _, ms in ipairs(h.mods) do
    local m = mine_of(ms.it)
    if m and m.active and ms.it then
      notes[#notes + 1] = ms.it.name:gsub(" Module$", "") .. " " .. ui.fmt(m.duration, 0) .. " s × " .. (m.charges or "?")
    end
  end end
  local foot = #notes > 0 and (L("Modules actifs (durée × charges) : ") .. table.concat(notes, "  ·  "))
    or L("Clique la tête ou un module pour le changer. Les modules actifs ne comptent que pendant leur durée.")
  ui.text(foot, x + 12, y + hh - 22, T.dim, "small", w - 24)
  return y + hh + gap
end


------------------------------------------------------------------------ simulateur de roche
-- applique les effets de chaque tête (modules allumés compris) + un gadget aux valeurs d'une roche scannée
local SIM_ROWS = {
  { "resistance", "Résistance", -1, "pct" },
  { "instability", "Instabilité", -1, "num" },
  { "window", "Taille de la fenêtre optimale", 1, "rel" },
  { "rate", "Vitesse de charge", 1, "rel" },
  { "shatter", "Dégâts si la roche éclate", -1, "rel" },
  { "catastrophic", "Vitesse de surcharge", -1, "rel" },
  { "cluster", "Regroupement des fragments", 1, "rel" },
}
local function trait(v, lo, hi)
  if v == nil then return "—" end
  if v >= hi then return L("élevée") elseif v <= lo then return L("faible") end
  return L("moyenne")
end


-- types de roches minables en vaisseau : nom -> liste de gisements { lieu, gisement }
function Sh.rock_types()
  if Sh._rt and Sh._rtSrc == S.mining then return Sh._rt, Sh._rtBy end
  local by, names = {}, {}
  for _, l in ipairs((S.mining and S.mining.locations) or {}) do
    for _, dp in ipairs((l.deposits and l.deposits.ship) or {}) do
      if dp.name and dp.parts then
        if not by[dp.name] then by[dp.name] = {}; names[#names + 1] = dp.name end
        local lst = by[dp.name]
        lst[#lst + 1] = { loc = l.name, dep = dp }
      end
    end
  end
  table.sort(names)
  Sh._rt, Sh._rtBy, Sh._rtSrc = names, by, S.mining
  return names, by
end

-- paramètres de minage du jeu pour les vaisseaux
function Sh.mine_params()
  local mp = S.ships and S.ships.mining and S.ships.mining.params or {}
  return mp.MiningGlobalParamsShip or {}
end

-- Résistance (%) et instabilité d'une roche selon sa composition et sa masse.
-- Modèle communautaire (Evergr3n, Mort13) :
--  - résistance : chaque minerai pèse (part ^ courbe du jeu) × sa résistance ; les résistances positives
--    poussent vers 100 %, puis les négatives tirent vers 0 ;
--  - instabilité : moyenne des minerais selon leur part × volume de la roche ÷ volume de référence
--    (volume = masse ÷ densité moyenne, la partie inerte ayant une densité de 1).
local REF_VOLUME = 5122.5
function Sh.rock_stats(comp, mass)
  local info = {}
  for _, o in ipairs((S.mining and S.mining.ores) or {}) do info[o.name] = o end
  local curve = Sh.mine_params().resistanceCurve or 0.6
  local pos, neg = {}, {}
  local sumI, dens, tot = 0, 0, 0
  for _, cp in ipairs(comp or {}) do
    local o = info[cp.ore] or {}
    local f = math.max(0, (cp.pct or 0) / 100)
    tot = tot + f
    local wgt = math.max(-1, math.min(1, (f ^ curve) * (o.resistance or 0)))
    if wgt > 0 then pos[#pos + 1] = wgt elseif wgt < 0 then neg[#neg + 1] = wgt end
    sumI = sumI + f * (o.instability or 0)
    dens = dens + f * (o.density or 1)
  end
  dens = dens + math.max(0, 1 - tot)          -- partie inerte : densité 1
  local R = 0
  for _, wv in ipairs(pos) do R = R + wv * (1 - R) end
  for _, wv in ipairs(neg) do R = R + wv * R end
  local inst = (mass and dens > 0) and sumI * (mass / dens) / REF_VOLUME or nil
  return math.max(0, math.min(100, R * 100)), inst
end

-- recalcule la résistance et l'instabilité affichées quand la composition ou la masse change
local function sim_recalc(sim)
  local rk = sim.rock
  if not rk then return end
  local tot = 0
  for _, cp in ipairs(rk.comp or {}) do tot = tot + (cp.pct or 0) end
  rk.inert = math.max(0, 100 - tot)
  local mass = tonumber(((sim.mass or ""):gsub(",", ".")))
  local res, inst = Sh.rock_stats(rk.comp, mass)
  sim.res = (ui.fmt(res, 1):gsub(",", "."))
  sim.inst = inst and (ui.fmt(inst, 1):gsub(",", ".")) or ""
end
Sh.sim_recalc = sim_recalc

-- tire une roche au hasard : gisement, composition (dans les fourchettes du jeu), masse
local MASS_TIERS = { { 2000, 8000, 0.30 }, { 8000, 25000, 0.40 }, { 25000, 60000, 0.22 }, { 60000, 150000, 0.08 } }
function Sh.roll_rock(sim, byType)
  local lst = sim.type and byType[sim.type]
  if not lst or #lst == 0 then sim.rock = nil; return end
  local pick = lst[love.math.random(#lst)]
  local dep = pick.dep
  local oreInfo = {}
  for _, o in ipairs((S.mining and S.mining.ores) or {}) do oreInfo[o.name] = o end
  local comp, tot = {}, 0
  for _, pt in ipairs(dep.parts) do
    local main = pt.ore == dep.main
    if main or love.math.random() < (pt.prob or 1) then
      local lo, hi = pt.minPct or 0, pt.maxPct or lo
      local v = lo + (hi - lo) * love.math.random()
      comp[#comp + 1] = { ore = pt.ore, pct = v }
      tot = tot + v
    end
  end
  if tot > 100 then for _, cp in ipairs(comp) do cp.pct = cp.pct * 100 / tot end; tot = 100 end
  table.sort(comp, function(a, b) return a.pct > b.pct end)
  for _, cp in ipairs(comp) do cp.pct = math.floor(cp.pct * 10 + 0.5) / 10 end
  -- masse : taille tirée au hasard (petite, moyenne, grosse, énorme)
  local r, acc, tier = love.math.random(), 0, MASS_TIERS[#MASS_TIERS]
  for _, t in ipairs(MASS_TIERS) do acc = acc + t[3]; if r <= acc then tier = t; break end end
  local mass = math.floor((tier[1] + (tier[2] - tier[1]) * love.math.random()) / 10 + 0.5) * 10
  sim.rock = { loc = pick.loc, comp = comp, inert = math.max(0, 100 - tot) }
  sim.mass = tostring(mass)
  sim_recalc(sim)
end

-- Puissance utile de chaque tête contre une roche (résistance en %, gadget facultatif) et puissance à fournir.
-- Sert au simulateur et aux essais de minage (comparaison calcul / résultat en jeu).
function Sh.crack_eval(list, c, mass, res, gadgetCls)
  local heads = Sh.mining_heads(list)
  local gad = gadgetCls and S.ships and S.ships.mining and S.ships.mining.gadgets[gadgetCls]
  local mp = S.ships and S.ships.mining and S.ships.mining.params or {}
  local perKg = 0.2
  for k, v in pairs(mp) do if k:find("Ship") and v.decayPerMass then perKg = v.decayPerMass end end
  local P = {}
  for i, h in ipairs(heads) do
    local r = Sh.mining_calc(h, c.mineOn)
    local a = ((r and r.pct.resistance) or 0) / 100
    if gad and gad.mods.resistance then a = (1 + a) * (1 + gad.mods.resistance / 100) - 1 end
    local reff = math.max(0, math.min(100, (res or 0) * (1 + a)))
    P[i] = r and r.power * (1 - reff / 100) or 0
  end
  return { P = P, need = mass and mass * perKg, perKg = perKg, heads = heads }
end

function Sh.rock_sim(ship, list, c, x, y, w)
  local heads = Sh.mining_heads(list)
  if #heads == 0 then return y end
  c.sim = c.sim or {}
  local sim = c.sim
  local te = os.getenv("SCC_SIM")                                   -- tests : « minerai;résistance;instabilité;gadget »
  if te and not Sh.simDone then
    local o, r2, i2, g2 = te:match("^([^;]*);([^;]*);([^;]*);?(.*)$")
    sim.type, sim.gadget, sim.rock = o, g2 ~= "" and g2 or nil, nil
    local sc = ui.state.scroll and ui.state.scroll.ship_slots
    Sh.simN = (Sh.simN or 0) + 1
    if sc then sc.y = y - 200 end
    if Sh.simN > 30 then Sh.simDone = true end
  end
  local gap = 10
  local n = #heads
  local rowH = 22
  local hh = 30 + 40 + 24 + 22 + #SIM_ROWS * rowH + 30 + 26 + 4 * rowH + 50 + 38
  local cy = card(x, y, w, hh, "Simulateur de roche", "mining")
  -- choix : type de roche (tirage aléatoire), valeurs modifiables, gadget
  local rtypes, byType = Sh.rock_types()
  local topts = { { "", L("Type de roche…") } }
  for _, nm in ipairs(rtypes) do topts[#topts + 1] = { nm, nm } end
  local bx = x + 12
  local nv, ch = ui.dropdown("sim_type", bx, cy, 190, 28, topts, sim.type or "")
  if ch then sim.type = nv ~= "" and nv or nil; Sh.roll_rock(sim, byType); save_cfg() end
  bx = bx + 198
  if ui.button("Nouvelle roche", bx, cy, 130, 28, { font = "small", color = T.accent, disabled = not sim.type })
      or (te and sim.type and not sim.rock) then
    Sh.roll_rock(sim, byType); save_cfg()
  end
  bx = bx + 140
  local gadgets = (S.ships and S.ships.mining and S.ships.mining.gadgets) or {}
  local gopts = { { "", L("Aucun gadget") } }
  local gl = {}
  for cls, g in pairs(gadgets) do gl[#gl + 1] = { cls, g.name } end
  table.sort(gl, function(a, b) return a[2] < b[2] end)
  for _, g in ipairs(gl) do gopts[#gopts + 1] = g end
  nv, ch = ui.dropdown("sim_gadget", bx, cy, 170, 28, gopts, sim.gadget or "")
  if ch then sim.gadget = nv ~= "" and nv or nil; save_cfg() end
  bx = bx + 180
  -- valeurs de la roche (tirées au hasard, modifiables avec ton vrai scan)
  local function field(id, label, key, wv, unit)
    ui.text(label, bx, cy + 6, T.dim, "small")
    local tw = ui.fonts.small:getWidth(ui.tr(label)) + 6
    local v = ui.input(id, bx + tw, cy, wv, 28, sim[key] or "", { placeholder = "—" })
    if v ~= (sim[key] or "") then sim[key] = v; if key == "mass" then sim_recalc(sim) end; save_cfg() end
    if unit then ui.text(unit, bx + tw + wv + 3, cy + 6, T.dim, "small") end
    bx = bx + tw + wv + (unit and 26 or 12)
  end
  field("sim_mass", "Masse", "mass", 72, "kg")
  field("sim_res", "Résist.", "res", 50, "%")
  field("sim_inst", "Instab.", "inst", 56)
  -- composition de la roche : modifiable (entre celle de ton scan) ; résistance et instabilité recalculées
  local rk = sim.rock
  local cx2, cy2 = x + 12, cy + 34
  ui.text("Composition", cx2, cy2 + 6, T.dim, "small")
  cx2 = cx2 + ui.fonts.small:getWidth(ui.tr("Composition")) + 10
  local remove
  for ci, cp in ipairs(rk and rk.comp or {}) do
    ui.text(cp.ore, cx2, cy2 + 6, T.text, "small")
    cx2 = cx2 + ui.fonts.small:getWidth(cp.ore) + 4
    local cur = ui.fmt(cp.pct, 1):gsub(",", ".")
    local v = ui.input("sim_pct_" .. ci, cx2, cy2, 46, 26, cur, { placeholder = "0" })
    if v ~= cur then
      local nv2 = tonumber((v:gsub(",", ".")))
      if nv2 then cp.pct = math.max(0, math.min(100, nv2)); sim_recalc(sim); save_cfg() end
    end
    ui.text("%", cx2 + 49, cy2 + 6, T.dim, "small")
    if ui.button("×", cx2 + 62, cy2 + 2, 20, 22, { font = "small", color = T.dim }) then remove = ci end
    cx2 = cx2 + 92
  end
  if remove then table.remove(rk.comp, remove); sim_recalc(sim); save_cfg() end
  local oopts = { { "", L("+ minerai") } }
  local have = {}
  for _, cp in ipairs(rk and rk.comp or {}) do have[cp.ore] = true end
  local onames = {}
  for _, o in ipairs((S.mining and S.mining.ores) or {}) do
    if not have[o.name] and (o.instability or 0) + math.abs(o.resistance or 0) > 0 then onames[#onames + 1] = o.name end
  end
  table.sort(onames)
  for _, nm in ipairs(onames) do oopts[#oopts + 1] = { nm, nm } end
  local addv, addc = ui.dropdown("sim_add_ore", cx2, cy2, 120, 26, oopts, "")
  if addc and addv ~= "" then
    sim.rock = sim.rock or { comp = {}, inert = 100 }
    rk = sim.rock
    local tot = 0
    for _, cp in ipairs(rk.comp) do tot = tot + cp.pct end
    rk.comp[#rk.comp + 1] = { ore = addv, pct = math.max(0, math.min(50, 100 - tot)) }
    sim_recalc(sim); save_cfg()
  end
  cx2 = cx2 + 128
  if rk then
    local tot = 0
    for _, cp in ipairs(rk.comp or {}) do tot = tot + (cp.pct or 0) end
    local txt = L("inerte ") .. ui.fmt(math.max(0, 100 - tot), 1) .. " %"
    if tot > 100.05 then txt = L("total > 100 %") end
    ui.text(txt, cx2, cy2 + 6, tot > 100.05 and T.bad or T.dim, "small")
  else
    ui.text("Choisis un type de roche (tirage au hasard) ou ajoute les minerais de ton scan.", cx2, cy2 + 6, T.dim, "small", x + w - 12 - cx2)
  end
  -- tableau : la roche seule, puis chaque tête (avec le gadget)
  local base = { resistance = tonumber(sim.res) or 50, instability = tonumber(sim.inst) or 50 }
  local g = sim.gadget and gadgets[sim.gadget]
  local ty = cy + 62
  local lw = math.floor(w * 0.26)
  local colW = math.floor((w - 24 - lw) / (n + 1))
  ui.text("ROCHE", x + 12 + lw, ty, T.dim, "small", colW - 8, "right")
  for i, h in ipairs(heads) do
    local it = h.slot.it
    local lab = n > 1 and L(head_label(h)) or (it and it.name or "—")
    ui.text(ui.upper(lab), x + 12 + lw + i * colW, ty, T.accent, "small", colW - 8, "right")
  end
  ty = ty + 22
  local calc = {}
  for i, h in ipairs(heads) do
    local r = Sh.mining_calc(h, c.mineOn)
    local p = {}
    for k, v in pairs(r and r.pct or {}) do p[k] = v end
    for k, v in pairs(g and g.mods or {}) do
      local a = (p[k] or 0) / 100
      p[k] = ((1 + a) * (1 + v / 100) - 1) * 100
    end
    calc[i] = p
  end
  for ri, row in ipairs(SIM_ROWS) do
    if ri % 2 == 0 then ui.rect(x + 8, ty - 2, w - 16, rowH, T.bg, 3) end
    local key, sign, kind = row[1], row[3], row[4]
    ui.text(row[2], x + 14, ty + 2, T.text, "small", lw - 8)
    local b = base[key]
    local function show(v)
      if kind == "pct" then return ui.fmt(v, 1) .. " %" elseif kind == "num" then return ui.fmt(v, 1) end
      return ui.fmt(v, 0) .. " %"
    end
    local bv = b or 100
    ui.text(show(bv), x + 12 + lw, ty + 2, T.dim, "small", colW - 8, "right")
    for i = 1, n do
      local pv = calc[i][key] or 0
      local v = bv * (1 + pv / 100)
      local col = T.text
      if math.abs(pv) > 0.05 then col = (pv * sign > 0) and T.ok or T.bad end
      local txt = show(v)
      if math.abs(pv) > 0.05 then txt = txt .. "  (" .. pct_txt(pv) .. ")" end
      ui.text(txt, x + 12 + lw + i * colW, ty + 2, col, "small", colW - 8, "right")
    end
    ty = ty + rowH
  end
  -- Peut-on la casser ? La roche dissipe de l'énergie selon sa masse (paramètre du jeu, W par kg) ;
  -- le laser doit en fournir plus, après la résistance de la roche (modifiée par la tête, les modules et le gadget).
  local mass = tonumber(((sim.mass or ""):gsub(",", ".")))
  local mp = S.ships and S.ships.mining and S.ships.mining.params or {}
  local gp
  for k, v in pairs(mp) do if k:find("Ship") then gp = v end end
  local perKg = (gp and gp.decayPerMass) or 0.2
  ty = ty + 8
  ui.text(ui.upper(L("Peut-on la casser ?")), x + 14, ty, T.accent, "small")
  ty = ty + 20
  local function useful(i, gmods)
    local r = Sh.mining_calc(heads[i], c.mineOn)
    if not r then return 0 end
    local pr = (Sh.mining_calc(heads[i], c.mineOn).pct or {}).resistance or 0
    local a = pr / 100
    for k, v in pairs(gmods or {}) do if k == "resistance" then a = (1 + a) * (1 + v / 100) - 1 end end
    local reff = math.max(0, math.min(100, base.resistance * (1 + a)))
    return r.power * (1 - reff / 100)
  end
  local need = mass and mass * perKg
  local tot, best = 0, 0
  local P = {}
  for i = 1, n do P[i] = useful(i, g and g.mods); tot = tot + P[i]; best = math.max(best, P[i]) end
  local brows = {
    { "Puissance utile (W)", nil, function(i) return ui.fmt(P[i], 0) end },
    { "Puissance à fournir (W)", need and ui.fmt(need, 0) or "—", function() return "" end },
    { "Rapport", nil, function(i)
        if not need or need <= 0 then return "—", T.dim end
        local rr = P[i] / need
        return ui.fmt(rr * 100, 0) .. " %", rr >= 1.25 and T.ok or (rr >= 1 and T.warn or T.bad) end },
    { "Masse max cassable", nil, function(i) return ui.fmt(P[i] / perKg, 0) .. " kg" end },
  }
  for ri, bd in ipairs(brows) do
    if ri % 2 == 1 then ui.rect(x + 8, ty - 2, w - 16, rowH, T.bg, 3) end
    ui.text(bd[1], x + 14, ty + 2, T.text, "small", lw - 8)
    ui.text(bd[2] or "", x + 12 + lw, ty + 2, T.dim, "small", colW - 8, "right")
    for i = 1, n do
      local t, col = bd[3](i)
      ui.text(t, x + 12 + lw + i * colW, ty + 2, col or T.text, "small", colW - 8, "right")
    end
    ty = ty + rowH
  end
  -- verdict (seul = meilleure tête ; MOLE = toutes les têtes ensemble) + gadgets qui suffiraient
  local verdict, vcol
  if not need then
    verdict, vcol = L("Entre la masse de la roche pour savoir si tu peux la casser."), T.dim
  elseif best / need >= 1.25 then
    verdict, vcol = L("Facile à casser") .. (n > 1 and L(" avec une seule tête") or ""), T.ok
  elseif best / need >= 1 then
    verdict, vcol = L("Ça passe, mais de justesse : monte la puissance doucement"), T.warn
  elseif n > 1 and tot / need >= 1 then
    verdict, vcol = L("Cassable avec les ") .. n .. L(" têtes en même temps (") .. ui.fmt(tot / need * 100, 0) .. " %)", T.warn
  else
    local ok = {}
    for cls, gd in pairs(gadgets) do
      local b2, t2 = 0, 0
      for i = 1, n do local v = useful(i, gd.mods); b2 = math.max(b2, v); t2 = t2 + v end
      if (n > 1 and t2 or b2) >= need then ok[#ok + 1] = gd.name end
    end
    table.sort(ok)
    verdict = L("Trop dure pour cet équipement") .. (#ok > 0 and (L(" — ça passe avec : ") .. table.concat(ok, ", ")) or L(" — il faut plus de lasers ou un autre équipement"))
    vcol = T.bad
  end
  ui.text(verdict, x + 14, ty + 4, vcol, "bold", w - 28)
  -- une roche testée en jeu ? deux clics pour le noter (sert à vérifier le calcul)
  ty = ty + 32
  local MT = require("src.screens.minetests")
  ui.text("Tu as essayé cette roche en jeu ?", x + 14, ty + 6, T.dim, "small")
  local qx = x + 14 + ui.fonts.small:getWidth(ui.tr("Tu as essayé cette roche en jeu ?")) + 10
  local can = mass and base.resistance
  if ui.button("✓ Cassée", qx, ty, 100, 26, { font = "small", color = T.ok, disabled = not can }) and can then
    MT.add(ship, list, c, Sh, true, mass, base.resistance, base.instability, n > 1 and tot / need or best / need)
  end
  if ui.button("✕ Pas cassée", qx + 108, ty, 116, 26, { font = "small", color = T.bad, disabled = not can }) and can then
    MT.add(ship, list, c, Sh, false, mass, base.resistance, base.instability, n > 1 and tot / need or best / need)
  end
  local rows, agree, total = MT.list(), MT.score()
  local info = MT.msg or (#rows > 0 and (#rows .. L(" essai(s) noté(s)") .. (total > 0 and (L(" · calcul juste ") .. agree .. "/" .. total) or "")) or "")
  ui.text(info, qx + 236, ty + 6, T.dim, "small", w - (qx - x) - 236 - 200)
  local unsent = MT.unsent()
  if unsent > 0 and ui.button(L("Envoyer mes essais (") .. unsent .. ")", x + w - 196, ty, 182, 26, { font = "small", color = T.accent2 }) then
    MT.send_github(rows)
    MT.msg = L("GitHub s'ouvre (compte gratuit) : clique « Create ». Merci !")
  end
  ui.text(L("Vert = plus facile à miner. Résistance et instabilité : modèle communautaire d'Evergr3n et Mort13. Estimation non vérifiée : dis-nous si la roche a cassé en jeu."),
    x + 12, y + hh - 24, T.dim, "small", w - 24)
  return y + hh + gap
end


------------------------------------------------------------------------ fiche « Récupération » (salvage)
local function salv_of(it) return it and it.stats and it.stats.salv end

-- têtes de récupération (pas les rayons tracteurs), leurs modules, et le stockage interne
function Sh.salvage_parts(list)
  local heads, storage = {}, 0
  for _, sl in ipairs(list) do
    if sl.kind == "SalvageHead" and salv_of(sl.it) and salv_of(sl.it).range then heads[#heads + 1] = { slot = sl, mods = {} } end
    if sl.kind == "SalvageInternalStorage" and salv_of(sl.it) then storage = storage + (salv_of(sl.it).storage or 0) end
  end
  for _, sl in ipairs(list) do
    if sl.kind == "SalvageModifier" then
      for _, h in ipairs(heads) do if sl.holder == h.slot then h.mods[#h.mods + 1] = sl end end
    end
  end
  return heads, storage
end

local function salv_label(h)
  local port = ((h.slot.holder and h.slot.holder.port) or h.slot.port or ""):lower()
  if port:find("left") then return "Bras gauche" elseif port:find("right") then return "Bras droit"
  elseif port:find("turret") then return "Tourelle" end
  return "Tête de récupération"
end

-- module actif d'une tête : celui choisi, sinon le premier grattoir
function Sh.salv_active(h, c)
  c.salvAct = c.salvAct or {}
  local want = c.salvAct[h.slot.path]
  local first
  for _, ms in ipairs(h.mods) do
    local m = salv_of(ms.it)
    if m and m.kind == "scraper" then
      if ms.path == want then return ms end
      first = first or ms
    end
  end
  return first
end

local function mult_txt(v) return v and ("× " .. ui.fmt(v, 2)) or "—" end

function Sh.salvage_card(ship, list, c, x, y, w)
  local heads, storage = Sh.salvage_parts(list)
  if #heads == 0 then return y end
  local gap, n = 10, #heads
  local maxMods = 1
  for _, h in ipairs(heads) do maxMods = math.max(maxMods, #h.mods) end
  local colH = 26 + 36 + 58 + 4 * 19 + 10 + 20 + maxMods * 50
  local hh = 30 + 62 + colH + 26
  local cy = card(x, y, w, hh, "Récupération", "salvage")
  local bw = math.floor((w - 24 - 2 * gap) / 3)
  big(ui.fmt(storage, 0) .. " SCU", L("stockage interne de RMC"), x + 12, cy, bw, T.accent)
  big(tostring(n), n > 1 and L("têtes de récupération") or L("tête de récupération"), x + 12 + bw + gap, cy, bw, T.accent2)
  local rng = salv_of(heads[1].slot.it) and salv_of(heads[1].slot.it).range
  big(rng and (ui.fmt(rng, 0) .. " m") or "—", L("portée du rayon"), x + 12 + 2 * (bw + gap), cy, bw, T.text)
  local cw = math.floor((w - 24 - (n - 1) * gap) / n)
  local top = cy + 62
  for i, h in ipairs(heads) do
    local hx, yy = x + 12 + (i - 1) * (cw + gap), top
    ui.rect(hx, yy, cw, colH, T.bg, 5)
    ui.text(ui.upper(L(salv_label(h))), hx + 10, yy + 7, T.dim, "small", cw - 20)
    yy = yy + 26
    local sl = h.slot
    if ui.button((sl.it and sl.it.name or L("— aucune tête —")), hx + 8, yy, cw - 16, 28, { font = "bold", align = "left",
        color = sl.it and T.text or T.dim, border = (sl.cls ~= sl.def) and T.accent or nil }) then open_picker({ sl }) end
    yy = yy + 36
    local act = Sh.salv_active(h, c)
    local m = act and salv_of(act.it) or {}
    local hs = salv_of(sl.it) or {}
    local bw2 = math.floor((cw - 26) / 2)
    big(mult_txt(m.speed), L("vitesse de grattage"), hx + 8, yy, bw2, T.accent)
    big(m.eff and (ui.fmt((m.eff or 1) * (hs.eff or 1) * 100, 0) .. " %") or "—", L("efficacité (RMC récupéré)"), hx + 18 + bw2, yy, bw2, T.accent2)
    yy = yy + 58
    kv("Zone de grattage", mult_txt(m.radius), hx + 10, yy, cw - 20); yy = yy + 19
    kv("Déplacement du rayon", mult_txt(m.move), hx + 10, yy, cw - 20); yy = yy + 19
    kv("Module actif", act and act.it and act.it.name or "—", hx + 10, yy, cw - 20); yy = yy + 19
    kv("Portée", hs.range and (ui.fmt(hs.range, 0) .. " m") or "—", hx + 10, yy, cw - 20); yy = yy + 19
    yy = yy + 10
    ui.text(L("MODULES (") .. #h.mods .. ")", hx + 10, yy, T.dim, "small"); yy = yy + 20
    for _, ms in ipairs(h.mods) do
      local mm = salv_of(ms.it)
      local scr = mm and mm.kind == "scraper"
      local right = scr and 70 or 0
      if ui.button(ms.it and ms.it.name or L("+ Ajouter un module"), hx + 8, yy, cw - 16 - right - (right > 0 and 4 or 0), 26,
          { font = "small", align = "left", color = ms.it and T.text or T.accent, border = (ms.cls ~= ms.def) and T.accent or nil }) then
        open_picker({ ms })
      end
      if scr then
        local on = act == ms
        if ui.button(on and "● Actif" or "○ Choisir", hx + cw - 8 - right, yy, right, 26, { font = "small", color = on and T.ok or T.dim, active = on }) and not on then
          c.salvAct = c.salvAct or {}; c.salvAct[sl.path] = ms.path; save_cfg()
        end
      end
      local info
      if mm and scr then
        info = L("vitesse ") .. mult_txt(mm.speed) .. L(" · zone ") .. mult_txt(mm.radius) .. L(" · efficacité ") .. ui.fmt((mm.eff or 1) * 100, 0) .. " %"
      elseif mm then info = L("module tracteur")
      else info = "" end
      ui.text(info, hx + 12, yy + 29, T.dim, "small", cw - 24)
      yy = yy + 50
    end
  end
  ui.text("Un seul module gratte à la fois : choisis le module actif. Vitesse et zone sont relatives à la tête sans module.",
    x + 12, y + hh - 22, T.dim, "small", w - 24)
  return y + hh + gap
end

local function configurator(x, y, w, h, app)
  local ship
  for _, s in ipairs(data().ships) do if s.id == Sh.sel then ship = s end end
  local cy = ui.panel(x, y, w, h, "Configurateur")
  if not ship then
    Icons.draw("ship", x + w / 2, cy + 120, 40, T.line)
    ui.text("Choisis un vaisseau à gauche pour voir son équipement,\nremplacer des composants et envoyer les plans au crafting.",
      x + 16, cy + 190, T.dim, nil, w - 32, "center")
    return
  end
  local c = cfg_of(ship.id)
  local sw = os.getenv("SCC_SHIP_SWAP")          -- tests : « chemin=classe »
  if sw and not Sh.swDone then
    for one in sw:gmatch("[^;]+") do
      local pth, cl = one:match("^(.-)=(.*)$"); c.swaps[pth] = cl
    end
    local on = os.getenv("SCC_MINE_ON")
    if on then c.mineOn = c.mineOn or {}; for pth in on:gmatch("[^;]+") do c.mineOn[pth] = true end end
    Sh.swDone = true
  end
  c.qual, c.mode = c.qual or {}, c.mode or {}
  local list = slots(ship, c.swaps, c.qual, c.mode)
  if Sh.test_pick then
    for _, sl in ipairs(list) do if sl.path == Sh.test_pick then Sh.picker = { slots = { sl }, q = "" } end end
    Sh.test_pick = nil
  end
  if os.getenv("SCC_SHIP_QUAL") and not Sh.qDone then                 -- tests : « chemin » ou « chemin=qualité »
    local pth, qv = os.getenv("SCC_SHIP_QUAL"):match("^([^=]*)=?(%d*)$")
    if qv ~= "" then c.qual[pth] = { [1] = tonumber(qv), [2] = tonumber(qv), [3] = tonumber(qv) } end
    for _, sl in ipairs(slots(ship, c.swaps, c.qual, c.mode)) do if sl.path == pth and qv == "" then Sh.picker = { mode = "quality", slot = sl } end end
    list = slots(ship, c.swaps, c.qual, c.mode)
    Sh.qDone = true
  end
  -- en-tête
  ui.text(ship.name, x + 16, cy - 2, T.text, "big", w - 600)
  local m = {}
  if ship.mfr then m[#m + 1] = ship.mfr end
  if ship.role then m[#m + 1] = ship.role end
  if ship.crew then m[#m + 1] = L("équipage ") .. ship.crew end
  ui.text(table.concat(m, "  ·  "), x + 16, cy + 28, T.dim, "small", w - 600)
  local ch = Sh.changes(list)
  local nbp = #ch
  local nbuy = 0
  for _, e in ipairs(Sh.buy_list(list)) do nbuy = nbuy + e.n end
  local ser0 = require("lib.serialize").value
  local saved0
  for _, sv in ipairs(c.saved) do
    if sv.name == c.active and ser0(sv.swaps or {}) == ser0(c.swaps) and ser0(sv.qual or {}) == ser0(c.qual)
      and ser0(sv.mode or {}) == ser0(c.mode) then saved0 = sv.name end
  end
  local testSend = os.getenv("SCC_SHIP_SEND") and not Sh.sent           -- tests automatiques
  if ui.button(L("Envoyer au crafting (") .. nbp .. ")", x + w - 238, cy - 2, 222, 30,
      { color = T.accent, font = "bold", disabled = #ch == 0 and nbuy == 0 }) or testSend then
    Sh.sent = true
    send_to_queue(list, app, Sh.group_name(ship, c, saved0))
  end
  if ui.button(L("Panier (") .. nbuy .. ")", x + w - 368, cy - 2, 122, 30, { disabled = nbuy == 0, color = T.accent2 })
      or (os.getenv("SCC_SHIP_CART") and not Sh.cartDone) then
    Sh.cartDone = true
    Sh.picker = { mode = "cart" }
  end
  if ui.button("Réinitialiser", x + w - 498, cy - 2, 122, 30, { disabled = next(c.swaps) == nil and next(c.qual) == nil and c.pips == nil }) then
    c.swaps, c.qual, c.mode, c.active, c.pips, c.qname = {}, {}, {}, nil, nil, nil; Sh.cfgName = ""; save_cfg()
  end
  -- configurations enregistrées (le hangar) : composants + qualités
  local sy = cy + 46
  if Sh.cfgName == "" and c.active and not ui.has_focus() then Sh.cfgName = c.active end
  Sh.cfgName = ui.input("ship_cfg_name", x + 16, sy, 220, 26, Sh.cfgName, { placeholder = "Nom de la configuration" })
  -- configuration active modifiée depuis le dernier enregistrement ? (bouton en jaune)
  local ser, dirty = require("lib.serialize").value, false
  for _, sv in ipairs(c.saved) do
    if sv.name == c.active and (ser(sv.swaps or {}) ~= ser(c.swaps) or ser(sv.qual or {}) ~= ser(c.qual)
      or ser(sv.mode or {}) ~= ser(c.mode) or ser(sv.pips or {}) ~= ser(c.pips or {})) then dirty = true end
  end
  if ui.button(dirty and "● Enregistrer au hangar" or "Enregistrer au hangar", x + 242, sy, 170, 26,
      { disabled = Sh.cfgName == "", color = dirty and T.warn or nil, border = dirty and T.warn or nil }) then
    Sh.save_current(ship.id, Sh.cfgName)
    app.toast(L("Enregistré au hangar : ") .. Sh.cfgName)
    ui.state.focus = nil
  end
  Sh.detail = Sh.detail or {}
  local anyDet = false
  for _, v in pairs(Sh.detail) do if v then anyDet = true end end
  if ui.button(anyDet and "▴ Tout regrouper" or "▾ Tout détailler", x + w - 276, sy, 140, 26, { font = "small", color = T.dim }) then
    for _, g in ipairs(GROUPS) do Sh.detail[g.id] = not anyDet end
  end
  if ui.button(Sh.hideCards and "▼ Cartes" or "▲ Cartes", x + w - 130, sy, 114, 26, { font = "small", color = T.dim }) then
    Sh.hideCards = not Sh.hideCards; ui.scroll_reset("ship_slots")
  end
  local cxp = x + 424
  local del
  for i, sv in ipairs(c.saved) do
    local bw = ui.fonts.small:getWidth(sv.name) + 22
    if cxp + bw + 26 > x + w - 286 then break end
    local act = c.active == sv.name
    if ui.button(sv.name, cxp, sy, bw, 26, { font = "small", active = act }) then
      Sh.load_saved(ship.id, sv); app.toast(L("Configuration chargée : ") .. sv.name)
    end
    if ui.button("✕", cxp + bw + 2, sy, 22, 26, { font = "small", color = T.dim }) then del = i end
    cxp = cxp + bw + 30
  end
  if del then
    if c.active == c.saved[del].name then c.active = nil; Sh.cfgName = "" end
    table.remove(c.saved, del); save_cfg()
  end

  local t = totals(list)
  local pw = Sh.power_state(ship, list, c)
  -- tableau de bord puis emplacements, dans une seule zone défilante
  local groups, mergedOf = rows_of(list)
  local top = sy + 36
  ui.scroll_begin("ship_slots", x + 8, top, w - 16, h - (top - y) - 30)
  local ry = Sh.mining_card(ship, list, c, x + 12, top, w - 36)
  ry = Sh.rock_sim(ship, list, c, x + 12, ry, w - 36)
  ry = Sh.salvage_card(ship, list, c, x + 12, ry, w - 36)
  ry = require("src.screens.salvage").card(ship, list, c, x + 12, ry, w - 36, Sh)
  ry = require("src.screens.salvage").calc_card(ship, list, c, x + 12, ry, w - 36, Sh)
  ry = Sh.hideCards and ry or dashboard(ship, t, x + 12, ry, w - 36, pw, c, app)
  for _, g in ipairs(GROUPS) do
    local rows = groups[g.id]
    if #rows > 0 then
      Icons.draw(g.icon, x + 22, ry + 9, 7, T.accent)
      ui.text(ui.upper(g.label), x + 36, ry + 1, T.accent, "small")
      -- identiques regroupés (« 4 × ») ou détaillés un par un
      local merged = mergedOf[g.id] or merge_rows(rows)
      mergedOf[g.id] = merged
      Sh.detail = Sh.detail or {}
      if #merged < #rows then
        local det = Sh.detail[g.id]
        if ui.button(det and "▴ Regrouper" or "▾ Détailler", x + w - 140, ry, 110, 18, { font = "small", color = T.dim }) then
          Sh.detail[g.id] = not det
        end
        if not det then rows = merged end
      end
      ry = ry + 22
      for _, row in ipairs(rows) do
        local rh = slot_row(row, x + 12, ry, w - 32, c.swaps, c.qual, c.mode)
        ry = ry + rh + 4
      end
      ry = ry + 8
    end
  end
  ui.scroll_end(ry - top + 4)
  ui.text("Clique un composant pour le remplacer. « Plan » = fabricable (onglet Crafting), « Achat » = pas de plan dans le jeu.",
    x + 16, y + h - 24, T.dim, "small", w - 32)
end

-- fenêtre « Qualité des matériaux » d'un composant à fabriquer
-- propriétés où une valeur plus basse est meilleure (consommation)
local LOWER_BETTER = { quantum_fuelrequirement = true }
local function q_bands(mods, additive)
  local out = {}
  local inv = LOWER_BETTER[mods[1] and mods[1].key or ""]
  for _, m in ipairs(mods) do
    local mid = (m.m0 + m.m1) / 2
    if inv then mid = 2 * (additive and 0 or 1) - mid end
    local neutral = additive and 0 or 1
    local col = mid > neutral + 1e-6 and { T.ok[1], T.ok[2], T.ok[3], 0.55 }
      or (mid < neutral - 1e-6 and { T.bad[1], T.bad[2], T.bad[3], 0.55 } or { 1, 1, 1, 0.18 })
    out[#out + 1] = { m.q0, math.min(1000, m.q1 + 1), col }
  end
  return out
end

-- libellés et valeurs des stats touchées par la qualité : { libellé, base, effectif, format }
local function q_effects(base, eff)
  local out = {}
  local function add(label, a, b, fmt) if type(a) == "number" and type(b) == "number" then out[#out + 1] = { label, a, b, fmt } end end
  local s0, s1 = base.stats or {}, eff.stats or {}
  add("Intégrité (PV)", base.hp, eff.hp, 0)
  if base.type == "Shield" then add("Bouclier (PV)", s0.hp, s1.hp, 0) end
  if s0.mine and s1.mine then add("Puissance de minage", s0.mine.power, s1.mine.power, 0) end
  add("DPS", s0.dps, s1.dps, 1)
  add("Dégâts par coup", s0.alpha, s1.alpha, 1)
  add("Énergie produite (segments)", base.pwrGen, eff.pwrGen, 1)
  add("Refroidissement", base.coolGen, eff.coolGen, 1)
  if base.type == "QuantumDrive" then
    add("Vitesse quantique (km/s)", s0.speed, s1.speed, 0)
    add("Consommation (mSCU/Gm)", s0.fuelGm, s1.fuelGm, 2)
    if type(s0.fuelGm) == "number" and type(s1.fuelGm) == "number" then out[#out][5] = true end
  end
  return out
end

function Sh.draw_quality(Wd, Hd, app)
  local ship
  for _, s2 in ipairs(data().ships) do if s2.id == Sh.sel then ship = s2 end end
  local path = Sh.picker.slot and Sh.picker.slot.path
  if not (ship and path) then Sh.picker = nil; return end
  local c = cfg_of(ship.id)
  c.qual = c.qual or {}
  local sl
  for _, x in ipairs(slots(ship, c.swaps, c.qual, c.mode)) do if x.path == path then sl = x end end
  local bp = sl and Sh.bp_of(sl.base or sl.it)
  if not bp then Sh.picker = nil; return end
  local base = sl.base or sl.it
  local q = c.qual[path] or {}
  local w, h = math.min(760, Wd - 60), math.min(680, Hd - 60)
  local x, y = math.floor((Wd - w) / 2), math.floor((Hd - h) / 2)
  ui.rect(0, 0, Wd, Hd, { 0, 0, 0, 0.6 })
  local cy = ui.panel(x, y, w, h, "Qualité des matériaux")
  ui.text(base.name, x + 16, cy - 2, class_col(base), "big", w - 200)
  ui.text(meta(base), x + 16, cy + 28, T.dim, "small", w - 200)
  ui.text(q_label(q_set(q) and q or nil, bp), x + w - 196, cy - 2, T.accent, "big", 180, "right")
  local yy = cy + 52
  -- préréglages
  local function setall(fn)
    local nq = {}
    for i, s2 in ipairs(bp.slots) do if #(s2.mods or {}) > 0 then nq[i] = fn(s2) end end
    c.qual[path] = nq; save_cfg()
  end
  local pres = { { "MIN", function(s2) return math.max(0, (s2.opts[1] or {}).minQ or 0) end },
    { "500", function() return 500 end }, { "700", function() return 700 end },
    { "900", function() return 900 end }, { "MAX", function() return 1000 end } }
  for i, pr in ipairs(pres) do
    if ui.button(pr[1], x + 16 + (i - 1) * 70, yy, 62, 28, { font = "small" }) then setall(pr[2]) end
  end
  ui.text("MIN = qualité minimale de la recette", x + 380, yy + 6, T.dim, "small", w - 396)
  yy = yy + 40
  ui.scroll_begin("ship_quality", x + 8, yy, w - 16, h - (yy - y) - 56)
  local y0 = yy
  local changedQ = false
  for i, s2 in ipairs(bp.slots) do
    local o = s2.opts[1] or { mat = "?", qty = 0, minQ = 0 }
    local mods = s2.mods or {}
    local hasM = #mods > 0
    ui.rect(x + 12, yy, w - 40, hasM and 62 or 34, { 1, 1, 1, 0.03 }, 4)
    ui.text(s2.name, x + 22, yy + 6, T.text, "bold", w * 0.34)
    local labels = {}
    local seen = {}
    for _, m in ipairs(mods) do if not seen[m.label] then seen[m.label] = true; labels[#labels + 1] = m.label end end
    local qty = o.kind == "item" and (L("×") .. ui.fmt(o.qty, 0)) or (ui.fmt(o.qty, 2) .. " SCU")
    ui.text(o.mat .. "  ·  " .. qty .. ((o.minQ or 0) > 1 and (L("  ·  min Q ") .. o.minQ) or ""), x + 22 + w * 0.34, yy + 7, T.dim, "small", w * 0.62 - 40)
    if hasM then
      local qi = q[i] or 500
      local add = S.effect_additive(mods)
      local marks = {}
      if (o.minQ or 0) > 1 then marks[1] = { pos = o.minQ, color = T.warn } end
      local nv, ch = ui.slider("shq_" .. i, x + 22, yy + 36, w * 0.48, qi, 0, 1000, { bands = q_bands(mods, add), marks = marks, step = 5 })
      if ch then
        q[i] = nv; c.qual[path] = q; changedQ = true
      end
      if ui.button("−", x + 36 + w * 0.48, yy + 32, 24, 24, { font = "small" }) then q[i] = math.max(0, qi - 25); c.qual[path] = q; changedQ = true end
      local tv, tch = ui.qinput("shqi_" .. i, x + 64 + w * 0.48, yy + 31, 66, 26, q[i] or 500,
        { color = (o.minQ or 0) > (q[i] or 500) and T.bad or T.text, prefix = L("Q ") })
      if tch then q[i] = tv; c.qual[path] = q; changedQ = true; Sh.qdirty = true end
      if ui.button("+", x + 134 + w * 0.48, yy + 32, 24, 24, { font = "small" }) then q[i] = math.min(1000, qi + 25); c.qual[path] = q; changedQ = true end
      local v = S.effect_value(mods, q[i] or 500)
      local neutral = add and 0 or 1
      local good, bad = T.ok, T.bad
      if LOWER_BETTER[mods[1].key or ""] then good, bad = T.bad, T.ok end
      local col = v > neutral + 1e-6 and good or (v < neutral - 1e-6 and bad or T.dim)
      local pct = add and S.effect_fmt(v, true) or ((v >= 1 and "+" or "") .. ui.fmt((v - 1) * 100, 1) .. " %")
      ui.text(table.concat(labels, ", ") .. "  " .. pct, x + 170 + w * 0.48, yy + 35, col, "small", w * 0.52 - 200)
      yy = yy + 68
    else
      yy = yy + 40
    end
  end
  -- valeurs effectives
  yy = yy + 6
  ui.text("VALEURS EFFECTIVES", x + 16, yy, T.accent, "small")
  yy = yy + 20
  for _, e in ipairs(q_effects(base, sl.it)) do
    ui.text(e[1], x + 22, yy, T.text, nil, w * 0.5)
    local same = math.abs(e[2] - e[3]) < 1e-6
    ui.text(ui.fmt(e[2], e[4]) .. "  →  ", x + w * 0.52, yy, T.dim, nil, w * 0.22, "right")
    local better = (e[3] > e[2]) ~= (e[5] == true)
    ui.text(ui.fmt(e[3], e[4]), x + w * 0.74 + 4, yy, same and T.text or (better and T.ok or T.bad), "bold", w * 0.2)
    yy = yy + 22
  end
  ui.scroll_end(yy - y0 + 8)
  if changedQ then Sh.qdirty = true end
  if Sh.qdirty and not love.mouse.isDown(1) then save_cfg(); Sh.qdirty = false end
  if ui.button("Valeurs de base (Q 500)", x + 16, y + h - 44, 210, 30) then c.qual[path] = nil; save_cfg() end
  local ser, synced = require("lib.serialize").value, false
  for _, p2 in ipairs(Sh.picker.others or {}) do
    if ser(c.qual[p2] or {}) ~= ser(c.qual[path] or {}) then c.qual[p2] = c.qual[path] and copy(c.qual[path]) or nil; synced = true end
  end
  if synced and not love.mouse.isDown(1) then save_cfg() end
  if ui.button("Fermer", x + w - 146, y + h - 44, 130, 30) then
    if Sh.qdirty then save_cfg(); Sh.qdirty = false end
    Sh.picker = nil
  end
end

-- Panier : où acheter les composants (prix de la communauté UEX) ------------
local function money(n)
  local s2 = tostring(math.floor((n or 0) + 0.5)):reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", "")
  return s2
end

-- boutique choisie pour chaque article : choix du joueur, sinon répartition automatique
-- (on prend d'abord la boutique qui a le plus d'articles, puis la moins chère)
local function assign(items, chosen)
  local shops = S.shops
  local res, left = {}, {}
  for _, e in ipairs(items) do
    local offers = shops.items[e.it.guid or ""]
    e.offers = offers
    local pick = chosen[e.cls]
    if pick then
      for _, o in ipairs(offers or {}) do if o.t == pick then res[e.cls] = o end end
    end
    if not res[e.cls] and offers then left[#left + 1] = e end
  end
  -- lieux déjà au programme (pour regrouper les achats au même endroit)
  local function where(t)
    local i = shops.terminals[t] or {}
    return table.concat(i.path or {}, ">"), i.sys or ""
  end
  local places, systems = {}, {}
  for _, o in pairs(res) do local p2, sy = where(o.t); places[p2] = true; systems[sy] = true end
  while #left > 0 do
    local count, cost = {}, {}
    for _, e in ipairs(left) do
      for _, o in ipairs(e.offers) do
        count[o.t] = (count[o.t] or 0) + 1
        cost[o.t] = (cost[o.t] or 0) + o.p * e.n
      end
    end
    local function score(t)
      local p2, sy = where(t)
      return count[t] * 1e12 + (places[p2] and 1e11 or 0) + (systems[sy] and 1e10 or 0) - cost[t]
    end
    local best
    for t in pairs(count) do
      if not best or score(t) > score(best) or (score(t) == score(best) and t < best) then best = t end
    end
    local bp2, bsy = where(best)
    places[bp2], systems[bsy] = true, true
    local rest = {}
    for _, e in ipairs(left) do
      local got
      for _, o in ipairs(e.offers) do if o.t == best then got = o end end
      if got then res[e.cls] = got else rest[#rest + 1] = e end
    end
    left = rest
  end
  return res
end

local function since(t)
  if not t then return "?" end
  local d = os.time() - t
  local v
  if d < 3600 then v = math.max(1, math.floor(d / 60)) .. " min"
  elseif d < 86400 then v = math.floor(d / 3600) .. " h"
  else v = math.floor(d / 86400) .. L(" j") end
  return L("il y a %s"):format(v)
end

-- boutiques choisies pour une liste d'articles -> groupes par boutique
local function shop_groups(items, chosen)
  local pick = assign(items, chosen)
  local byShop, shopOrder, none = {}, {}, {}
  local total, nItems = 0, 0
  for _, e in ipairs(items) do
    local o = pick[e.cls]
    if o then
      local g = byShop[o.t]
      if not g then
        local t = S.shops.terminals[o.t] or {}
        g = { t = o.t, info = t, rows = {}, sum = 0 }
        byShop[o.t] = g; shopOrder[#shopOrder + 1] = g
      end
      g.rows[#g.rows + 1] = { e = e, o = o }
      g.sum = g.sum + o.p * e.n
      total = total + o.p * e.n
    else
      none[#none + 1] = e
    end
    nItems = nItems + e.n
  end
  table.sort(shopOrder, function(a2, b2)
    local pa, pb = table.concat(a2.info.path or {}, ">"), table.concat(b2.info.path or {}, ">")
    if pa ~= pb then return pa < pb end
    return (a2.info.name or "") < (b2.info.name or "")
  end)
  return shopOrder, none, total, nItems
end

-- dessine les boutiques d'une liste ; clic sur un article = boutique suivante
-- dessine les boutiques d'une liste ; menus déroulants : boutique du groupe (tous ses articles) ou d'un article
local function draw_shops(shopOrder, none, chosen, x, yy, w, sid)
  sid = sid or "shops"
  local terms = S.shops.terminals
  local function tname(t) local i = terms[t] or {}; return i.name or "?" end
  local function tsys(t) local i = terms[t] or {}; return (i.path or {})[1] or "" end
  for _, g in ipairs(shopOrder) do
    local rh = 54
    local hh = 50 + #g.rows * rh
    ui.rect(x + 14, yy, w - 44, hh, T.panel2, 6)
    -- boutique pour tout le groupe : celles qui ont au moins un de ses articles (le plus d'articles d'abord)
    local cand, byT = {}, {}
    for _, r in ipairs(g.rows) do
      for _, o in ipairs(r.e.offers or {}) do
        local c = byT[o.t]
        if not c then c = { t = o.t, n = 0, sum = 0 }; byT[o.t] = c; cand[#cand + 1] = c end
        c.n = c.n + 1; c.sum = c.sum + o.p * r.e.n
      end
    end
    table.sort(cand, function(a2, b2) if a2.n ~= b2.n then return a2.n > b2.n end return a2.sum < b2.sum end)
    local opts = {}
    for _, c in ipairs(cand) do
      opts[#opts + 1] = { c.t, tname(c.t) .. "  ·  " .. tsys(c.t) .. "  ·  " .. c.n .. "/" .. #g.rows .. "  ·  " .. money(c.sum) .. " aUEC" }
    end
    local nt, ch = ui.dropdown(sid .. "_s_" .. g.t, x + 22, yy + 4, math.min(w - 250, 420), 24, opts, g.t)
    if ch then
      for _, r in ipairs(g.rows) do
        for _, o in ipairs(r.e.offers or {}) do if o.t == nt then chosen[r.e.cls] = nt end end
      end
      save_cfg()
    end
    ui.text(table.concat(g.info.path or {}, " › "), x + 26, yy + 30, T.dim, "small", w - 220)
    ui.text(money(g.sum) .. " aUEC", x + w - 210, yy + 8, T.text, "bold", 170, "right")
    local ry = yy + 50
    for _, r in ipairs(g.rows) do
      ui.rect(x + 20, ry, w - 56, rh - 4, T.bg, 4)
      ui.text((r.e.n > 1 and (r.e.n .. " × ") or "") .. r.e.it.name, x + 30, ry + 4, class_col(r.e.it), nil, w * 0.5)
      ui.text(money(r.o.p * r.e.n) .. " aUEC", x + w - 210, ry + 4, T.text, nil, 170, "right")
      -- boutique de cet article (prix le plus bas d'abord)
      local io = {}
      for _, o in ipairs(r.e.offers or {}) do
        io[#io + 1] = { o.t, tname(o.t) .. "  ·  " .. tsys(o.t) .. "  ·  " .. money(o.p) .. " aUEC" }
      end
      local dw2 = math.min(w * 0.55, 360)
      if #io > 1 then
        local it2, ich = ui.dropdown(sid .. "_i_" .. g.t .. "_" .. r.e.cls, x + 28, ry + 24, dw2, 22, io, r.o.t)
        if ich then chosen[r.e.cls] = it2; save_cfg() end
      else
        ui.text(tname(r.o.t) .. L("  ·  seule boutique"), x + 30, ry + 27, T.dim, "small", dw2)
      end
      ui.text(money(r.o.p) .. L(" aUEC l'unité") .. "  ·  " .. since(r.o.d), x + 36 + dw2, ry + 28, T.dim, "small", w - dw2 - 110)
      ry = ry + rh
    end
    yy = yy + hh + 10
  end
  if #none > 0 then
    ui.text("INTROUVABLE EN BOUTIQUE (UEX)", x + 16, yy + 2, T.warn, "small")
    yy = yy + 20
    for _, e in ipairs(none) do
      ui.text((e.n > 1 and (e.n .. " × ") or "") .. e.it.name, x + 26, yy, T.dim, nil, w - 60)
      yy = yy + 20
    end
    yy = yy + 6
  end
  return yy
end

-- articles à acheter des setups de la file (cochés) : { {title, items} }
local function queue_cart_sections(grouped)
  local sections = {}
  local all, byCls = {}, {}
  for _, g in ipairs(S.queue_groups()) do
    if not g.off and #g.buy > 0 then
      local items, by = {}, {}
      for _, e in ipairs(g.buy) do
        local it = item(e.cls)
        if it then
          local x2 = by[e.cls]
          if not x2 then x2 = { cls = e.cls, it = it, n = 0 }; by[e.cls] = x2; items[#items + 1] = x2 end
          x2.n = x2.n + e.n
          local y2 = byCls[e.cls]
          if not y2 then y2 = { cls = e.cls, it = it, n = 0 }; byCls[e.cls] = y2; all[#all + 1] = y2 end
          y2.n = y2.n + e.n
        end
      end
      sections[#sections + 1] = { title = g.name or L("Divers"), items = items }
    end
  end
  if grouped then return sections end
  table.sort(all, function(a2, b2) return a2.it.name < b2.it.name end)
  return #all > 0 and { { items = all } } or {}
end

-- contenu d'un panier : boutiques (défilant), itinéraire et total en bas ; cadre x, y, w, h, contenu à partir de cy
function Sh.cart_body(sections, chosen, x, y, w, h, cy, sid)
  ui.scroll_begin(sid, x + 8, cy + 18, w - 16, h - (cy - y) - 142)
  local yy = cy + 22
  local total, nItems, allShops = 0, 0, {}
  if #sections == 0 then
    ui.text("Rien à acheter.", x + 16, yy, T.dim)
    yy = yy + 24
  end
  for _, sec in ipairs(sections) do
    local shopOrder, none, sub, n = shop_groups(sec.items, chosen)
    if sec.title then
      ui.text(ui.upper(sec.title), x + 16, yy, T.accent, "small", w - 220)
      ui.text(money(sub) .. " aUEC", x + w - 210, yy, T.accent, "small", 170, "right")
      yy = yy + 20
    end
    yy = draw_shops(shopOrder, none, chosen, x, yy, w, sid .. (sec.title or ""))
    total, nItems = total + sub, nItems + n
    for _, g in ipairs(shopOrder) do allShops[#allShops + 1] = g end
    if sec.title then yy = yy + 6 end
  end
  ui.scroll_end(yy - cy - 18)
  -- itinéraire et total
  local fy = y + h - 118
  ui.rect(x + 14, fy - 6, w - 28, 1, T.line)
  local stops, seen, shopsSeen, nShops = {}, {}, {}, 0
  table.sort(allShops, function(a2, b2) return table.concat(a2.info.path or {}, ">") < table.concat(b2.info.path or {}, ">") end)
  for _, g in ipairs(allShops) do
    if not shopsSeen[g.t] then shopsSeen[g.t] = true; nShops = nShops + 1 end
    local key = table.concat(g.info.path or {}, " › ")
    if not seen[key] then seen[key] = true; stops[#stops + 1] = key end
  end
  ui.text(L("Itinéraire : ") .. nShops .. L(" boutique(s) · ") .. #stops .. L(" arrêt(s)"), x + 16, fy, T.accent, "small")
  ui.text(table.concat(stops, "   →   "), x + 16, fy + 18, T.text, "small", w - 32)
  ui.text(nItems .. L(" article(s) · total"), x + 16, fy + 44, T.dim)
  ui.text(money(total) .. " aUEC", x + w - 300, fy + 38, T.text, "big", 284, "right")
  ui.text(L("Prix de la communauté UEX (uexcorp.space), téléchargés ") .. since(S.shops.fetchedT) .. ".",
    x + 16, y + h - 34, T.dim, "small", w - 180)
end

Sh.queue_cart_sections = queue_cart_sections

-- Panier : un vaisseau (mode « cart ») ou tous les setups de la file (mode « qcart »)
function Sh.draw_cart(Wd, Hd, app)
  local pk = Sh.picker
  local sections, chosen, title
  if pk.mode == "qcart" then
    S.shipcfg = S.shipcfg or { ships = {} }
    S.shipcfg.qcartShop = S.shipcfg.qcartShop or {}
    chosen = S.shipcfg.qcartShop
    sections = queue_cart_sections(S.shipcfg.cartGrouped)
    title = "Panier des setups de la file"
  else
    local ship
    for _, s2 in ipairs(data().ships) do if s2.id == Sh.sel then ship = s2 end end
    if not ship then Sh.picker = nil; return end
    local c = cfg_of(ship.id)
    c.cartShop = c.cartShop or {}
    chosen = c.cartShop
    sections = { { items = Sh.buy_list(slots(ship, c.swaps, c.qual, c.mode)) } }
    title = "Panier"
  end
  local w, h = math.min(720, Wd - 60), math.min(700, Hd - 50)
  local x, y = math.floor((Wd - w) / 2), math.floor((Hd - h) / 2)
  ui.rect(0, 0, Wd, Hd, { 0, 0, 0, 0.6 })
  local cy = ui.panel(x, y, w, h, title)
  ui.text("Choisis la boutique d'un groupe ou d'un article dans les menus (les prix les plus bas d'abord).", x + 16, cy - 4, T.dim, "small", w - 220)
  if pk.mode == "qcart" then
    local gr = S.shipcfg.cartGrouped
    if ui.button(L("Vue : ") .. ui.tr(gr and "Groupé par setup" or "Tout ensemble"), x + w - 196, cy - 8, 180, 24,
        { font = "small", color = T.accent2, border = T.accent2 }) then
      S.shipcfg.cartGrouped = not gr; save_cfg()
    end
  end
  local close = function() Sh.picker = nil end
  if not S.shops then
    ui.wrap("Les prix des boutiques ne sont pas encore téléchargés. Fais « Mettre à jour » (Internet requis) : l'app récupère les prix de la communauté UEX.",
      x + 16, cy + 24, w - 32, T.warn)
    if ui.button("Fermer", x + w - 146, y + h - 44, 130, 30) then close() end
    return
  end
  Sh.cart_body(sections, chosen, x, y, w, h, cy, "ship_cart")
  if ui.button("Fermer", x + w - 146, y + h - 40, 130, 30) then close() end
end

-- fenêtre de choix d'un composant

-- colonnes de la liste de choix pour les têtes et les modules de minage
local function mine_cell(key, sign)
  return function(cn)
    local m = mine_of(cn.it)
    local v = m and (key == "inert" and m.inert or (m.mods or {})[key])
    if not v or math.abs(v) < 0.05 then return "—", T.dim end
    return pct_txt(v), (v * sign > 0) and T.ok or T.bad
  end
end
local function mine_sort(key)
  return function(cn) local m = mine_of(cn.it); return (m and (key == "inert" and m.inert or (m.mods or {})[key])) or 0 end
end
local SHORT = { resistance = "Résist.", instability = "Instab.", window = "Fenêtre", rate = "Charge",
  shatter = "Éclat", catastrophic = "Surch.", cluster = "Regroup.", inert = "Inertes" }
local function mod_slots(it)
  local n = 0
  for _, p in ipairs((it and it.ports) or {}) do
    for _, ty in ipairs(p.types or {}) do if ty == "MiningModifier" then n = n + 1; break end end
  end
  return n
end
function Sh.mine_cols(t, craftCol)
  local function m(cn) return mine_of(cn.it) or {} end
  local cols = { { label = "Composant", w = 0.20, text = function(cn) return cn.it.name, class_col(cn.it) end, sort = function(cn) return cn.it.name end } }
  local function add(c) cols[#cols + 1] = c end
  local keys
  if t == "WeaponMining" then
    add({ label = "Fabricant", w = 0.11, text = function(cn) return cn.it.mfr or "—", T.dim end, sort = function(cn) return cn.it.mfr or "" end })
    add({ label = "Puissance", w = 0.07, align = "right", text = function(cn) local v = m(cn).power; return v and ui.fmt(v, 0) or "—", T.accent end,
      sort = function(cn) return m(cn).power or 0 end, desc = true })
    add({ label = "Extraction", w = 0.07, align = "right", text = function(cn) local v = m(cn).extract; return v and ui.fmt(v, 0) or "—", T.accent2 end,
      sort = function(cn) return m(cn).extract or 0 end, desc = true })
    add({ label = "Portée (m)", w = 0.08, align = "right", text = function(cn) local x = m(cn); return x.optRange and (ui.fmt(x.optRange, 0) .. " / " .. ui.fmt(x.maxRange, 0)) or "—" end,
      sort = function(cn) return m(cn).optRange or 0 end, desc = true })
    add({ label = "Min.", w = 0.05, align = "right", text = function(cn) local v = m(cn).throttleMin; return v and v > 0 and (ui.fmt(v * 100, 0) .. " %") or "—", T.dim end,
      sort = function(cn) return m(cn).throttleMin or 0 end })
    add({ label = "Modules", w = 0.06, align = "right", text = function(cn) return tostring(mod_slots(cn.it)) end,
      sort = function(cn) return mod_slots(cn.it) end, desc = true })
    keys = { "resistance", "instability", "window", "rate", "inert" }
  else
    add({ label = "Type", w = 0.07, text = function(cn) local x = m(cn); return x.active and L("Actif") or L("Passif"), x.active and T.warn or T.dim end,
      sort = function(cn) return m(cn).active and 0 or 1 end })
    add({ label = "Durée", w = 0.07, align = "right", text = function(cn) local x = m(cn); return x.active and (ui.fmt(x.duration, 0) .. " s × " .. (x.charges or "?")) or "—", T.dim end,
      sort = function(cn) return m(cn).duration or 0 end, desc = true })
    local function mul(key, col)
      return function(cn) local v = m(cn)[key]; if not v then return "—", T.dim end
        return "× " .. ui.fmt(v, 2), v > 1 and T.ok or T.bad end
    end
    add({ label = "Puissance", w = 0.07, align = "right", text = mul("power"), sort = function(cn) return m(cn).power or 1 end, desc = true })
    add({ label = "Extraction", w = 0.07, align = "right", text = mul("extract"), sort = function(cn) return m(cn).extract or 1 end, desc = true })
    keys = { "resistance", "instability", "window", "rate", "shatter", "catastrophic", "inert" }
  end
  local sign = {}
  for _, mr in ipairs(MINE_ROWS) do sign[mr[1]] = mr[3] end
  local kw = (t == "WeaponMining") and 0.06 or 0.055
  for _, k in ipairs(keys) do
    add({ label = SHORT[k], w = kw, align = "right", text = mine_cell(k, sign[k]), sort = mine_sort(k) })
  end
  cols[#cols + 1] = craftCol
  return cols
end


-- Blindage d'un vaisseau : seuils de déflexion (physique, énergie) et multiplicateurs de dégâts
function Sh.armor_of(shipId)
  local d = S.ships
  if not d or not shipId then return nil end
  for _, sp in ipairs(d.ships or {}) do
    if sp.id == shipId then
      for _, e in ipairs(sp.loadout or {}) do
        local it = d.items[e.item or ""]
        if it and it.type == "Armor" and it.stats then return it.stats, sp end
      end
      return nil, sp
    end
  end
end

-- Dégâts d'une arme contre un blindage : chaque projectile dont les dégâts d'un type ne dépassent pas
-- le seuil de déflexion de ce type est dévié (0 dégât) ; sinon le multiplicateur du blindage s'applique.
-- Retourne (alpha effectif, dégâts par projectile, nombre de types déviés, nombre de types)
local DT = { physical = 1, energy = 2, distortion = 3 }
function Sh.vs_armor(it, armor)
  local st = it and it.stats or {}
  local types = st.dmgTypes or {}
  local per, eff, defl, n = 0, 0, 0, 0
  for k, v in pairs(types) do
    if v > 0 then
      n = n + 1
      per = per + v
      local i = DT[k]
      local thr = i and armor.deflect and armor.deflect[i] or 0
      if v <= thr then defl = defl + 1
      else eff = eff + v * ((i and armor.dmgMul and armor.dmgMul[i]) or 1) end
    end
  end
  if per <= 0 or not st.alpha then return nil, per, defl, n end
  return st.alpha * eff / per, per, defl, n
end

function Sh.draw_picker(Wd, Hd, app)
  if Sh.picker.mode == "quality" then return Sh.draw_quality(Wd, Hd, app) end
  if Sh.picker.mode == "cart" or Sh.picker.mode == "qcart" then return Sh.draw_cart(Wd, Hd, app) end
  local pk = Sh.picker
  local sl = pk.slots[1]
  local ship
  for _, s in ipairs(data().ships) do if s.id == Sh.sel then ship = s end end
  if not ship or not sl then Sh.picker = nil; return end
  local c = cfg_of(ship.id)
  local w, h = math.min(1100, Wd - 60), math.min(640, Hd - 80)
  local x, y = math.floor((Wd - w) / 2), math.floor((Hd - h) / 2)
  ui.rect(0, 0, Wd, Hd, { 0, 0, 0, 0.6 })
  local cy = ui.panel(x, y, w, h, "Choisir un composant")
  local def = sl.defIt
  def = def or (sl.kind and { type = sl.kind, size = sl.pdef and sl.pdef.max })
  ui.text(L("Emplacement : ") .. (def and (ui.tr(TYPEFR[def.type] or def.type) .. "  ·  S" .. (sl.pdef and sl.pdef.max or def.size)) or "?")
    .. (#pk.slots > 1 and ("  ·  " .. #pk.slots .. L(" emplacements")) or ""), x + 16, cy, T.dim, "small")
  pk.q = ui.input("ship_pick_q", x + w - 316, cy - 6, 300, 26, pk.q, { placeholder = "Filtrer…" })
  local t = def and def.type
  local isW = t == "WeaponGun"
  local all = candidates(sl)
  local top = cy + 28
  -- filtres selon le type de composant : { titre « tous », valeurs ordonnées, libellé, valeur d'un composant }
  local dims = {}
  if isW then
    dims = {
      { L("Tous types"), { "ball", "laser", "dist" }, function(k) return ui.tr(Sh.WTYPE_FR[k]) end,
        function(it) return (Sh.weapon_kind(it)) end },
      { L("Toutes familles"), { "repeater", "cannon", "scatter", "gatling", "beam", "rockets" }, function(k) return ui.tr(Sh.WFAM_FR[k]) end,
        function(it) local _, f = Sh.weapon_kind(it); return f end },
    }
  elseif t == "Missile" then
    dims = {
      { L("Tous guidages"), { "Infrared", "Electromagnetic", "CrossSection" }, function(k) return ui.tr(TRACK[k] or k) end,
        function(it) return (it.stats or {}).track end },
    }
  elseif t == "Shield" or t == "Cooler" or t == "PowerPlant" or t == "QuantumDrive" or t == "Radar" then
    dims = {
      { L("Toutes classes"), { "Civilian", "Military", "Industrial", "Stealth", "Competition" },
        function(k) return ui.tr((X.CLASS[k] or { k })[1]) end, function(it) return it.cls end },
      { L("Tous grades"), { "A", "B", "C", "D" }, function(k) return L("Grade ") .. k end, function(it) return it.grade end },
    }
  end
  pk.f = pk.f or {}
  Sh._chipsEnd = nil
  if #dims > 0 then
    local fx = x + 16
    for di, dm in ipairs(dims) do
      local has = {}
      for _, cnd in ipairs(all) do local v = dm[4](cnd.it); if v then has[v] = true end end
      local n = 0
      for _, k in ipairs(dm[2]) do if has[k] then n = n + 1 end end
      if n > 1 then
        local function chip(label, active)
          local wd = math.max(70, ui.fonts.small:getWidth(label) + 22)
          local b = ui.button(label, fx, cy + 24, wd, 26, { font = "small", active = active })
          fx = fx + wd + 6
          return b
        end
        if chip(dm[1], not pk.f[di]) then pk.f[di] = nil end
        for _, k in ipairs(dm[2]) do
          if has[k] and chip(dm[3](k), pk.f[di] == k) then pk.f[di] = (pk.f[di] ~= k) and k or nil end
        end
        fx = fx + 18
        Sh._chipsEnd = fx - 24   -- fin du dernier bouton
        top = cy + 58
      end
    end
  end
  -- armes : blindage cible (seuil de déflexion du vaisseau choisi)
  local tgtArmor
  if isW then
    local opts = { { "", L("Blindage cible : aucun") } }
    for _, sp in ipairs((S.ships and S.ships.ships) or {}) do
      if sp.kind ~= "ground" then opts[#opts + 1] = { sp.id, L("Contre : ") .. sp.name } end
    end
    local ddx, ddy = x + w - 316, cy + 24
    if Sh._chipsEnd and Sh._chipsEnd > ddx - 8 then ddy = cy + 58 end   -- pas de place à côté des filtres : rangée suivante
    local nv, ch = ui.dropdown("pick_armor", ddx, ddy, 300, 26, opts, S.config.armorTarget or "")
    if ch then S.config.armorTarget = nv ~= "" and nv or nil; S.save_config() end
    tgtArmor = S.config.armorTarget and Sh.armor_of(S.config.armorTarget)
    top = math.max(top, ddy + 34)
  end
  local rows = {}
  for _, cnd in ipairs(all) do
    local ok = W.search_match(cnd.it.name, pk.q) or W.search_match(cnd.it.mfr or "", pk.q)
    for di, dm in ipairs(dims) do
      if ok and pk.f[di] and dm[4](cnd.it) ~= pk.f[di] then ok = false end
    end
    if ok then rows[#rows + 1] = cnd end
  end
  local function stat(cnd)
    local it, s = cnd.it, cnd.it.stats or {}
    if t == "WeaponGun" or t == "WeaponMining" then return s.dps
    elseif t == "Missile" then return s.dmg
    elseif t == "Shield" then return s.hp
    elseif t == "PowerPlant" then return it.pwrGen
    elseif t == "Cooler" then return it.coolGen
    elseif t == "QuantumDrive" then return s.speed
    elseif t == "Radar" then return (s.sens or {})[1]
    elseif t == "MissileLauncher" then return #(it.ports or {})
    elseif t == "Turret" then return ((it.ports or {})[1] or {}).max end
    return it.pwr
  end
  table.sort(rows, function(a, b)
    local va, vb = stat(a) or 0, stat(b) or 0
    if va ~= vb then return va > vb end
    return a.it.name < b.it.name
  end)
  local STAT = { WeaponGun = "DPS", WeaponMining = "DPS", Missile = "Dégâts", Shield = "PV", PowerPlant = "Segments",
    Cooler = "Refroid.", QuantumDrive = "km/s", Radar = "Sensibilité", MissileLauncher = "Missiles", Turret = "Arme max" }
  local cur = sl.cls
  local showPwr = not (isW or t == "Missile" or t == "MissileLauncher" or t == "Turret" or t == "PowerPlant")
  local cols = {
    { label = "Composant", w = showPwr and 0.23 or 0.26, text = function(cn) return cn.it.name, class_col(cn.it) end, sort = function(cn) return cn.it.name end },
    { label = "Fabricant", w = showPwr and 0.13 or 0.17, text = function(cn) return cn.it.mfr or "—", T.dim end, sort = function(cn) return cn.it.mfr or "" end },
  }
  if t == "Missile" then
    cols[#cols + 1] = { label = "Guidage", w = 0.15, text = function(cn) local k = (cn.it.stats or {}).track; return k and ui.tr(TRACK[k] or k) or "—" end,
      sort = function(cn) return (cn.it.stats or {}).track or "" end }
  elseif isW then
    cols[#cols + 1] = { label = "Type", w = 0.15, text = function(cn) local l = weapon_label(cn.it); return l ~= "" and l or "—" end,
      sort = function(cn) local a, b = Sh.weapon_kind(cn.it); return (a or "") .. (b or "") end }
  else
    cols[#cols + 1] = { label = "Grade", w = 0.06, text = function(cn) return cn.it.grade or "—" end, sort = function(cn) return cn.it.grade or "Z" end }
    cols[#cols + 1] = { label = "Classe", w = 0.09, text = function(cn) local ci = X.CLASS[cn.it.cls or ""]; return ci and ci[1] or "—", class_col(cn.it) end,
      sort = function(cn) return cn.it.cls or "" end }
  end
  for _, cc in ipairs({
    { label = STAT[t] or "Énergie", w = 0.08, align = "right", text = function(cn) local v = stat(cn); return v and ui.fmt(v, v < 10 and 2 or 0) or "—" end,
      sort = function(cn) return stat(cn) or 0 end, desc = true },
  }) do cols[#cols + 1] = cc end
  -- armes : dégâts alpha (par tir) et pénétration, aussi importants que le DPS
  if isW then
    local function st(cn) return cn.it.stats or {} end
    cols[#cols + 1] = { label = "Alpha", w = 0.07, align = "right",
      text = function(cn) local v = st(cn).alpha; return v and ui.fmt(v, v < 10 and 1 or 0) or "—", T.accent end,
      sort = function(cn) return st(cn).alpha or 0 end, desc = true }
    cols[#cols + 1] = { label = "Par proj.", w = 0.08, align = "right",
      text = function(cn) local _, per = Sh.vs_armor(cn.it, {}); return per and per > 0 and ui.fmt(per, per < 10 and 1 or 0) or "—" end,
      sort = function(cn) local _, per = Sh.vs_armor(cn.it, {}); return per or 0 end, desc = true }
    if tgtArmor then
      cols[#cols + 1] = { label = "Vs blindage", w = 0.09, align = "right",
        text = function(cn)
          local ea, _, defl, n = Sh.vs_armor(cn.it, tgtArmor)
          if not ea then return "—", T.dim end
          if ea <= 0 then return L("dévié"), T.bad end
          return ui.fmt(ea, ea < 10 and 1 or 0), defl > 0 and T.warn or T.ok
        end,
        sort = function(cn) return (Sh.vs_armor(cn.it, tgtArmor)) or 0 end, desc = true }
    end
    cols[#cols + 1] = { label = "Pénétration", w = 0.1, align = "right",
      text = function(cn) local v = st(cn).pen; return v and (ui.fmt(v * 100, 1) .. " cm") or "—" end,
      sort = function(cn) return st(cn).pen or 0 end, desc = true }
  end
  -- énergie : minimum pour allumer le composant (bloc indivisible) et pastilles au maximum
  if showPwr then
    local function units(cn) return cn.it.pwr and math.max(1, math.floor(cn.it.pwr + 0.5)) end
    cols[#cols + 1] = { label = "Min. én.", w = 0.065, align = "right",
      text = function(cn) local u = units(cn); return u and tostring(Pw.floor_of(u, cn.it.minFrac)) or "—", T.accent2 end,
      sort = function(cn) local u = units(cn); return u and Pw.floor_of(u, cn.it.minFrac) or 99 end }
    cols[#cols + 1] = { label = "Énergie", w = 0.065, align = "right",
      text = function(cn) local u = units(cn); return u and tostring(u) or "—" end,
      sort = function(cn) return units(cn) or 99 end }
  end
  for _, cc in ipairs({
    { label = "EM", w = showPwr and 0.05 or 0.06, align = "right", text = function(cn) return cn.it.em and ui.fmt(cn.it.em, 0) or "—", T.dim end,
      sort = function(cn) return cn.it.em or 0 end },
    { label = "PV", w = 0.06, align = "right", text = function(cn) return cn.it.hp and ui.fmt(cn.it.hp, 0) or "—", T.dim end,
      sort = function(cn) return cn.it.hp or 0 end, desc = true },
    { label = isW and "Vitesse (m/s) · portée" or "Détails", w = isW and 0.12 or (showPwr and 0.12 or 0.16), text = function(cn)
        if isW then   -- DPS et alpha ont leurs colonnes : ici la vitesse du projectile et la portée
          local st = cn.it.stats or {}
          return (st.speed and ui.fmt(st.speed, 0) or "—") .. (st.range and (" · " .. ui.fmt(st.range / 1000, 2) .. " km") or ""), T.dim
        end
        return Sh.key_stats(cn.it), T.dim end },
    { label = "Plan", w = 0.08, align = "right", text = function(cn) local cs = CRAFT[craft_state(cn.it)]; return cs[1], cs[2] end,
      sort = function(cn) local s2 = craft_state(cn.it); return s2 == "owned" and 0 or (s2 == "craft" and 1 or 2) end },
  }) do cols[#cols + 1] = cc end
  if t == "SalvageModifier" then
    local function sv(cn) return (cn.it.stats and cn.it.stats.salv) or {} end
    local function mul(key) return function(cn) local v = sv(cn)[key]; if not v then return "—", T.dim end
      return "× " .. ui.fmt(v, 2), (key == "move" or key == "speed") and (v >= 1 and T.ok or T.bad) or (v > 1 and T.ok or T.text) end end
    cols = {
      { label = "Composant", w = 0.26, text = function(cn) return cn.it.name end, sort = function(cn) return cn.it.name end },
      { label = "Type", w = 0.12, text = function(cn) return sv(cn).kind == "tractor" and L("Tracteur") or L("Grattoir"), T.dim end,
        sort = function(cn) return sv(cn).kind or "" end },
      { label = "Vitesse", w = 0.1, align = "right", text = mul("speed"), sort = function(cn) return sv(cn).speed or 0 end, desc = true },
      { label = "Zone", w = 0.1, align = "right", text = mul("radius"), sort = function(cn) return sv(cn).radius or 0 end, desc = true },
      { label = "Efficacité", w = 0.1, align = "right", text = function(cn) local v = sv(cn).eff
          return v and (ui.fmt(v * 100, 0) .. " %") or "—", v and (v >= 1 and T.ok or T.warn) or T.dim end,
        sort = function(cn) return sv(cn).eff or 0 end, desc = true },
      { label = "Déplacement", w = 0.1, align = "right", text = mul("move"), sort = function(cn) return sv(cn).move or 0 end, desc = true },
      cols[#cols],
    }
  end
  if t == "WeaponMining" or t == "MiningModifier" then
    cols = Sh.mine_cols(t, cols[#cols])
    -- modules sans effet (gabarits) et modules de véhicule au sol (ROC) : pas pour un vaisseau
    if t == "MiningModifier" then
      local keep = {}
      for _, cn in ipairs(rows) do
        local m = mine_of(cn.it) or {}
        local any = m.power or m.extract or m.inert or next(m.mods or {})
        local ground = (cn.it.name or ""):find("^ROC") or (cn.cls or ""):find("ROC") or (cn.cls or ""):lower():find("geo")
        if any and (not ground or cn.cls == sl.cls) then keep[#keep + 1] = cn end
      end
      rows = keep
    end
  end
  local r = W.table("ship_pick", x + 8, top, w - 16, h - (top - y) - 48, cols, rows,
    { selected = function(cn) return cn.cls == cur end, empty = "Aucun composant compatible" })
  if r then
    for _, s2 in ipairs(pk.slots) do c.swaps[s2.path] = (r.cls ~= s2.def) and r.cls or nil end
    save_cfg()
    Sh.picker = nil
  end
  if ui.button("Remettre l'original", x + 16, y + h - 42, 180, 30) then
    for _, s2 in ipairs(pk.slots) do c.swaps[s2.path] = nil end
    save_cfg(); Sh.picker = nil
  end
  -- déséquiper : laisser l'emplacement vide (ex. enlever un refroidisseur)
  if cur and ui.button(#pk.slots > 1 and L("Retirer (") .. #pk.slots .. L(" emplacements)") or "Retirer (laisser vide)", x + 206, y + h - 42, 220, 30, { color = T.warn }) then
    for _, s2 in ipairs(pk.slots) do c.swaps[s2.path] = s2.def and Sh.EMPTY or nil end
    save_cfg(); Sh.picker = nil
  end
  if ui.button("Fermer", x + w - 146, y + h - 42, 130, 30) then Sh.picker = nil end
end

function Sh.back() if Sh.picker then Sh.picker = nil end end

function Sh.draw(x, y, w, h, app)
  Sh.app = app
  local lw = math.max(280, math.floor(w * 0.24))
  ship_list(x, y, lw, h)
  configurator(x + lw + 10, y, w - lw - 10, h, app)
end

return Sh
