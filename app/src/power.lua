-- Gestion de l'énergie d'un vaisseau (pastilles), à partir des données du jeu.
-- Les règles de calcul (refroidissement, réserve des armes, signatures, recharge du boost)
-- suivent la logique publiée par erkul.games, appliquée aux valeurs lues dans la base du jeu.
local P = {}

-- types de composants qui ont leur propre colonne de pastilles
local COLS = { Shield = "shield", Cooler = "cooler", Radar = "radar", LifeSupportGenerator = "life",
  QuantumDrive = "qdrive", FlightController = "engine", WeaponMining = "mining", TractorBeam = "tractor",
  SalvageHead = "salvage", EMP = "emp", QuantumInterdictionGenerator = "qed" }
P.COLS = COLS
-- composants dont la consommation compte deux fois dans la demande de refroidissement (comme erkul)
local SCALED = { shield = true, life = true, radar = true, qdrive = true }

-- palier de puissance actif pour n pastilles (bas / moyen / haut)
function P.range_mod(pr, n)
  if not pr then return 1 end
  for i, r in ipairs(pr) do
    local nxt = pr[i + 1] and pr[i + 1][1] or math.huge
    if n >= r[1] and n < nxt then return r[2] end
  end
  return 1
end

-- pastilles minimales pour qu'un composant fonctionne
function P.floor_of(units, minFrac)
  if units <= 0 then return 0 end
  local f = (minFrac and minFrac > 0) and minFrac or 1 / units
  return math.floor(units * f + 0.5)
end

-- courbe de Bézier (points de contrôle) : valeur y pour x donné
function P.bezier(pts, x)
  if not pts or #pts < 2 then return 1 end
  x = math.max(0, math.min(1, x))
  local best, by = math.huge, pts[1][2]
  for i = 0, 200 do
    local t = i / 200
    local xs, ys = {}, {}
    for k, p in ipairs(pts) do xs[k], ys[k] = p[1], p[2] end
    for n = #xs - 1, 1, -1 do
      for k = 1, n do
        xs[k] = xs[k] + (xs[k + 1] - xs[k]) * t
        ys[k] = ys[k] + (ys[k + 1] - ys[k]) * t
      end
    end
    local d = math.abs(xs[1] - x)
    if d < best then best, by = d, ys[1] end
  end
  return by
end

-- blocs d'une colonne : le minimum forme un seul bloc (« critique »), puis une pastille par bloc
local function blocks_of(members, roundRobin)
  local bl = {}
  for i, mb in ipairs(members) do
    if mb.floor > 0 then bl[#bl + 1] = { size = mb.floor, member = i, crit = true } end
  end
  local rest, any = {}, true
  for i, mb in ipairs(members) do rest[i] = mb.units - mb.floor end
  while any do
    any = false
    for i in ipairs(members) do
      if rest[i] > 0 then bl[#bl + 1] = { size = 1, member = i }; rest[i] = rest[i] - 1; any = true end
    end
  end
  local cum = 0
  for _, b in ipairs(bl) do b.from = cum; cum = cum + b.size end
  return bl
end

-- Colonnes du vaisseau à partir de la liste des emplacements (sl.it = composant effectif)
-- Les boucliers partagent une seule colonne (au plus shMax boucliers alimentés).
function P.columns(ship, list)
  local cols, total, plants, weapons, wraw = {}, 0, {}, {}, 0
  local armor
  local shields = {}
  for _, sl in ipairs(list) do
    local it = sl.it
    if it then
      if it.type == "PowerPlant" and it.pwrGen then
        total = total + it.pwrGen
        plants[#plants + 1] = it
      elseif it.type == "WeaponGun" then
        weapons[#weapons + 1] = sl
        wraw = wraw + (it.pwr or 0)
      elseif it.type == "Armor" then
        armor = it.stats and it.stats.sigMul
      end
      local k = COLS[it.type]
      if k and it.pwr and it.pwr > 0 then
        local units = math.max(1, math.floor(it.pwr + 0.5))
        local mb = { it = it, units = units, floor = P.floor_of(units, it.minFrac), path = sl.path }
        if k == "shield" then shields[#shields + 1] = mb
        else cols[#cols + 1] = { key = sl.path, kind = k, it = it, units = units, floor = mb.floor, path = sl.path, members = { mb } } end
      end
    end
  end
  -- plusieurs générateurs (n allumés) : chacun donne arrondi((segments + bonus de fabrication) / n)
  -- + (n − 1) × bonus de sa taille (ItemResourceNetworkGlobal.powerParams.modifiers, S0…S4 = 0, 1, 2, 3, 4).
  -- Vérifié avec spviewer, Paladin 3 × JS-400 (21, S2) : Q0 (−4) → 10, Q706 (+2) → 12, Q1000 (+4) → 12.
  -- Avec 2 générateurs, le bonus de fabrication compte donc pour moitié.
  local np = #plants
  local mods = P.powerMods or { 0, 1, 2, 3, 4 }
  local plantShare = {}
  total = 0
  for i, it in ipairs(plants) do
    local gen = it.pwrGen
    if np > 1 then
      local sz = mods[(it.size or 0) + 1] or mods[#mods] or 0
      plantShare[i] = math.floor(gen / np + 0.5) + (np - 1) * sz
    else
      plantShare[i] = gen
    end
    total = total + plantShare[i]
  end
  local shMax = ship.shMax or 2
  if #shields > 0 then
    table.sort(shields, function(x, y) return x.path < y.path end)
    local mem, units = {}, 0
    for i = 1, math.min(shMax, #shields) do mem[i] = shields[i]; units = units + shields[i].units end
    cols[#cols + 1] = { key = "shields", kind = "shield", units = units, floor = mem[1].floor, path = "", members = mem,
      it = mem[1].it, off = #shields - #mem }
  end
  local order = { engine = 1, shield = 2, cooler = 3, radar = 4, life = 5, qdrive = 6, mining = 7, tractor = 8, salvage = 9, emp = 10, qed = 11 }
  table.sort(cols, function(x, y)
    if x.kind ~= y.kind then return order[x.kind] < order[y.kind] end
    return x.path < y.path
  end)
  for _, c in ipairs(cols) do c.blocks = blocks_of(c.members) end
  local pool
  if #weapons > 0 then
    local size = ship.wpool or 0
    if size <= 0 then size = math.max(1, math.ceil(wraw)) end
    pool = { size = size, points = math.min(size, math.max(1, math.ceil(wraw - 1e-6))), raw = wraw }
  end
  return { cols = cols, total = total, plants = plants, plantShare = plantShare, weapons = weapons, pool = pool, armor = armor, shMax = shMax }
end

-- pastilles reçues par chaque membre d'une colonne pour n pastilles (blocs entiers seulement)
function P.split(c, n)
  local out = {}
  for i in ipairs(c.members) do out[i] = 0 end
  for _, b in ipairs(c.blocks) do
    if b.from + b.size > n then break end
    out[b.member] = out[b.member] + b.size
  end
  return out
end
-- plus grande limite de bloc <= n
function P.snap(c, n)
  local best = 0
  for _, b in ipairs(c.blocks) do if b.from + b.size <= n then best = b.from + b.size end end
  return best
end
-- taille du prochain bloc à partir de cur
function P.next_step(c, cur)
  for _, b in ipairs(c.blocks) do if b.from == cur then return b.size end end
  return nil
end

-- la colonne est-elle utilisable dans ce mode ? (SCM : pas de quantique ; NAV : ni armes ni boucliers)
function P.allowed(kind, mode)
  if mode == "NAV" then return kind ~= "weapon" and kind ~= "shield" end
  return kind ~= "qdrive"
end

-- répartition automatique (ordre d'erkul : minimums vitaux, puis armes, boucliers, radar, moteurs ;
-- un refroidisseur reçoit une pastille de plus dès que la demande de refroidissement dépasserait 100 %)
function P.auto(m, mode)
  local a = { mode = mode, seg = {}, wsel = 0 }
  local function left() return m.total - P.used(m, a) end
  local function each(kind, f) for _, c in ipairs(m.cols) do if c.kind == kind and P.allowed(kind, mode) then f(c) end end end
  local function cooler_up()
    for _, c in ipairs(m.cols) do
      if c.kind == "cooler" then
        local cur = a.seg[c.key] or 0
        local step = P.next_step(c, cur)
        if step and step <= left() then a.seg[c.key] = cur + step; return true end
      end
    end
  end
  -- ajoute un bloc à la fois ; si le refroidissement déborde, un refroidisseur passe avant
  local function give(c, n)
    while true do
      local isW = c == "weapon"
      local cur = isW and a.wsel or (a.seg[c.key] or 0)
      if cur >= n then return end
      local step = isW and 1 or P.next_step(c, cur)
      if not step or step > left() then return end
      if isW then a.wsel = cur + step else a.seg[c.key] = cur + step end
      if not isW and c.kind == "cooler" then
      elseif P.compute(m, a).coolRatio > 1 then
        if isW then a.wsel = cur else a.seg[c.key] = cur end
        if not cooler_up() then
          if isW then a.wsel = cur + step else a.seg[c.key] = cur + step end
        end
      end
    end
  end
  -- total des blocs critiques d'une colonne (tous ses composants allumés au minimum)
  local function crit(c) local t = 0; for _, b in ipairs(c.blocks) do if b.crit then t = t + b.size end end; return t end
  local first = true
  -- 1. minimums
  each("life", function(c) give(c, c.floor) end)
  each("cooler", function(c) if first then give(c, c.floor); first = false end end)
  if mode ~= "NAV" then
    if m.pool then give("weapon", 1) end
    each("shield", function(c) give(c, crit(c)) end)
  else
    each("qdrive", function(c) give(c, c.floor) end)
  end
  each("radar", function(c) give(c, c.floor) end)
  each("engine", function(c) give(c, c.floor) end)
  -- 2. remplissage
  if mode ~= "NAV" then
    if m.pool then give("weapon", m.pool.points) end
    each("shield", function(c) give(c, c.units) end)
  else
    each("qdrive", function(c) give(c, c.units) end)
  end
  each("radar", function(c) give(c, c.units) end)
  each("engine", function(c) give(c, c.units) end)
  each("life", function(c) give(c, c.units) end)
  return a
end

-- nombre de pastilles utilisées
function P.used(m, a)
  local u = a.wsel or 0
  for _, c in ipairs(m.cols) do u = u + (a.seg[c.key] or 0) end
  return u
end

-- pastilles actives de chaque membre d'une colonne (0 si interdite dans ce mode)
local function members_active(c, a)
  if not P.allowed(c.kind, a.mode) then
    local z = {}
    for i in ipairs(c.members) do z[i] = 0 end
    return z
  end
  local sp = P.split(c, math.min(c.units, a.seg[c.key] or 0))
  for i, mb in ipairs(c.members) do if sp[i] < mb.floor then sp[i] = 0 end end
  return sp
end
P.members_active = members_active

-- effets d'une répartition sur tout le vaisseau
function P.compute(m, a)
  local r = { used = P.used(m, a), total = m.total, cols = {} }
  local wsel = (m.pool and a.mode ~= "NAV") and math.min(a.wsel or 0, m.pool.size) or 0
  -- fraction de chaque composant : (actives / pastilles) × palier
  local cooling, demandScaled, nonWeapon = 0, 0, 0
  local shHp, shRegen, shRegenMax = 0, 0, 0
  local emOther, irCool = 0, 0
  for _, c in ipairs(m.cols) do
    local act = members_active(c, a)
    local ntot, fsum = 0, 0
    if P.allowed(c.kind, a.mode) then nonWeapon = nonWeapon + math.min(c.units, a.seg[c.key] or 0) end
    for i, mb in ipairs(c.members) do
      local n = act[i]
      local it, s = mb.it, mb.it.stats or {}
      local mod = P.range_mod(it.pr, n)
      local frac = n > 0 and (n / mb.units) * mod or 0
      ntot, fsum = ntot + n, fsum + frac
      if SCALED[c.kind] and n > 0 then demandScaled = demandScaled + n * mod end
      if c.kind == "cooler" then
        cooling = cooling + (it.coolGen or 0) * frac
        if it.ir and n > 0 then irCool = irCool + it.ir * frac end
      elseif c.kind == "shield" then
        if n > 0 then shHp = shHp + (s.hp or 0) end
        shRegen = shRegen + (s.regen or 0) * frac
        shRegenMax = shRegenMax + (s.regen or 0)
      elseif c.kind == "engine" then
        r.engine = { n = n, col = mb }
      elseif c.kind == "radar" then
        r.radar = frac
      elseif c.kind == "qdrive" then
        r.qdOn = n > 0
      end
      -- EM des composants : le quantique compte en entier dès qu'il est allumé
      if it.em and n > 0 then
        if c.kind == "qdrive" then emOther = emOther + it.em * P.range_mod(it.pr, mb.units)
        else emOther = emOther + it.em * mod * (n / mb.units) end
      end
    end
    r.cols[c.key] = { n = ntot, frac = fsum / #c.members }
  end
  -- réserve des armes
  local poolRatio, maxRatio = 0, 1
  if m.pool then
    poolRatio = math.min(1, wsel / m.pool.points)
    maxRatio = math.min(1, m.pool.size / m.pool.points)
  end
  local wcons = m.pool and math.min(wsel, m.pool.raw) or 0
  -- refroidissement : demande = pastilles utilisées (+ pastilles × palier des boucliers, radar, support de vie, quantique)
  local demand = nonWeapon + wcons + demandScaled
  r.cooling, r.coolDemand = cooling, demand
  r.coolRatio = cooling > 0 and demand / cooling or (demand > 0 and math.huge or 0)
  r.shieldHp, r.shieldRegen, r.shieldRegenMax = shHp, shRegen, shRegenMax
  r.poolRatio, r.wsel = poolRatio, wsel
  -- armes : DPS soutenu (réserve d'énergie) par emplacement
  r.weapons = {}
  local sustain, burst = 0, 0
  for _, sl in ipairs(m.weapons) do
    local s = sl.it.stats or {}
    local dps = s.dps or 0
    local w = { burst = dps, sustain = (a.mode == "NAV") and 0 or dps }
    if s.regen and s.rate and s.rate > 0 and a.mode ~= "NAV" then
      local rps = s.rate / 60
      local d = math.floor(s.regen.ammo * poolRatio + 0.5)
      local y = s.regen.rps * poolRatio
      if d > 0 and y > 0 then
        local fire, charge = d / rps, s.regen.cd + d / y
        w.sustain = dps * fire / (fire + charge)
        w.shots, w.fireT, w.chargeT = d, fire, charge
      else
        w.sustain, w.shots = 0, 0
      end
    end
    r.weapons[sl.path] = w
    sustain, burst = sustain + w.sustain, burst + dps
  end
  r.dpsSustain, r.dpsBurst = sustain, burst
  -- boost : recharge du réservoir de postcombustion selon les pastilles moteurs
  local e = r.engine
  if e then
    local fs = e.col.it.stats or {}
    local fl, units = e.col.floor, e.col.units
    local f = (e.n > 0 and units - fl > 0) and math.max(0, math.min(1, (e.n - fl) / (units - fl))) or 0
    local curve = (a.mode == "NAV" and fs.boostCurveNav) or fs.boostCurve
    local k = e.n > 0 and P.bezier(curve, f) or 0
    local regen = (fs.boostRegen or 0) * k
    r.boostRegen = regen
    r.boostTime = regen > 0 and (fs.boostCap or 0) / regen or nil
    r.boostTimeMax = (fs.boostRegen or 0) > 0 and (fs.boostCap or 0) / fs.boostRegen or nil
  end
  -- signatures
  local sm = m.armor or {}
  local emMul, irMul = sm[2] or 1, sm[1] or 1
  local use = m.total > 0 and (nonWeapon + wcons) / m.total or 0
  local emPlants = 0
  if #m.plants > 0 and use > 0 then
    local y = math.floor(m.total * use + 0.5) / #m.plants
    for _, it in ipairs(m.plants) do emPlants = emPlants + (it.em or 0) * P.range_mod(it.pr, y) end
    emPlants = emPlants * use
  end
  local emW = 0
  if m.pool and wsel > 0 then
    local en = m.pool.points
    local sel = wsel / en
    for _, sl in ipairs(m.weapons) do emW = emW + (sl.it.em or 0) * P.range_mod(sl.it.pr, wsel) * sel end
  end
  r.em = (emPlants + emW + emOther) * emMul
  r.ir = irCool * math.min(1, r.coolRatio) * irMul
  return r
end

-- clic sur le bloc idx d'une colonne : la colonne monte jusqu'à ce bloc (ou redescend s'il est déjà le plus haut)
-- c = colonne (ou { key = "weapon", blocks = … } pour la réserve des armes)
function P.click(m, a, c, idx)
  local isW = c.key == "weapon"
  local cur = isW and (a.wsel or 0) or (a.seg[c.key] or 0)
  local b = c.blocks[idx]
  local want = b.from + b.size
  if want == cur then want = b.from end
  local free = m.total - P.used(m, a) + cur
  if want > free then
    want = P.snap(c, free)
    if want <= cur then return false end
  end
  if isW then a.wsel = want else a.seg[c.key] = want end
  return true
end

return P
