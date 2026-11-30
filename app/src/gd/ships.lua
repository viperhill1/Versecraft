-- Vaisseaux, équipement d'origine et catalogue des composants, lus dans la base du jeu (DataCore).
-- Les définitions de coque (Vehicles/Implementations/Xml) sont chiffrées par CIG : on ne les lit pas
-- (pas de masse, de PV de coque ni de taille maximale des emplacements libres).
-- Sortie : { ships = { {id, name, kind, mfr, role, career, crew, loadout = {noeuds}} }, items = { [classe] = fiche } }
-- noeud = { port = nom, item = classe (facultatif), kids = {noeuds} (facultatif) }
local S = {}

-- types de composants gardés dans l'équipement d'origine et le catalogue
local KEEP = {}
for t in ([[Shield Cooler PowerPlant QuantumDrive Radar WeaponGun WeaponMining Missile MissileLauncher Turret
  TurretBase UtilityTurret WeaponDefensive TractorBeam SalvageHead MiningModifier FlightController MainThruster
  ManneuverThruster FuelTank QuantumFuelTank FuelIntake Armor LifeSupportGenerator EMP QuantumInterdictionGenerator
  SelfDestruct SalvageModifier SalvageInternalStorage ToolArm]]):gmatch("%a+") do KEEP[t] = true end
-- types que le joueur peut remplacer (le catalogue en liste toutes les variantes)
local SWAP = {}
for t in ([[Shield Cooler PowerPlant QuantumDrive Radar WeaponGun WeaponMining Missile MissileLauncher Turret
  WeaponDefensive TractorBeam SalvageHead MiningModifier SalvageModifier]]):gmatch("%a+") do SWAP[t] = true end
S.KEEP, S.SWAP = KEEP, SWAP

-- variantes de vaisseaux à ignorer (IA, tests, missions, épaves…)
local SKIP = {}
for w in ([[ai npc test tutorial template unmanned wreck derelict s42 sq42 hijacked boarded crim piano fleetweek
  eaobjective cinematic indestructible showdown collector mission arena prison dummy static nointerior noint hangar
  gamemode derby pir pirate outlaw xenothreat cfp security bounty swarm halloween invictus]]):gmatch("%S+") do SKIP[w] = true end
local function skip_ship(cls)
  local l = cls:lower()
  for part in l:gmatch("[^_]+") do
    if SKIP[part] or part:match("^tier%d$") or part:match("^bis%d*$") then return true end
  end
  return l:find("ea_", 1, true) ~= nil or l:find("nine_tails", 1, true) ~= nil or l:find("ninetails", 1, true) ~= nil
end
local SKIP_ITEM = { "_ai_", "_npc", "test", "template", "_fake", "dummy", "placeholder", "_cinematic", "_s42" }

local GRADES = { "A", "B", "C", "D", "E" }

local function r(x, n)
  if type(x) ~= "number" then return x end
  local m = 10 ^ (n or 2)
  return math.floor(x * m + 0.5) / m
end
local function list(t) return type(t) == "table" and t or {} end
local function tbl(t) return type(t) == "table" and t or nil end
local function isref(v) return type(v) == "table" and v._record ~= nil end
local function suffix(rec) return (rec:match("^[^%.]+%.(.*)$")) or rec end

local function comps(e)
  local out = {}
  for _, c in ipairs(list(e and e.Components)) do
    if type(c) == "table" and c._type then out[c._type] = c end
  end
  return out
end

-- consommation / production de ressources à l'état « en marche » (1er état)
local function res_deltas(rc)
  local out = {}
  local st = tbl(list(rc and rc.states)[1])
  if not st then return out end
  for _, dl in ipairs(list(st.deltas)) do
    if type(dl) == "table" then
      for kind, key in pairs({ consumption = "use", generation = "gen" }) do
        local a = tbl(dl[kind])
        if a then
          local u = tbl(a.resourceAmountPerSecond) or {}
          local v = u.units or u.standardResourceUnits
          if v and v ~= 0 and a.resource then
            out[a.resource] = out[a.resource] or {}
            out[a.resource][key] = r(v, 3)
            if kind == "consumption" and (dl.minimumConsumptionFraction or 0) > 0 then
              out[a.resource].minFrac = r(dl.minimumConsumptionFraction, 4)
            end
          end
        end
      end
    end
  end
  return out, st
end

-- paliers de puissance (bas / moyen / haut) : { {début, multiplicateur}, … } ; nil si tous neutres
local function power_ranges(st)
  local pr = tbl(st and st.powerRanges)
  if not pr then return nil end
  local out, useful = {}, false
  for _, k in ipairs({ "low", "medium", "high" }) do
    local x = tbl(pr[k])
    if x then
      out[#out + 1] = { x.start or 0, r(x.modifier or 1, 4) }
      if (x.modifier or 1) ~= 1 then useful = true end
    end
  end
  return useful and out or nil
end

-- courbe de Bézier d'une affectation de capacité (sans la 1re et la dernière poignée, comme erkul)
-- Minage : modificateurs des têtes, modules et gadgets (en %, multiplicatifs)
local MINE_KEYS = {
  laserInstability = "instability", resistanceModifier = "resistance",
  optimalChargeWindowSizeModifier = "window", optimalChargeWindowRateModifier = "rate",
  shatterdamageModifier = "shatter", clusterFactorModifier = "cluster",
  catastrophicChargeWindowRateModifier = "catastrophic",
}
local function mine_mods(m, out, depth)
  out = out or {}
  if type(m) ~= "table" or (depth or 0) > 6 then return out end
  for k, v in pairs(m) do
    local key = MINE_KEYS[k]
    if key and type(v) == "table" and type(v.value) == "number" then
      if v.value ~= 0 then out[key] = r(v.value, 2) end
    elseif type(v) == "table" then
      mine_mods(v, out, (depth or 0) + 1)
    end
  end
  return out
end
local function filter_of(fp)
  local f = type(fp) == "table" and type(fp.filterModifier) == "table" and fp.filterModifier
  return f and type(f.value) == "number" and f.value ~= 0 and r(f.value, 2) or nil
end

local function curve_points(c, ref)
  local rec = isref(ref) and c:rec(ref, 4)
  local pts = list(rec and tbl(rec.inputOutputMapping) and rec.inputOutputMapping.points)
  local out = {}
  for i = 2, #pts - 1 do
    local p = pts[i]
    if type(p) == "table" then out[#out + 1] = { r(p.x or 0, 4), r(p.y or 0, 4) } end
  end
  return #out >= 2 and out or nil
end

local function dmg_total(di)
  if type(di) ~= "table" then return 0, nil end
  local tot, parts = 0, nil
  for k, v in pairs(di) do
    if type(k) == "string" and k:find("^Damage") and type(v) == "number" and v >= 0.005 then
      parts = parts or {}
      parts[k:sub(7):lower()] = r(v, 2)
      tot = tot + v
    end
  end
  return tot, parts
end

-- 1er mode de tir -> cadence (coups/min), projectiles par coup, multiplicateur, nom du mode
local function fire(actions)
  for _, fa in ipairs(list(actions)) do
    if type(fa) == "table" then
      local t = fa._type or ""
      if t:find("Sequence") then
        for _, se in ipairs(list(fa.sequenceEntries)) do
          if type(se) == "table" and tbl(se.weaponAction) then return fire({ se.weaponAction }) end
        end
      elseif t:find("Charged") and tbl(fa.weaponAction) then
        return fire({ fa.weaponAction })
      elseif fa.fireRate and fa.fireRate > 0 then
        local lp = tbl(fa.launchParams) or {}
        local mode = t:gsub("^SWeaponActionFire", ""):gsub("Params$", "")
        return fa.fireRate, (lp.pelletCount and lp.pelletCount > 0) and lp.pelletCount or 1, lp.damageMultiplier or 1, mode
      elseif t:find("Beam") then
        return nil, nil, nil, "Beam"
      end
    end
  end
end

function S.extract(c, log)
  local d = c.d
  local ents = {}                    -- classe -> enregistrement
  for i = 0, d.nRec - 1 do
    local rec = d.recs[i]
    if d.sname[rec.si] == "EntityClassDefinition" then ents[suffix(rec.rname)] = rec end
  end
  local items = {}                   -- classe -> fiche (false = ignorée)

  local function name_of(key, fallback)
    local n = c:T(key)
    n = n and n:gsub("\\n", " "):gsub("^%s+", ""):gsub("%s+$", "")
    if n and n ~= "" and not n:upper():find("PLACEHOLDER") and not n:find("^@") then return n end
    return fallback
  end

  local function attach_of(rec)
    local e = d:record(rec, 1)
    local a = comps(e).SAttachableComponentParams
    return a and tbl(a.AttachDef)
  end

  local function ammo(ref)
    local a = c:rec(ref, 6)
    if not a then return {} end
    local pp = tbl(a.projectileParams) or {}
    local tot, parts = dmg_total(pp.damage)
    if tot == 0 then
      local ex = tbl((tbl(pp.detonationParams) or {}).explosionParams) or {}
      tot, parts = dmg_total(ex.damage)
    end
    local pen = tbl(pp.penetrationParams) or tbl(a.penetrationParams) or {}
    return { dmg = tot, types = parts, speed = a.speed, life = a.lifetime, pen = pen.basePenetrationDistance }
  end

  local function item(cls)
    local v = items[cls]
    if v ~= nil then return v or nil end
    local rec = ents[cls]
    local att = rec and attach_of(rec)
    if not att or not KEEP[att.Type] then items[cls] = false; return nil end
    local e = d:record(rec, 7)
    local C = comps(e)
    att = tbl(C.SAttachableComponentParams.AttachDef)
    local t = att.Type
    local loc = tbl(att.Localization) or {}
    local desc = (c:T(loc.Description) or ""):gsub("\\n", "\n"):gsub("\194\160", " ")
    local mfr
    if isref(att.Manufacturer) then
      local m = c:rec(att.Manufacturer, 1) or {}
      mfr = c:T(tbl(m.Localization) and m.Localization.Name)
      if not mfr or mfr == "" or mfr:find("PLACEHOLDER") then mfr = (m.Code ~= "" and m.Code) or nil end
    end
    local it = { name = name_of(loc.Name, cls), type = t, sub = (att.SubType ~= "UNDEFINED" and att.SubType ~= "") and att.SubType or nil,
      size = att.Size, grade = GRADES[att.Grade], cls = desc:match("Class:%s*(%a+)"), mfr = mfr, guid = rec.guid }
    local hc = C.SHealthComponentParams
    if hc and hc.Health and hc.Health > 0 then it.hp = r(hc.Health, 0) end
    local rd, st = res_deltas(C.ItemResourceComponentParams)
    if rd.Power then it.pwr, it.pwrGen, it.minFrac = rd.Power.use, rd.Power.gen, rd.Power.minFrac end
    it.pr = power_ranges(st)
    if rd.Coolant then it.coolUse, it.coolGen = rd.Coolant.use, rd.Coolant.gen end
    if st then
      local sp = tbl(st.signatureParams) or {}
      local em, ir = tbl(sp.EMSignature), tbl(sp.IRSignature)
      if em and em.nominalSignature and em.nominalSignature > 0 then it.em = r(em.nominalSignature, 0) end
      if ir and ir.nominalSignature and ir.nominalSignature > 0 then it.ir = r(ir.nominalSignature, 0) end
    end
    local s
    local p = C.SCItemShieldGeneratorParams
    if p then
      s = { hp = r(p.MaxShieldHealth, 0), regen = r(p.MaxShieldRegen, 1), downDelay = r(p.DownedRegenDelay, 2),
        dmgDelay = r(p.DamagedRegenDelay, 2) }
      local rs = list(p.ShieldResistance)
      if #rs >= 3 then s.resist = { r(rs[1].Max or 0, 3), r(rs[2].Max or 0, 3), r(rs[3].Max or 0, 3) } end
      local ab = list(p.ShieldAbsorption)
      if #ab >= 3 then s.absorb = { r(ab[1].Max or 0, 3), r(ab[2].Max or 0, 3), r(ab[3].Max or 0, 3) } end
    end
    p = C.SCItemQuantumDriveParams
    if p then
      local q = tbl(p.params) or {}
      s = { speed = r((q.driveSpeed or 0) / 1000, 0), spool = r(q.spoolUpTime, 1), cooldown = r(q.cooldownTime, 1),
        fuel = r(p.quantumFuelRequirement, 5) }
      -- consommation en voyage (état « Travelling ») : millièmes de SCU par Gm (même calcul qu'erkul / spviewer)
      for _, dl in ipairs(list((tbl(q.travellingState) or {}).deltas)) do
        local cs = type(dl) == "table" and tbl(dl.consumption)
        if cs and cs.resource == "QuantumFuel" then
          local u = tbl(cs.resourceAmountPerSecond) or {}
          s.fuelGm = u.microResourceUnits or (u.standardResourceUnits and u.standardResourceUnits * 1e6) or nil
        end
      end
    end
    p = C.SCItemRadarComponentParams
    if p then
      s = { sens = {} }
      for i, x in ipairs(list(p.signatureDetection)) do
        if i > 4 then break end
        s.sens[i] = r(type(x) == "table" and x.sensitivity or 0, 2)
      end
    end
    p = C.SCItemWeaponComponentParams
    if p and (t == "WeaponGun" or t == "WeaponMining" or t == "WeaponDefensive") then
      local ac = C.SAmmoContainerComponentParams or {}
      local a = ammo(ac.ammoParamsRecord)
      local rate, pel, mul, mode = fire(p.fireActions)
      s = { mode = mode }
      if rate then
        local alpha = (a.dmg or 0) * pel * mul
        s.rate, s.alpha, s.dps = rate, r(alpha, 1), r(alpha * rate / 60, 1)
      end
      s.dmgTypes = a.types
      if a.pen and a.pen > 0 then s.pen = r(a.pen, 4) end   -- pénétration (m)
      if a.speed and a.speed > 0 then
        s.speed = r(a.speed, 0)
        if a.life then s.range = r(a.speed * a.life, 0) end
      end
      if ac.maxAmmoCount and ac.maxAmmoCount > 0 then s.ammo = ac.maxAmmoCount end
      -- réserve d'énergie des armes (lasers…) : charge max, recharge par seconde, délai avant recharge
      local rg = tbl(p.weaponRegenConsumerParams)
      if rg and (rg.maxAmmoLoad or 0) > 0 and (rg.maxRegenPerSec or 0) > 0 then
        s.regen = { ammo = rg.maxAmmoLoad, rps = r(rg.maxRegenPerSec, 3), cd = r(rg.regenerationCooldown, 3) }
      end
    end
    -- tête de minage : puissance du laser, puissance d'extraction, portées, accélérateur minimum, modificateurs
    local mp = C.SEntityComponentMiningLaserParams
    if mp and t == "WeaponMining" then
      local wp = C.SCItemWeaponComponentParams or {}
      local m = { throttleMin = r(mp.throttleMinimum or 0, 3), mods = mine_mods(mp.miningLaserModifiers), inert = filter_of(mp.filterParams) }
      for _, fa in ipairs(list(wp.fireActions)) do
        if type(fa) == "table" then
          local dps = tbl(fa.damagePerSecond)
          local e = dps and dps.DamageEnergy
          if e and e > 0 then
            if fa.hitType == "Extraction" then m.extract = r(e, 1)
            elseif not m.power then
              m.power = r(e, 1)
              m.optRange, m.maxRange = r(fa.fullDamageRange, 0), r(fa.zeroDamageRange, 0)
            end
          end
        end
      end
      s = s or {}
      s.mine = m
    end
    -- module de minage : multiplicateurs de puissance et d'extraction, modificateurs, durée et charges (actifs)
    local am = C.EntityComponentAttachableModifierParams
    if am and t == "MiningModifier" then
      local m = { mods = {} }
      for _, x in ipairs(list(am.modifiers)) do
        if type(x) == "table" then
          if x._type == "ItemWeaponModifiersParams" then
            local ws = tbl((tbl(x.weaponModifier) or {}).weaponStats) or {}
            local mul = ws.damageMultiplier
            if type(mul) == "number" and math.abs(mul - 1) > 1e-6 then
              if (x.fireActionIndex or 0) == 0 then m.power = r(mul, 3) else m.extract = r(mul, 3) end
            end
            local lt = tbl(x.modifierLifetime)
            if lt and (lt.lifetime or 0) > 0 then m.duration = r(lt.lifetime, 1) end
          elseif x._type == "ItemMiningModifierParams" then
            mine_mods(x.MiningLaserModifier, m.mods)
          elseif x._type == "MiningFilterItemModifierParams" then
            m.inert = filter_of(x.filterParams)
          end
        end
      end
      m.active = m.duration ~= nil or nil
      if m.active and (am.charges or 0) > 0 then m.charges = am.charges end   -- passifs : pas de limite
      s = s or {}
      s.mine = m
    end
    p = C.SCItemMissileParams
    if p then
      local tot, parts = dmg_total((tbl(p.explosionParams) or {}).damage)
      local tp = tbl(p.targetingParams) or {}
      s = { dmg = r(tot, 0), dmgTypes = parts, speed = r((tbl(p.GCSParams) or {}).linearSpeed, 0),
        track = tp.trackingSignalType, lockTime = r(tp.lockTime, 2), lockMin = r(tp.lockRangeMin, 0), lockMax = r(tp.lockRangeMax, 0) }
    end
    p = C.IFCSParams
    if p then
      local av, ab = tbl(p.maxAngularVelocity) or {}, tbl(p.afterburner) or {}
      local bm = tbl(ab.afterburnAngVelocityMultiplier) or {}
      s = { scm = r(p.scmSpeed, 0), boostFwd = r(p.boostSpeedForward, 0), boostBack = r(p.boostSpeedBackward, 0),
        nav = r(p.maxSpeed, 0), pitch = r(av.x, 1), yaw = r(av.z, 1), roll = r(av.y, 1),
        boostPitch = r((av.x or 0) * (bm.x or 1), 1), boostYaw = r((av.z or 0) * (bm.z or 1), 1),
        boostRoll = r((av.y or 0) * (bm.y or 1), 1), boostCap = r(ab.capacitorMax, 1), boostRegen = r(ab.capacitorRegenPerSec, 2),
        boostCurve = curve_points(c, ab.capacitorAssignmentInputOutputRegen),
        boostCurveNav = curve_points(c, ab.capacitorAssignmentInputOutputRegenNavMode) }
    end
    p = C.SCItemThrusterParams
    if p then s = { thrust = r(p.thrustCapacity, 0) } end
    p = C.ResourceContainer
    if p and (t == "FuelTank" or t == "QuantumFuelTank") then
      s = { scu = r((tbl(p.capacity) or {}).standardCargoUnits, 3) }
    end
    -- récupération (salvage) : stockage interne de RMC
    if p and t == "SalvageInternalStorage" then
      s = { salv = { storage = r((tbl(p.capacity) or {}).standardCargoUnits, 1) } }
    end
    -- tête de récupération : portée du rayon et efficacité (les rayons tracteurs n'ont pas de mode « Salvage »)
    if t == "SalvageHead" then
      local wp = C.SCItemWeaponComponentParams or {}
      for _, fa in ipairs(list(wp.fireActions)) do
        if type(fa) == "table" and fa.salvageRepairMode == "Salvage" then
          local rp = tbl(fa.rangeParams) or {}
          s = s or {}
          s.salv = { range = r(rp.maxBeamDistance, 0), eff = r(fa.materialEfficiency, 3) }
        end
      end
    end
    -- module de récupération : grattoir (vitesse, rayon, efficacité, déplacement) ou tracteur
    local smp = C.EntityComponentAttachableModifierParams
    if smp and t == "SalvageModifier" then
      local m = { kind = (att.SubType == "SalvageModifier_TractorBeam") and "tractor" or "scraper" }
      for _, x in ipairs(list(smp.modifiers)) do
        if type(x) == "table" then
          local sm = tbl((tbl((tbl(x.weaponModifier) or {}).weaponStats) or {}).salvageModifier)
          if sm then
            m.speed = r(sm.salvageSpeedMultiplier, 3)
            m.radius = r(sm.radiusMultiplier, 3)
            m.eff = r(sm.extractionEfficiency, 3)
          end
          if type(x.movmementSpeedMultiplier) == "number" then m.move = r(x.movmementSpeedMultiplier, 3) end
          if type(x.range) == "number" then m.range = r(x.range, 0) end
        end
      end
      s = s or {}
      s.salv = m
    end
    p = C.SCItemVehicleArmorParams
    if p then
      local dm = tbl(p.damageMultiplier) or {}
      local dv = tbl((tbl(p.armorDeflection) or {}).deflectionValue) or {}
      s = { dmgMul = { r(dm.DamagePhysical, 3), r(dm.DamageEnergy, 3), r(dm.DamageDistortion, 3) },
        sigMul = { r(p.signalInfrared, 3), r(p.signalElectromagnetic, 3), r(p.signalCrossSection, 3) },
        deflect = { r(dv.DamagePhysical, 1), r(dv.DamageEnergy, 1) } }
    end
    if s and next(s) then it.stats = s end
    -- sous-emplacements définis dans la base (supports d'arme, lance-missiles, tourelles…)
    local ports = {}
    for _, pd in ipairs(list((C.SItemPortContainerComponentParams or {}).Ports)) do
      if type(pd) == "table" then
        local types, useful = {}, false
        for _, x in ipairs(list(pd.Types)) do
          if type(x) == "table" and x.Type then types[#types + 1] = x.Type; useful = useful or KEEP[x.Type] end
        end
        if useful then
          ports[#ports + 1] = { name = pd.Name, min = pd.MinSize, max = pd.MaxSize, types = types,
            fixed = (pd.Flags or ""):find("uneditable") and true or nil }
        end
      end
    end
    if #ports > 0 then it.ports = ports end
    items[cls] = it
    -- équipement par défaut des supports et lance-missiles (arme / missiles montés d'origine)
    if #ports > 0 and (t == "Turret" or t == "MissileLauncher" or t == "UtilityTurret") then
      local dl = C.SEntityComponentDefaultLoadoutParams
      local defs
      for _, en in ipairs(list(dl and tbl(dl.loadout) and dl.loadout.entries)) do
        if type(en) == "table" and en.itemPortName then
          local k = isref(en.entityClassReference) and suffix(en.entityClassReference._record)
            or ((en.entityClassName ~= "") and en.entityClassName or nil)
          if k and item(k) then defs = defs or {}; defs[en.itemPortName] = k end
        end
      end
      it.defaults = defs
    end
    return it
  end

  local function entry_class(en)
    if isref(en.entityClassReference) then return suffix(en.entityClassReference._record) end
    return (en.entityClassName and en.entityClassName ~= "") and en.entityClassName or nil
  end

  local function tree(lo)
    local out = {}
    for _, en in ipairs(list(lo and lo.entries)) do
      if type(en) == "table" then
        local cls = entry_class(en)
        local it = cls and item(cls)
        local kids = tree(tbl(en.loadout))
        if it or #kids > 0 then
          out[#out + 1] = { port = en.itemPortName, item = it and cls or nil, kids = #kids > 0 and kids or nil }
        end
      end
    end
    return out
  end

  -- vaisseaux et véhicules
  local ships, seen = {}, {}
  local classes = {}
  for cls in pairs(ents) do classes[#classes + 1] = cls end
  table.sort(classes)
  for _, cls in ipairs(classes) do
    local rec = ents[cls]
    local f = d:text(rec.file)
    local ground = f:find("/groundvehicles/", 1, true) ~= nil
    if (ground or f:find("/spaceships/", 1, true)) and not skip_ship(cls) then
      local e = d:record(rec, 1)
      local v = comps(e).VehicleComponentParams
      local nm = v and name_of(v.vehicleName, nil)
      if nm and not seen[nm] and not nm:find("Orbital") and not nm:find("Radar Dish") and not nm:find("PDC Monitor") then
        seen[nm] = true
        local full = d:record(rec, 14)
        local fc = comps(full)
        local dl = fc.SEntityComponentDefaultLoadoutParams
        -- réserves d'énergie du vaisseau : nombre de pastilles d'armes, boucliers actifs au maximum
        local wpool, shMax
        local pp = tbl((fc.SItemPortContainerComponentParams or {}).resourceNetworkPowerPools)
        for _, pl in ipairs(list(pp and pp.itemPools)) do
          if type(pl) == "table" then
            if pl.itemType == "WeaponGun" and pl.poolSize then wpool = pl.poolSize end
            if pl.itemType == "Shield" and pl.maxItemCount and pl.maxItemCount >= 0 then shMax = pl.maxItemCount end
          end
        end
        local mfr
        if isref(v.manufacturer) then
          local m = c:rec(v.manufacturer, 1) or {}
          mfr = c:T(tbl(m.Localization) and m.Localization.Name) or m.Code
        end
        ships[#ships + 1] = { id = cls, name = nm, kind = ground and "ground" or "ship", mfr = mfr,
          role = name_of(v.vehicleRole, nil), career = name_of(v.vehicleCareer, nil), crew = v.crewSize,
          desc = name_of(v.vehicleDescription, nil), loadout = tree(dl and tbl(dl.loadout)), wpool = wpool, shMax = shMax }
      end
    end
  end
  if log then log(("Vaisseaux : %d trouvés, lecture du catalogue des composants…"):format(#ships)) end

  -- composants de l'équipement d'origine + toutes les variantes remplaçables
  local used = {}
  local function mark(nodes)
    for _, n in ipairs(nodes or {}) do
      if n.item then used[n.item] = true end
      mark(n.kids)
    end
  end
  for _, sh in ipairs(ships) do mark(sh.loadout) end
  for _, cls in ipairs(classes) do
    local f = d:text(ents[cls].file)
    if f:find("/scitem/ships/", 1, true) or f:find("/scitem/vehicles/", 1, true) then
      local l, bad = cls:lower(), false
      for _, w in ipairs(SKIP_ITEM) do if l:find(w, 1, true) then bad = true; break end end
      if not bad then
        local it = item(cls)
        if it and SWAP[it.type] and it.name ~= cls then used[cls] = true end
      end
    end
  end
  local cat, n = {}, 0
  for cls in pairs(used) do
    if items[cls] then cat[cls] = items[cls]; n = n + 1 end
  end
  -- bonus des générateurs par taille (S0…S4) quand il y en a plusieurs (ItemResourceNetworkGlobal.powerParams)
  local powerMods
  for i = 0, d.nRec - 1 do
    local rec = d.recs[i]
    if d.sname[rec.si] == "ItemResourceNetworkGlobal" then
      local g = d:record(rec, 4)
      local pp = tbl(g and g.powerParams)
      for k, m in ipairs(list(pp and pp.modifiers)) do
        if type(m) == "table" then powerMods = powerMods or {}; powerMods[k] = m.additiveModifier or 0 end
      end
      break
    end
  end
  -- minage : gadgets (posés sur la roche) et paramètres globaux du jeu (vaisseau, véhicule au sol, à pied)
  local mining = { gadgets = {}, params = {} }
  for cls, rec in pairs(ents) do
    if cls:find("^Mining_Gadget_") and not cls:lower():find("test") then
      local e = d:record(rec, 8)
      local C = comps(e)
      local att = C.SAttachableComponentParams and tbl(C.SAttachableComponentParams.AttachDef)
      local am = C.EntityComponentAttachableModifierParams
      if att and am then
        local loc = tbl(att.Localization) or {}
        local mods = mine_mods(am)
        if next(mods) then
          mining.gadgets[cls] = { name = name_of(loc.Name, cls), size = att.Size, guid = rec.guid, mods = mods }
        end
      end
    end
  end
  for i = 0, d.nRec - 1 do
    local rec = d.recs[i]
    if d.sname[rec.si] == "MiningGlobalParams" then
      local g = d:record(rec, 3) or {}
      local key = suffix(rec.rname)
      if not key:lower():find("test") then
        local ip = tbl(g.mineableInstabilityParams) or {}
        mining.params[key] = {
          powerPerMass = r(g.powerCapacityPerMass, 4), decayPerMass = r(g.decayPerMass, 4),
          windowSize = r(g.optimalWindowSize, 4), windowFactor = r(g.optimalWindowFactor, 4), windowMax = r(g.optimalWindowMaxSize, 4),
          resistanceCurve = r(g.resistanceCurveFactor, 4), thinnessCurve = r(g.optimalWindowThinnessCurveFactor, 4),
          instabilityCurve = r(ip.instabilityCurveFactor, 4), cscuPerVolume = r(g.cSCUPerVolume, 4), defaultMass = r(g.defaultMass, 4),
        }
      end
    end
  end
  return { ships = ships, items = cat, powerMods = powerMods, mining = mining }, n
end

return S
