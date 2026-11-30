-- Extraction des données de l'app depuis la base du jeu (DataCore) + les textes (global.ini).
-- Produit des tables au même format que les fichiers JSON de SCMDB, pour réutiliser convert.lua.
local X = {}

-- global.ini -> { [clé minuscule] = texte } (« clé,P=valeur » = variante de plateforme)
function X.load_loc(text)
  local L = {}
  for line in text:gmatch("[^\r\n]+") do
    local k, v = line:match("^([^=]+)=(.*)$")
    if k then
      k = k:gsub("^\239\187\191", ""):match("^([^,]*)"):lower()
      if not L[k] or L[k] == "" then L[k] = v end
    end
  end
  return L
end

local function round(x, d)
  if type(x) ~= "number" then return x end
  local m = 10 ^ (d or 4)
  return math.floor(x * m + 0.5) / m
end

local function isref(v) return type(v) == "table" and v._record ~= nil end
local function suffix(rec) return (rec:match("^[^%.]+%.(.*)$")) or rec end

local Ctx = {}
Ctx.__index = Ctx

-- Retire le balisage des textes du jeu (« <EM4>[BP]</EM4> » -> « [BP] ») et les espaces insécables
local function untag(s)
  if type(s) ~= "string" then return s end
  s = s:gsub("<[^>]*>", ""):gsub("\194\160", " "):gsub("^%s+", ""):gsub("%s+$", "")
  return s
end
X.untag = untag

-- L : textes anglais du jeu ; opts.mod : textes anglais d'un mod de langue (ex. StarStrings), utilisés
-- pour les missions ; opts.fr : textes français. Chaque texte lu note sa traduction dans self.fr.
local function ctx(d, L, opts)
  opts = opts or {}
  return setmetatable({ d = d, L = L, M = opts.mod, F = opts.fr, fr = {}, cache = {} }, Ctx)
end

local function key_of(key) return (key:gsub("^@", "")):lower() end

function Ctx:pair(en, fr)
  if en and fr and fr ~= "" and fr ~= en then self.fr[en] = fr end
end

-- Texte anglais (et sa traduction française en 2e valeur)
function Ctx:T(key)
  if type(key) ~= "string" then return nil end
  local k = key_of(key)
  local en = untag(self.L[k])
  if en == "" then en = nil end
  local fr = self.F and untag(self.F[k])
  self:pair(en, fr)
  return en, fr
end

-- Texte de mission : celui du mod de langue s'il existe (titres enrichis, ex. « [BP] »)
function Ctx:TM(key)
  if type(key) ~= "string" then return nil end
  local k = key_of(key)
  local en = (self.M and self.M[k] and self.M[k] ~= "") and self.M[k] or self.L[k]
  return en, self.F and self.F[k]
end

function Ctx:rec(ref, depth)
  if not isref(ref) then return nil end
  local k = ref._record .. "#" .. depth
  local v = self.cache[k]
  if v == nil then
    local r = self.d.recByName[ref._record]
    v = r and self.d:record(r, depth) or false
    self.cache[k] = v
  end
  return v or nil
end

function Ctx:guid(ref)
  if not isref(ref) then return nil end
  local r = self.d.recByName[ref._record]
  return r and r.guid
end

local function list(t) return type(t) == "table" and t or {} end
local function tbl(t) return type(t) == "table" and t or nil end

------------------------------------------------------------------------ minage
local ROMAN = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X" }

local SPECIAL = {
  aaronhalo = { "Aaron Halo", "Stanton", "belt" }, stanton2c_belt = { "Yela Asteroid Belt", "Stanton", "belt" },
  nyx_glaciemring = { "Glaciem Ring", "Nyx", "belt" }, nyx_keegerbelt = { "Keeger Belt", "Nyx", "belt" },
  pyro_akirocluster = { "Akiro Cluster", "Pyro", "belt" },
  pyro_cool01 = { "Pyro Belt (Cool 1)", "Pyro", "belt" }, pyro_cool02 = { "Pyro Belt (Cool 2)", "Pyro", "belt" },
  pyro_warm01 = { "Pyro Belt (Warm 1)", "Pyro", "belt" }, pyro_warm02 = { "Pyro Belt (Warm 2)", "Pyro", "belt" },
  pyro_deepspaceasteroids = { "Pyro Deep Space Asteroids", "Pyro", "belt" },
  lagrange_occupied = { "Lagrange (Occupied)", "Stanton", "lagrange" },
  shipgraveyard_001 = { "Ship Graveyard", "Stanton", "special" },
  spacederelict_general = { "Space Derelict", "Stanton", "special" },
}

-- Lieux qui ne sont pas des fournisseurs de gisements (contenu de mission, grottes) : table fixe
local SPECIAL_LOCS = {
  { "_special_breaker_stations_interior", "Breaker Stations Interior", "Nyx", "event", {
    { "FPS_Mineables", { { 3.0, "FPS_Composition_AphoriteDeposit" }, { 1.0, "FPS_Composition_SadaryxDeposit" } } } } },
  { "_special_breaker_stations_large_geode", "Breaker Stations Large Geode", "Nyx", "event", {
    { "SpaceShip_Mineables", { { 3.0, "LegendaryShipMineablesAsteroid_Savrilium_RCD" } } } } },
  { "_special_hathor_caves", "Hathor Caves", "Stanton", "cave", {
    { "FPS_Mineables", { { 57.3, "FPS_Composition_AphoriteDeposit" }, { 34.7, "FPS_Composition_DolivineDeposit" },
      { 6.0, "FPS_Composition_HadaniteDeposit" }, { 2.0, "FPS_Composition_JanaliteDeposit" },
      { 37.0, "FPS_Composition_JacliumDeposit" }, { 30.0, "FPS_Composition_SaldyniumDeposit" },
      { 22.0, "FPS_Composition_CariniteDeposit" }, { 1.0, "FPS_Composition_CarinitePureDeposit" } } },
    { "GroundVehicle_Mineables", { { 10.0, "GroundVehicle_Composition_Carinite" } } } } },
}

local function pretty_element(rec)
  local k = suffix(rec):gsub("MinableElement_FPS_", ""):gsub("MinableElement_", "")
  local a, b = k:match("^(.-)_(Ore)$")
  if not a then a, b = k:match("^(.-)_(Raw)$") end
  if a then return a .. " (" .. b .. ")" end
  return (k:gsub("_", " "))
end

local function loc_info(c, recname)
  local key = suffix(recname)
  local low = key:lower():gsub("^hpp_", "")
  if SPECIAL[low] then return SPECIAL[low][1], SPECIAL[low][2], SPECIAL[low][3] end
  local lg = low:match("^lagrange_(%a)$")
  if lg then return "Lagrange " .. lg:upper(), "Stanton", "lagrange" end
  local y = low:match("^asteroidcluster_(%a+)_yield")
  if y then return ("Asteroid Cluster (%s Yield)"):format(y:sub(1, 1):upper() .. y:sub(2)), "Stanton", "cluster" end
  local base = key:gsub("^[Hh][Pp][Pp]_", "")
  local r = c.d.recByName["StarMapObject." .. base]
  if r then
    local smo = c.d:record(r, 0)
    local name = (c:T(smo.name) or base):gsub("\194\160", " "):gsub("^%s+", ""):gsub("%s+$", "")
    local sys = base:match("^(%a+)") or "?"
    sys = sys:sub(1, 1):upper() .. sys:sub(2):lower()
    local typ = low:match("%d%a$") and "moon" or "planet"
    local n, l = low:match("^pyro(%d+)(%a?)$")
    if n and not name:lower():find("^pyro") then
      name = ("Pyro %s%s (%s)"):format(ROMAN[tonumber(n)] or n, l ~= "" and ("-" .. l) or "", name)
    end
    return name, sys, typ
  end
  return key, "?", "?"
end

function X.mining(c)
  local d = c.d
  local out = { mineableElements = {}, compositions = {}, clusteringPresets = {}, locations = {} }
  for _, r in ipairs(d:of_type("MineableElement")) do
    local e = d:record(r, 2)
    local rt = c:rec(e.resourceType, 4) or {}
    local rarity, bands
    for _, p in ipairs(list(rt.properties)) do
      if type(p) == "table" then
        local qd = tbl(p.qualityDistribution) and p.qualityDistribution.qualityDistributionRecord
        if isref(qd) then
          for _, w in ipairs({ "Uncommon", "Common", "Rare", "Epic", "Legendary" }) do
            if qd._record:find("%." .. w) then rarity = w:lower(); break end
          end
        end
        local qq = tbl(p.qualityQuantization) and p.qualityQuantization.qualityQuantizationRecord
        if isref(qq) then
          local qr = c:rec(qq, 4)
          local bl = list(tbl(qr and qr.qualityQuantization) and qr.qualityQuantization.bands)
          bands = {}
          for _, b in ipairs(bl) do if type(b) == "table" then bands[#bands + 1] = b.mappedValue end end
          if not out.qualityBandBoundaries then
            out.qualityBandBoundaries = {}
            for _, b in ipairs(bl) do if type(b) == "table" then out.qualityBandBoundaries[#out.qualityBandBoundaries + 1] = b.start end end
          end
        end
      end
    end
    local du = tbl(rt.densityType) and tbl(rt.densityType.densityUnit)
    out.mineableElements[r.guid] = {
      name = c:T(rt.displayName) or pretty_element(r.rname), record = r.rname, resourceType = c:guid(e.resourceType),
      density = du and round(du.gramsPerCubicCentimeter, 3),
      instability = e.elementInstability, resistance = round(e.elementResistance),
      optimalWindowMidpoint = round(e.elementOptimalWindowMidpoint),
      optimalWindowRandomness = round(e.elementOptimalWindowMidpointRandomness),
      optimalWindowThinness = round(e.elementOptimalWindowThinness),
      explosionMultiplier = round(e.elementExplosionMultiplier), clusterFactor = round(e.elementClusterFactor),
      rarity = rarity, qualityBands = bands,
    }
  end

  local function comp_out(ref)
    local g = c:guid(ref)
    if not g then return nil end
    if not out.compositions[g] then
      local co = c:rec(ref, 2) or {}
      local parts = {}
      for _, p in ipairs(list(co.compositionArray)) do
        if type(p) == "table" then
          local eg = c:guid(p.mineableElement)
          local el = out.mineableElements[eg] or {}
          parts[#parts + 1] = { elementGuid = eg, elementName = el.name, probability = round(p.probability),
            minPercent = round(p.minPercentage, 3), maxPercent = round(p.maxPercentage, 3),
            curveExponent = p.curveExponent, qualityScale = p.qualityScale }
        end
      end
      out.compositions[g] = { name = c:T(co.depositName) or ref._record, record = ref._record,
        minimumDistinctElements = co.minimumDistinctElements, parts = parts }
    end
    return g
  end

  local function cluster_out(ref)
    local g = c:guid(ref)
    if not g then return nil end
    if not out.clusteringPresets[g] then
      local cp = c:rec(ref, 2) or {}
      local params = {}
      for _, p in ipairs(list(cp.clusterParamsArray)) do
        if type(p) == "table" then
          params[#params + 1] = { relativeProbability = round(p.relativeProbability), minSize = p.minSize, maxSize = p.maxSize }
        end
      end
      out.clusteringPresets[g] = { name = suffix(ref._record), probabilityOfClustering = round(cp.probabilityOfClustering), params = params }
    end
    return g
  end

  local sigs = {}
  for _, r in ipairs(d:of_type("HarvestableProviderPreset")) do
    local hp = d:record(r, 3)
    local name, system, typ = loc_info(c, r.rname)
    local loc = { presetFile = suffix(r.rname):lower(), presetGuid = r.guid, locationName = name, system = system,
      locationType = typ, groups = {} }
    for _, gr in ipairs(list(hp.harvestableGroups)) do
      if type(gr) == "table" then
        local G = { groupName = gr.groupName, groupProbability = round(gr.groupProbability, 6), deposits = {} }
        for _, h in ipairs(list(gr.harvestables)) do
          if type(h) == "table" then
            local dep = { relativeProbability = round(h.relativeProbability) }
            dep.clusteringPresetGuid = cluster_out(h.clustering)
            if isref(h.harvestable) then
              local pr = c:rec(h.harvestable, 2) or {}
              local ent = isref(pr.entityClass) and c:rec(pr.entityClass, 3)
              local comp, sig
              for _, cp in ipairs(list(ent and ent.Components)) do
                if type(cp) == "table" then
                  if cp._type == "MineableParams" then comp = cp.composition end
                  if cp._type == "SSCSignatureSystemParams" then
                    local rp = tbl(cp.radarProperties)
                    local s = rp and tbl(rp.baseSignatureParams) and rp.baseSignatureParams.signatures
                    for _, v in ipairs(list(s)) do if type(v) == "number" and v > (sig or 0) then sig = v end end
                  end
                end
              end
              if isref(comp) then
                local cg = comp_out(comp)
                dep.compositionGuid = cg
                local parts = out.compositions[cg].parts
                if sig and parts[1] then
                  local key = parts[1].elementGuid .. "|" .. (gr.groupName:match("^([^_]+)") or "")
                  sigs[key] = sigs[key] or sig
                end
              else
                dep.presetName = suffix(h.harvestable._record)
              end
            elseif isref(h.harvestableEntityClass) then
              dep.presetName = suffix(h.harvestableEntityClass._record)
            end
            G.deposits[#G.deposits + 1] = dep
          end
        end
        loc.groups[#loc.groups + 1] = G
      end
    end
    out.locations[#out.locations + 1] = loc
  end

  for _, s in ipairs(SPECIAL_LOCS) do
    local loc = { presetFile = s[1], locationName = s[2], system = s[3], locationType = s[4], groups = {} }
    for _, g in ipairs(s[5]) do
      local G = { groupName = g[1], groupProbability = 1.0, deposits = {} }
      for _, dp in ipairs(g[2]) do
        local ref = { _record = "MineableComposition." .. dp[2] }
        if d.recByName[ref._record] then
          G.deposits[#G.deposits + 1] = { relativeProbability = dp[1], compositionGuid = comp_out(ref) }
        end
      end
      loc.groups[#loc.groups + 1] = G
    end
    out.locations[#out.locations + 1] = loc
  end

  -- rareté : nom de la composition (« RareShipMineables_Bexalite »)
  for _, co in pairs(out.compositions) do
    for _, w in ipairs({ "Uncommon", "Common", "Rare", "Epic", "Legendary" }) do
      if co.record:find("%." .. w .. "ShipMineables") and co.parts[1] then
        local el = out.mineableElements[co.parts[1].elementGuid]
        if el then el.rarity = w:lower() end
        break
      end
    end
  end
  -- seulement les éléments réellement présents dans une composition
  local used = {}
  for _, co in pairs(out.compositions) do for _, p in ipairs(co.parts) do used[p.elementGuid or ""] = true end end
  for g in pairs(out.mineableElements) do if not used[g] then out.mineableElements[g] = nil end end
  for key, s in pairs(sigs) do
    local eg, grp = key:match("^(.-)|(.*)$")
    local el = out.mineableElements[eg]
    if el then
      if grp == "SpaceShip" then el.scanSignature = s elseif grp == "GroundVehicle" then el.groundScanSignature = s end
    end
  end
  table.sort(out.locations, function(a, b)
    if a.system ~= b.system then return a.system < b.system end
    return a.locationName < b.locationName
  end)
  return out
end

------------------------------------------------------------------------ crafting
local function secs(t)
  if type(t) ~= "table" then return 0 end
  return math.floor((t.days or 0) * 86400 + (t.hours or 0) * 3600 + (t.minutes or 0) * 60 + (t.seconds or 0) + 0.5)
end

function X.crafting(c)
  local d = c.d
  local props, items, resources, itemMats = {}, {}, {}, {}
  local entCache = {}

  local function entity(ref)
    local n = ref._record
    if not entCache[n] then
      local e = c:rec(ref, 3) or {}
      local info = { entityClass = c:guid(ref) }
      for _, cp in ipairs(list(e.Components)) do
        if type(cp) == "table" and cp._type == "SAttachableComponentParams" then
          local a = tbl(cp.AttachDef) or {}
          local loc = tbl(a.Localization) or {}
          local nm = (c:T(loc.Name) or ""):gsub("\\n", " "):gsub("^%s+", ""):gsub("%s+$", "")
          info.name = (nm ~= "" and not nm:find("PLACEHOLDER")) and nm or nil
          info.size, info.grade, info.attachType, info.attachSubType = a.Size, a.Grade, a.Type, a.SubType
          if isref(a.Manufacturer) then
            local m = c:rec(a.Manufacturer, 1) or {}
            local mn = c:T(tbl(m.Localization) and m.Localization.Name)
            mn = mn and mn:gsub("^%s+", ""):gsub("%s+$", "")
            info.manufacturer = (mn and mn ~= "" and not mn:find("PLACEHOLDER")) and mn
              or ((m.Code and m.Code ~= "") and m.Code) or suffix(a.Manufacturer._record)
          end
          local desc = (c:T(loc.Description) or ""):gsub("\\n", "\n"):gsub("\194\160", " ")
          info.componentClass = desc:match("Class:%s*(%a+)")
        end
      end
      entCache[n] = info
    end
    return entCache[n]
  end

  local function mods_of(context)
    local out = {}
    for _, cx in ipairs(list(context)) do
      if type(cx) == "table" and cx._type == "CraftingCostContext_ResultGameplayPropertyModifiers" then
        local gm = tbl(cx.gameplayPropertyModifiers)
        for _, m in ipairs(list(gm and gm.gameplayPropertyModifiers)) do
          if type(m) == "table" and isref(m.gameplayPropertyRecord) then
            local key = suffix(m.gameplayPropertyRecord._record):gsub("^GPP_", ""):lower()
            if not props[key] then
              local pd = c:rec(m.gameplayPropertyRecord, 2) or {}
              props[key] = { name = c:T(pd.propertyName) or key, unit = c:T(pd.unitFormat),
                category = key:find("_") and key:match("^([^_]+)") or "other" }
            end
            for _, vr in ipairs(list(m.valueRanges)) do
              if type(vr) == "table" then
                local e = { startQuality = vr.startQuality, endQuality = vr.endQuality, propertyName = props[key].name, propertyKey = key }
                if (vr._type or ""):find("IntegerAdditive$") then
                  e.modifierAtStart, e.modifierAtEnd, e.additive = vr.additiveModifierAtStart, vr.additiveModifierAtEnd, true
                else
                  e.modifierAtStart, e.modifierAtEnd = round(vr.modifierAtStart), round(vr.modifierAtEnd)
                end
                out[#out + 1] = e
              end
            end
          end
        end
      end
    end
    return #out > 0 and out or nil
  end

  local function option(o, res)
    local t = o._type
    if t == "CraftingCost_Resource" and isref(o.resource) then
      local rt = c:rec(o.resource, 2) or {}
      local name = c:T(rt.displayName) or suffix(o.resource._record):gsub("_", " ")
      resources[name] = true
      local q = tbl(o.quantity) and o.quantity.standardCargoUnits
      res[#res + 1] = { type = "resource", quantity = round(q), minQuality = o.minQuality, resourceName = name }
    elseif t == "CraftingCost_Item" and isref(o.entityClass) then
      local info = entity(o.entityClass)
      local name = info.name or suffix(o.entityClass._record)
      itemMats[name] = true
      res[#res + 1] = { type = "item", quantity = o.quantity, minQuality = o.minQuality, itemName = name }
    elseif t == "CraftingCost_Select" then
      for _, x in ipairs(list(o.options)) do if type(x) == "table" then option(x, res) end end
    end
    return res
  end

  local bps, dismantle = {}, nil
  for _, r in ipairs(d:of_type("CraftingBlueprintRecord")) do
    local rec = d:record(r, 9)
    local bp = tbl(rec.blueprint) or {}
    local psd = tbl(bp.processSpecificData) or {}
    if psd._type == "GenericCraftingProcess_Dismantle" then
      dismantle = { efficiency = psd.efficiency, dismantleTimeSeconds = secs(psd.dismantleTime) }
    elseif psd._type == "CraftingProcess_Creation" and isref(psd.entityClass) then
      local parts = {}
      local rel = rec._file:match("/blueprints/crafting/(.*)$") or ""
      for seg in rel:gmatch("([^/]+)/") do if not seg:find("^%$") then parts[#parts + 1] = seg end end
      local gear, typ, sub = parts[1], parts[2], parts[3]
      local tiers = {}
      for _, t in ipairs(list(bp.tiers)) do
        local recipe = type(t) == "table" and tbl(t.recipe) or {}
        local costs = tbl(recipe.costs) or {}
        local slots = {}
        local mand = tbl(costs.mandatoryCost) or {}
        for _, s in ipairs(list(mand.options)) do
          if type(s) == "table" then
            if s._type == "CraftingCost_Select" then
              local ni = tbl(s.nameInfo) or {}
              local nm = c:T(ni.displayName) or (ni.debugName or "?")
              local opts = {}
              for _, o in ipairs(list(s.options)) do if type(o) == "table" then option(o, opts) end end
              slots[#slots + 1] = { name = nm, options = opts, modifiers = mods_of(s.context) }
            else
              slots[#slots + 1] = { name = "?", options = option(s, {}) }
            end
          end
        end
        tiers[#tiers + 1] = { craftTimeSeconds = secs(costs.craftTime), slots = slots }
      end
      local info = entity(psd.entityClass)
      items[info.entityClass or ""] = info
      local tag = suffix(r.rname)
      if gear == "vehiclegear" then
        local mm = tag:match("Mining_Modules_(%a+)")
        if mm then typ, sub = "miningmodule", mm:lower()
        elseif tag:find("_Pod_") then typ = "orepod" end
        if typ == "weapons" and tag:find("Tachyon") then sub = "tachyon" end
        if typ == "salvage" and not sub then sub = (tag:match("_([^_]+)$") or ""):lower() end
        if typ ~= "weapons" and typ ~= "salvage" and typ ~= "miningmodule" and typ ~= "orepod" and typ ~= "refuelling" and not sub then
          local s = tag:match("_S0?(%d)_") or tag:match("_S0?(%d)$")
          if s then sub = "size" .. s elseif info.size then sub = "size" .. info.size end
        end
      end
      bps[#bps + 1] = { guid = r.guid, tag = tag, productEntityClass = info.entityClass, gear = gear, type = typ,
        subtype = sub, tiers = tiers, productName = info.name, manufacturer = info.manufacturer }
    end
  end
  local resList, itemList, ci = {}, {}, {}
  for k in pairs(resources) do resList[#resList + 1] = k end
  for k in pairs(itemMats) do itemList[#itemList + 1] = k end
  table.sort(resList); table.sort(itemList)
  for _, i in pairs(items) do ci[#ci + 1] = i end
  return { dismantle = dismantle, properties = props, resources = resList, items = itemList, blueprints = bps },
    { items = ci }
end

------------------------------------------------------------------------ missions
local TRIG = { "success", "fail", "abandon", "withdrawn", "other" }

local function clean_title(t)
  if not t then return nil end
  t = t:gsub("~mission%(([^)|]*)[^)]*%)", function(k) return "[" .. k:upper() .. "]" end)
  return (t:gsub("\\n", " "):gsub("^%s+", ""):gsub("%s+$", ""))
end

function X.missions(c)
  local d = c.d
  local out = { factions = {}, locationPools = {}, blueprintPools = {}, contracts = {}, scopes = {} }
  local sysCache = {}
  local entCache = {}

  -- échelle de rangs d'une carrière (scope de réputation) : noms et réputation minimale
  local function scope_of(ref)
    if not isref(ref) then return nil end
    local key = suffix(ref._record)
    if out.scopes[key] == nil then
      local sc = c:rec(ref, 1) or {}
      local ranks = {}
      local sm = tbl(sc.standingMap) or {}
      for _, st in ipairs(list(sm.standings)) do
        local r = c:rec(st, 1)
        if r then ranks[#ranks + 1] = { name = c:T(r.displayName) or r.name, minRep = r.minReputation or 0, gated = r.gated or nil } end
      end
      out.scopes[key] = { name = c:T(sc.displayName) or sc.scopeName or key, ranks = ranks, ceiling = sm.reputationCeiling }
    end
    return key
  end

  -- nom d'un objet donné en récompense
  local function entity_name(ref)
    local n = ref._record
    if entCache[n] == nil then
      local e = c:rec(ref, 3) or {}
      local nm
      for _, cp in ipairs(list(e.Components)) do
        if type(cp) == "table" and cp._type == "SAttachableComponentParams" then
          local loc = tbl(tbl(cp.AttachDef) and cp.AttachDef.Localization) or {}
          nm = c:T(loc.Name)
        end
      end
      nm = nm and nm:gsub("\\n", " "):gsub("^%s+", ""):gsub("%s+$", "")
      entCache[n] = (nm and nm ~= "" and not nm:find("PLACEHOLDER")) and nm or suffix(n)
    end
    return entCache[n]
  end

  local function systems_of(ref)
    local n = ref._record
    if not sysCache[n] then
      local found = {}
      local lo = c:rec(ref, 1) or {}
      for _, a in ipairs(list(lo.availableLocations)) do
        local w = isref(a) and a._record:match("^StarMapObject%.(%a+)")
        if w then
          w = w:gsub("SolarSystem$", ""):gsub("Star$", "")
          local lw = w:lower()
          if lw == "stanton" or lw == "pyro" or lw == "nyx" or lw == "castra" or lw == "terra" then
            found[lw:sub(1, 1):upper() .. lw:sub(2)] = true
          end
        end
      end
      if not next(found) then
        for _, w in ipairs({ "Stanton", "Pyro", "Nyx" }) do if n:find(w) then found[w] = true end end
      end
      sysCache[n] = found
    end
    return sysCache[n]
  end

  local function pool(ref)
    local name = suffix(ref._record)
    if not out.blueprintPools[name] then
      local p = c:rec(ref, 3) or {}
      local bl = {}
      for _, b in ipairs(list(p.blueprintRewards)) do
        if type(b) == "table" and isref(b.blueprintRecord) then
          bl[#bl + 1] = { blueprintRecord = c:guid(b.blueprintRecord), weight = b.weight or 1 }
        end
      end
      out.blueprintPools[name] = { name = name, blueprints = bl }
    end
    return name
  end

  -- étiquettes de fin de contrat : une mission en donne, une autre les exige (séries de missions)
  out.tags = {}
  local function tag_list(tl)
    local outl = {}
    for _, t in ipairs(list(tbl(tl) and tl.tags)) do
      if isref(t) then
        local id = suffix(t._record)
        if out.tags[id] == nil then
          local tr = c:rec(t, 1) or {}
          out.tags[id] = tr.tagName or id
        end
        outl[#outl + 1] = id
      end
    end
    return outl
  end

  local function sparam(po, key)
    for _, s in ipairs(list(tbl(po) and po.stringParamOverrides)) do
      if type(s) == "table" and s.param == key then return s.value end
    end
  end

  local function prereqs(lst, cx)
    for _, p in ipairs(list(lst)) do
      if type(p) == "table" then
        if p._type == "ContractPrerequisite_Locality" and isref(p.localityAvailable) then
          for s in pairs(systems_of(p.localityAvailable)) do cx.systems[s] = true end
          local lid = suffix(p.localityAvailable._record)
          local smo = d.recByName["StarMapObject." .. lid]
          local nm = smo and c:T(d:record(smo, 0).name)
          if nm and not lid:find("^Region") and not lid:find("And") and lid ~= "Stanton" and lid ~= "Pyro" and lid ~= "Nyx" then
            out.locationPools[lid] = { name = (nm:gsub("\194\160", " ")) }
            cx.locations[lid] = true
          end
        elseif p._type == "ContractPrerequisite_Reputation" and isref(p.minStanding) then
          local st = c:rec(p.minStanding, 1) or {}
          local stand = { name = c:T(st.displayName) or st.name, minReputation = st.minReputation, scope = scope_of(p.scope) }
          -- « exclude » : la mission disparaît à partir de ce rang (rang maximum)
          if p.exclude then cx.maxStanding = stand else cx.minStanding = stand end
          if isref(p.factionReputation) then cx.faction = p.factionReputation end
        elseif p._type == "ContractPrerequisite_Reputation" and p.exclude == false and isref(p.scope) then
          cx.scope = scope_of(p.scope)
        elseif p._type == "ContractPrerequisite_CompletedContractTags" then
          local need = tag_list(p.requiredCompletedContractTags)
          if #need > 0 then cx.needs = { tags = need, count = p.requiredCountValue or 1 } end
          local excl = tag_list(p.excludedCompletedContractTags)
          if #excl > 0 then cx.excludes = { tags = excl, count = p.excludedCountValue or 1 } end
        end
      end
    end
  end

  local function copy(cx)
    local n = { systems = {}, locations = {}, minStanding = cx.minStanding, maxStanding = cx.maxStanding, faction = cx.faction, scope = cx.scope,
      needs = cx.needs, excludes = cx.excludes }
    for k in pairs(cx.systems) do n.systems[k] = true end
    for k in pairs(cx.locations) do n.locations[k] = true end
    return n
  end

  for _, r in ipairs(d:of_type("ContractGenerator")) do
    local gen = d:record(r, 14)
    local gfile = (gen._file or ""):lower()
    local guild = gfile:match("contractgenerator/([^/]+)/") or "autres"
    local genEvent = #list(gen.required_active_scenarios) > 0
    for _, g in ipairs(list(gen.generators)) do
      if type(g) == "table" and not g.notForRelease then
        local gcx = { systems = {}, locations = {} }
        local av = tbl(g.defaultAvailability) or {}
        prereqs(av.prerequisites, gcx)
        local contractor = c:T(sparam(g.contractParams, "Contractor"))
        for _, k in ipairs(list(g.contracts)) do
          if type(k) == "table" and not k.notForRelease then
            local cr = tbl(k.contractResults) or {}
            local rewards, uec, reps, items, gives = {}, nil, {}, {}, {}
            for _, x in ipairs(list(cr.contractResults)) do
              if type(x) == "table" then
                local onSuccess = list(x.missionResults)[1] == true
                if x._type == "ContractResult_LegacyReputation" and onSuccess then
                  local a = tbl(x.contractResultReputationAmounts)
                  local amt = a and c:rec(a.reward, 1)
                  if amt and amt.reputationAmount and amt.reputationAmount ~= 0 then
                    reps[#reps + 1] = { amount = amt.reputationAmount, faction = isref(a.factionReputation) and c:guid(a.factionReputation) or nil,
                      scope = scope_of(a.reputationScope) }
                    if isref(a.factionReputation) then
                      local fg = c:guid(a.factionReputation)
                      if fg and not out.factions[fg] then
                        local fr = c:rec(a.factionReputation, 1) or {}
                        out.factions[fg] = { name = c:T(fr.displayName) or suffix(a.factionReputation._record) }
                      end
                    end
                  end
                elseif x._type == "ContractResult_Item" and onSuccess and isref(x.entityClass) then
                  items[#items + 1] = { name = entity_name(x.entityClass), amount = x.amount or 1 }
                elseif x._type == "ContractResult_CompletionTags" and onSuccess then
                  for _, ct in ipairs(list(x.completionTags)) do
                    if type(ct) == "table" and isref(ct.tag) then
                      local id = suffix(ct.tag._record)
                      if out.tags[id] == nil then out.tags[id] = (c:rec(ct.tag, 1) or {}).tagName or id end
                      gives[#gives + 1] = { tag = id, count = ct.count or 1 }
                    end
                  end
                end
                if x._type == "BlueprintRewards" and isref(x.blueprintPool) then
                  local trig = "success"
                  for i, v in ipairs(list(x.missionResults)) do if v == true then trig = TRIG[i] or "other"; break end end
                  rewards[#rewards + 1] = { blueprintPool = pool(x.blueprintPool), chance = round(x.chance or 1), trigger = trig }
                elseif x._type == "ContractResult_Reward" then
                  uec = tbl(x.contractReward) and x.contractReward.reward
                elseif x._type == "ContractResult_LegacyReputation" and not gcx.faction then
                  local a = tbl(x.contractResultReputationAmounts)
                  if a and isref(a.factionReputation) then gcx.faction = a.factionReputation end
                end
              end
            end
            -- sous-contrats : variantes du même contrat (souvent un rang ou un lieu différent)
            local variants = {}
            for _, sc in ipairs(list(k.subContracts)) do if type(sc) == "table" then variants[#variants + 1] = sc end end
            if #variants == 0 then variants[1] = false end
            for _, sub in ipairs(variants) do
              local cx = copy(gcx)
              prereqs(k.additionalPrerequisites, cx)
              if sub then prereqs(sub.additionalPrerequisites, cx) end
              local po = tbl(k.paramOverrides) or {}
              local title, titleFr
              if sub then title, titleFr = c:TM(sparam(sub, "Title")) end
              if not title then title, titleFr = c:TM(sparam(po, "Title")) end
              if not title then title, titleFr = c:TM(sparam(g.contractParams, "Title")) end
              if not title or title:find("^%s*~mission%(Contractor") then
                for _, sc in ipairs(list(k.subContracts)) do
                  local t2, f2 = nil, nil
                  if type(sc) == "table" then t2, f2 = c:TM(sparam(sc, "Title")) end
                  if t2 then title, titleFr = t2, f2; break end
                end
              end
              title = clean_title(untag(title))
              c:pair(title, clean_title(untag(titleFr)))
              local tpl = isref(k.template) and c:rec(k.template, 3)
              local info = tpl and tbl(tpl.contractDisplayInfo) or {}
              local mtype
              local function typename(ref)
                local mt = c:rec(ref, 1) or {}
                return c:T(mt.LocalisedTypeName or mt.displayName or mt.name) or suffix(ref._record)
              end
              if isref(info.type) then mtype = typename(info.type) end
              if isref(po.missionTypeOverride) then mtype = typename(po.missionTypeOverride) end
              local fac
              if cx.faction then
                fac = c:guid(cx.faction)
                local fr = c:rec(cx.faction, 1) or {}
                if fac then out.factions[fac] = { name = c:T(fr.displayName) or suffix(cx.faction._record) } end
              end
              local cc = tpl and tbl(tpl.contractClass) or {}
              local systems, locations = {}, {}
              for s in pairs(cx.systems) do systems[#systems + 1] = s end
              for l in pairs(cx.locations) do locations[#locations + 1] = l end
              table.sort(systems); table.sort(locations)
              out.contracts[#out.contracts + 1] = {
                title = title or k.debugName, debugName = k.debugName, contractorName = contractor,
                missionType = mtype, factionGuid = fac, minStanding = cx.minStanding, rewardUEC = uec,
                buyIn = (cr.contractBuyInAmount or 0) > 0 and cr.contractBuyInAmount or nil,
                onceOnly = av.onceOnly or nil, illegal = info.illegal or nil,
                canBeShared = tbl(cc.additionalParams) and cc.additionalParams.canBeShared or nil,
                systems = systems, locations = locations, blueprintRewards = rewards,
                guild = guild, event = genEvent or nil, reps = #reps > 0 and reps or nil, items = #items > 0 and items or nil,
                maxStanding = cx.maxStanding, scope = (cx.minStanding and cx.minStanding.scope) or cx.scope,
                maxPlayers = av.maxPlayersPerInstance,
                needs = cx.needs, excludes = cx.excludes, gives = #gives > 0 and gives or nil,
              }
            end
          end
        end
      end
    end
  end
  return out
end

X.ctx = ctx
return X
