-- Conversion des fichiers JSON de SCMDB vers les tables Lua de l'app
local C = {}

local ALIAS = { Aluminium = "Aluminum", Ice = "Pressurized Ice" }

-- "Aluminum (Ore)" -> "Aluminium" ; "Quantainium (Raw)" -> "Quantainium"
function C.base(name)
  if type(name) ~= "string" then return "?" end
  local b = name:gsub("%s*%b()%s*$", ""):gsub("^%s+", ""):gsub("%s+$", ""):gsub("^Raw%s+", "")
  return ALIAS[b] or b
end

local function round(x, d)
  local m = 10 ^ (d or 4)
  return math.floor(x * m + 0.5) / m
end

-- Méthode de minage d'un groupe de gisements : "ship", "roc", "fps" (nil = ignoré : récupération, récolte)
function C.method(groupName)
  local g = tostring(groupName or "")
  if g:find("^SpaceShip") then return "ship" end
  if g:find("^GroundVehicle") then return "roc" end
  if g:find("^FPS") then return "fps" end
  return nil
end

function C.mining(md)
  local out = { version = md.version, ores = {}, locations = {}, refineries = {}, qualityBands = md.qualityBandBoundaries }
  local byGuid, byName = {}, {}

  for guid, e in pairs(md.mineableElements or {}) do
    local name = e.materialName and (ALIAS[e.materialName] or e.materialName) or C.base(e.name)
    local o = {
      name = name, raw = e.name, rarity = e.rarity or "?",
      density = e.density, instability = e.instability, resistance = e.resistance,
      windowMid = e.optimalWindowMidpoint, windowRand = e.optimalWindowRandomness,
      windowThin = e.optimalWindowThinness, explosion = e.explosionMultiplier,
      cluster = e.clusterFactor, scan = e.scanSignature, groundScan = e.groundScanSignature,
      locations = {}, refineries = {},
    }
    byGuid[guid] = o
    if not byName[name] then byName[name] = o; out.ores[#out.ores + 1] = o end
  end
  table.sort(out.ores, function(a, b) return a.name < b.name end)

  local comps = md.compositions or {}
  for _, loc in ipairs(md.locations or {}) do
    local acc, order = {}, {}
    local deposits = {}
    -- part de chaque méthode parmi tous les gisements du lieu (vaisseau / ROC / à pied, mais aussi
    -- plantes et épaves) : groupProbability ÷ somme du lieu. Ex. Wala : vaisseau 13,8 %, ROC 28,7 %, à pied 57,5 %
    local gtot, gshare = 0, {}
    for _, g in ipairs(loc.groups or {}) do gtot = gtot + (g.groupProbability or 0) end
    for _, g in ipairs(loc.groups or {}) do
      local m = C.method(g.groupName)
      if m and gtot > 0 then gshare[m] = (gshare[m] or 0) + (g.groupProbability or 0) / gtot end
    end
    for m, v in pairs(gshare) do gshare[m] = round(v, 4) end
    for _, g in ipairs(loc.groups or {}) do
      local method = C.method(g.groupName)
      local total = 0
      for _, d in ipairs(g.deposits or {}) do total = total + (d.relativeProbability or 0) end
      if method and total > 0 then
        local list = deposits[method] or {}
        deposits[method] = list
        for _, d in ipairs(g.deposits or {}) do
          local comp = comps[d.compositionGuid]
          if comp then
            local first = (comp.parts or {})[1]
            local mainEl = first and byGuid[first.elementGuid]
            local cp = md.clusteringPresets and md.clusteringPresets[d.clusteringPresetGuid or ""]
            local smin, smax
            for _, pr in ipairs(cp and cp.params or {}) do
              smin = math.min(smin or 99, pr.minSize or 1)
              smax = math.max(smax or 0, pr.maxSize or 1)
            end
            local parts, seenP = {}, {}
            for _, p in ipairs(comp.parts or {}) do
              local o = byGuid[p.elementGuid]
              local nm = o and o.name or C.base(p.elementName)
              local e = seenP[nm]
              if not e then e = { ore = nm, minPct = p.minPercent or 0, maxPct = p.maxPercent or 0, prob = p.probability or 1 }
                seenP[nm] = e; parts[#parts + 1] = e
              else
                e.minPct = math.min(e.minPct, p.minPercent or 0); e.maxPct = math.max(e.maxPct, p.maxPercent or 0)
              end
            end
            list[#list + 1] = {
              name = C.base(comp.name), main = mainEl and mainEl.name or C.base(comp.name),
              share = round((d.relativeProbability or 0) / total, 4),
              sig = mainEl and ((method == "ship") and mainEl.scan or mainEl.groundScan) or nil,
              clusterProb = cp and cp.probabilityOfClustering and cp.probabilityOfClustering / 100 or nil,
              sizeMin = smin, sizeMax = smax, minDistinct = comp.minimumDistinctElements, parts = parts,
            }
          end
        end
        table.sort(list, function(a, b) return a.share > b.share end)
      end
      for _, d in ipairs(g.deposits or {}) do
        local comp = comps[d.compositionGuid]
        if comp and total > 0 and method then
          local w = (d.relativeProbability or 0) / total
          -- un même élément peut figurer plusieurs fois dans une composition
          local per, porder = {}, {}
          for _, p in ipairs(comp.parts or {}) do
            local o = byGuid[p.elementGuid]
            local name = o and o.name or C.base(p.elementName)
            local e = per[name]
            if not e then e = { miss = 1, minPct = 100, maxPct = 0 }; per[name] = e; porder[#porder + 1] = name end
            e.miss = e.miss * (1 - math.min(1, p.probability or 1))
            e.minPct = math.min(e.minPct, p.minPercent or 0)
            e.maxPct = math.max(e.maxPct, p.maxPercent or 0)
          end
          for _, name in ipairs(porder) do
            local e = per[name]
            local a = acc[name .. "|" .. method]
            if not a then
              a = { ore = name, method = method, chance = 0, minPct = 100, maxPct = 0 }
              acc[name .. "|" .. method] = a; order[#order + 1] = a
            end
            a.chance = a.chance + w * (1 - e.miss)
            a.minPct = math.min(a.minPct, e.minPct)
            a.maxPct = math.max(a.maxPct, e.maxPct)
          end
        end
      end
    end
    for _, a in ipairs(order) do a.chance = round(math.min(a.chance, 1), 4) end
    table.sort(order, function(a, b) return a.chance > b.chance end)
    local L = { name = loc.locationName or loc.presetFile or "?", system = loc.system or "?",
      type = loc.locationType or "?", ores = order, deposits = deposits, groupShare = gshare }
    out.locations[#out.locations + 1] = L
    for _, a in ipairs(order) do
      local o = byName[a.ore]
      if o then
        o.locations[#o.locations + 1] = { name = L.name, system = L.system, type = L.type, method = a.method,
          chance = a.chance, minPct = a.minPct, maxPct = a.maxPct, groupShare = gshare[a.method] }
      end
    end
  end
  table.sort(out.locations, function(a, b)
    if a.system ~= b.system then return a.system < b.system end
    return a.name < b.name
  end)
  for _, o in ipairs(out.ores) do
    table.sort(o.locations, function(a, b) return a.chance > b.chance end)
  end

  local profiles = md.refineryProfiles or {}
  for _, r in ipairs(md.refineries or {}) do
    local bonus = {}
    for k, v in pairs(profiles[r.profileId] or {}) do bonus[C.base(k)] = v end
    out.refineries[#out.refineries + 1] = { name = r.name, system = r.system or "?", bonus = bonus }
    for mat, v in pairs(bonus) do
      local o = byName[mat]
      if o then o.refineries[#o.refineries + 1] = { name = r.name, system = r.system or "?", bonus = v } end
    end
  end
  table.sort(out.refineries, function(a, b) return a.name < b.name end)
  for _, o in ipairs(out.ores) do
    table.sort(o.refineries, function(a, b) return a.bonus > b.bonus end)
  end
  return out
end

function C.crafting(cb, ci)
  local items = {}
  for _, it in ipairs((ci or {}).items or {}) do if it.entityClass then items[it.entityClass] = it end end
  local out = { version = cb.version, resources = cb.resources or {}, items = cb.items or {},
    properties = {}, blueprints = {}, dismantle = {} }
  local props = cb.properties or {}
  for k, p in pairs(props) do out.properties[k] = { name = p.name, unit = p.unit, category = p.category } end

  if cb.dismantle then
    local bl = {}
    for _, r in ipairs(cb.dismantle.blacklistedResources or {}) do bl[#bl + 1] = r.name end
    out.dismantle = { efficiency = cb.dismantle.efficiency, time = cb.dismantle.dismantleTimeSeconds, blacklist = bl }
  end

  for _, b in ipairs(cb.blueprints or {}) do
    local tier = (b.tiers or {})[1] or {}
    local slots = {}
    for _, s in ipairs(tier.slots or {}) do
      local opts = {}
      for _, o in ipairs(s.options or {}) do
        opts[#opts + 1] = { kind = o.type or "resource", mat = o.resourceName or o.itemName or "?",
          qty = o.quantity or 0, minQ = o.minQuality or 0 }
      end
      local mods = {}
      for _, m in ipairs(s.modifiers or {}) do
        mods[#mods + 1] = { key = m.propertyKey, label = m.propertyName or m.propertyKey,
          q0 = m.startQuality or 0, q1 = m.endQuality or 1000,
          m0 = m.modifierAtStart or 1, m1 = m.modifierAtEnd or 1 }
      end
      slots[#slots + 1] = { name = s.name or "?", opts = opts, mods = mods }
    end
    local it = items[b.productEntityClass] or {}
    local function clean(v) if v == nil or v == "" or v == "UNDEFINED" then return nil end return v end
    out.blueprints[#out.blueprints + 1] = {
      size = it.size, grade = it.grade, class = clean(it.componentClass),
      attach = clean(it.attachType), sub = clean(it.attachSubType), itemName = it.name,
      mass = it.mass,
      name = b.productName or b.tag or "?", tag = b.tag, gear = b.gear or "autre",
      guid = b.guid, entity = b.productEntityClass,
      type = b.type or "autre",
      manufacturer = it.manufacturer or type(b.manufacturer) == "table" and (b.manufacturer.name or b.manufacturer.code) or b.manufacturer,
      time = tier.craftTimeSeconds or 0, slots = slots,
    }
  end
  table.sort(out.blueprints, function(a, b) return a.name < b.name end)
  return out
end

-- Missions qui donnent des plans (fichier merged-*.json de SCMDB)
-- Sortie : { missions = {...}, sources = { [guid du plan] = { {m=index, chance=, trigger=, pool=n}, ... } } }
function C.missions(mg)
  local out = { version = mg.version, missions = {}, sources = {}, pools = {}, scopes = mg.scopes, tags = mg.tags }
  local locs = mg.locationPools or {}
  local byKey = {}
  local facName = function(g) return g and mg.factions and mg.factions[g] and mg.factions[g].name or nil end
  for _, c in ipairs(mg.contracts or {}) do
    local rewards = type(c.blueprintRewards) == "table" and c.blueprintRewards or {}
    do
      local minSt = type(c.minStanding) == "table" and c.minStanding.name or nil
      local maxSt = type(c.maxStanding) == "table" and c.maxStanding.name or nil
      local needSig = c.needs and (table.concat(c.needs.tags, ",") .. "x" .. (c.needs.count or 1)) or ""
      local key = table.concat({ c.title or "?", c.contractorName or "", c.missionType or "", minSt or "", maxSt or "", needSig }, "|")
      local mi = byKey[key]
      local M
      if not mi then
        M = {
          title = c.title or c.debugName or "?", contractor = c.contractorName,
          faction = c.factionGuid and mg.factions and mg.factions[c.factionGuid] and mg.factions[c.factionGuid].name or nil,
          type = c.missionType ~= "" and c.missionType or nil, category = c.category,
          minRank = minSt, minRep = type(c.minStanding) == "table" and c.minStanding.minReputation or nil,
          reward = c.rewardUEC, buyIn = c.buyIn, once = c.onceOnly or nil, shared = c.canBeShared or nil,
          illegal = c.illegal or nil, systems = {}, places = {},
          guild = c.guild, event = c.event, scope = c.scope, maxPlayers = c.maxPlayers,
          maxRank = maxSt, maxRep = type(c.maxStanding) == "table" and c.maxStanding.minReputation or nil,
        }
        -- réputation gagnée (par faction) et objets donnés en récompense
        if c.reps then
          M.reps = {}
          for _, r in ipairs(c.reps) do M.reps[#M.reps + 1] = { amount = r.amount, faction = facName(r.faction), scope = r.scope } end
        end
        if c.items then M.items = c.items end
        -- séries : étiquettes données à la fin, exigées ou excluantes
        M.needs, M.excludes, M.gives = c.needs, c.excludes, c.gives
        out.missions[#out.missions + 1] = M
        mi = #out.missions
        byKey[key] = mi
      else
        M = out.missions[mi]
      end
      local seen = {}
      for _, s in ipairs(M.systems) do seen[s] = true end
      for _, s in ipairs(c.systems or c.availableSystems or {}) do
        if not seen[s] then seen[s] = true; M.systems[#M.systems + 1] = s end
      end
      local pseen = {}
      for _, p in ipairs(M.places) do pseen[p] = true end
      for _, lid in ipairs(c.locations or {}) do
        local L = locs[lid]
        local nm = L and L.name
        if nm and not pseen[nm] and #M.places < 6 then pseen[nm] = true; M.places[#M.places + 1] = nm end
      end
      for _, r in ipairs(rewards) do
        local pool = mg.blueprintPools and mg.blueprintPools[r.blueprintPool]
        if pool then
          local total = 0
          for _, b in ipairs(pool.blueprints or {}) do total = total + (b.weight or 1) end
          out.pools[r.blueprintPool] = out.pools[r.blueprintPool] or { name = pool.name, size = #(pool.blueprints or {}) }
          for _, b in ipairs(pool.blueprints or {}) do
            local g = b.blueprintRecord
            if g then
              local list = out.sources[g]
              if not list then list = {}; out.sources[g] = list end
              local dup = false
              for _, e in ipairs(list) do if e.m == mi and e.trigger == r.trigger then dup = true end end
              if not dup then
                list[#list + 1] = { m = mi, chance = r.chance or 1, trigger = r.trigger,
                  pick = total > 0 and (b.weight or 1) / total or 1, pool = #(pool.blueprints or {}),
                  pn = r.blueprintPool }   -- tirage (pool) : les plans d'un même tirage se départagent la chance
              end
            end
          end
        end
      end
    end
  end
  return out
end

return C
