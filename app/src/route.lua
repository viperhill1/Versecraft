-- Route de minage théorique : plus petit ensemble de lieux couvrant tous les minerais voulus
-- (problème de couverture d'ensemble, résolu exactement pour les petites routes, sinon glouton)
local bit = require("bit")
local band, bor, lshift = bit.band, bit.bor, bit.lshift

local R = {}

R.SYSTEM_ORDER = { Stanton = 1, Pyro = 2, Nyx = 3 }
R.TYPE_ORDER = { lagrange = 1, belt = 2, cluster = 3, special = 4, planet = 5, moon = 6, cave = 7, event = 8 }

local function popcount(x)
  local c = 0
  while x ~= 0 do x = band(x, x - 1); c = c + 1 end
  return c
end

-- mining : données ; opts = { ores = {noms}, methods = {ship=true,...}, systems = {Stanton=true,...}, thr = 0.05 }
function R.plan(mining, opts)
  local res = { stops = {}, uncovered = {}, assign = {}, exact = true }
  local names, idx = {}, {}
  for _, n in ipairs(opts.ores) do
    if not idx[n] then names[#names + 1] = n; idx[n] = #names end
  end
  local n = #names
  if n == 0 or not mining then return res end
  if n > 30 then n = 30 end

  -- candidats
  local cands = {}
  for _, L in ipairs(mining.locations) do
    if opts.systems[L.system] then
      local mask, best = 0, {}
      for _, a in ipairs(L.ores) do
        local i = idx[a.ore]
        if i and i <= n and opts.methods[a.method or ""] and (a.chance or 0) >= (opts.thr or 0) then
          if not best[i] or a.chance > best[i].chance then best[i] = a end
          mask = bor(mask, lshift(1, i - 1))
        end
      end
      if mask ~= 0 then cands[#cands + 1] = { loc = L, mask = mask, best = best } end
    end
  end

  -- minerais impossibles à couvrir avec ces filtres
  local coverable = 0
  for _, c in ipairs(cands) do coverable = bor(coverable, c.mask) end
  for i = 1, n do
    if band(coverable, lshift(1, i - 1)) == 0 then res.uncovered[#res.uncovered + 1] = names[i] end
  end
  local target = coverable
  if target == 0 then return res end

  -- lieux imposés par le joueur (ex. Savrilium -> Glaciem Ring)
  local forced, forcedMask = {}, 0
  res.preferMissing = {}
  for ore, locName in pairs(opts.prefer or {}) do
    local i = idx[ore]
    if i and i <= n then
      local hit
      for _, c in ipairs(cands) do if c.loc.name == locName and c.best[i] then hit = c end end
      if hit then
        if not forced[hit] then forced[hit] = true; forced[#forced + 1] = hit end
        forcedMask = bor(forcedMask, hit.mask)
      else
        res.preferMissing[#res.preferMissing + 1] = ore .. " → " .. locName
      end
    end
  end
  if #forced > 0 then
    target = band(target, bit.bnot(forcedMask))
    local rest = {}
    for _, c in ipairs(cands) do
      if not forced[c] then
        c.mask = band(c.mask, target)   -- ne compter que ce qui reste à couvrir
        if c.mask ~= 0 then rest[#rest + 1] = c end
      end
    end
    cands = rest
  end

  -- retirer les lieux dominés (même minerais ou moins, probabilités pas meilleures)
  local kept = {}
  for ai, a in ipairs(cands) do
    local dominated = false
    for bi, b in ipairs(cands) do
      if ai ~= bi and band(a.mask, b.mask) == a.mask then
        local better = true
        local strictly = a.mask ~= b.mask
        for i = 1, n do
          if a.best[i] and band(a.mask, lshift(1, i - 1)) ~= 0 then
            if not b.best[i] or b.best[i].chance < a.best[i].chance then better = false; break end
            if b.best[i].chance > a.best[i].chance then strictly = true end
          end
        end
        if better and (strictly or bi < ai) then dominated = true; break end
      end
    end
    if not dominated then kept[#kept + 1] = a end
  end
  cands = kept
  table.sort(cands, function(a, b) return popcount(a.mask) > popcount(b.mask) end)
  local m = #cands
  local suffix = {}
  suffix[m + 1] = 0
  for i = m, 1, -1 do suffix[i] = bor(suffix[i + 1], cands[i].mask) end

  local function evaluate(set)
    local score, sys = 0, {}
    local nsys = 0
    for i = 1, n do
      local b = 0
      for _, c in ipairs(set) do
        local e = c.best[i]
        if e and e.chance > b then b = e.chance end
      end
      score = score + b
    end
    for _, c in ipairs(set) do
      if not sys[c.loc.system] then sys[c.loc.system] = true; nsys = nsys + 1 end
    end
    return score - nsys * 0.5 -- favoriser moins de systèmes (sauts)
  end

  local best, bestScore
  local evals, LIMIT = 0, 400000
  local chosen = {}
  local function dfs(start, k, mask)
    if evals > LIMIT then return end
    if #chosen == k then
      evals = evals + 1
      if mask == target then
        local sc = evaluate(chosen)
        if not bestScore or sc > bestScore then
          bestScore = sc
          best = {}
          for i, c in ipairs(chosen) do best[i] = c end
        end
      end
      return
    end
    for i = start, m do
      if bor(mask, suffix[i]) ~= target then return end
      chosen[#chosen + 1] = cands[i]
      dfs(i + 1, k, bor(mask, cands[i].mask))
      chosen[#chosen] = nil
      if evals > LIMIT then return end
    end
  end
  if target == 0 then best = {} end
  for k = 1, math.min(6, m) do
    if best then break end
    dfs(1, k, 0)
    if best or evals > LIMIT then break end
  end

  if not best then
    -- glouton
    res.exact = false
    best = {}
    local mask = 0
    while mask ~= target do
      local pick, gain, sc = nil, -1, -1
      for _, c in ipairs(cands) do
        local g = popcount(band(c.mask, bit.bnot(mask)))
        if g > 0 then
          local s = 0
          for i = 1, n do if c.best[i] then s = s + c.best[i].chance end end
          if g > gain or (g == gain and s > sc) then pick, gain, sc = c, g, s end
        end
      end
      if not pick then break end
      best[#best + 1] = pick
      mask = bor(mask, pick.mask)
    end
  end

  for _, c in ipairs(forced) do best[#best + 1] = c end

  -- ordre : par système puis type de lieu
  table.sort(best, function(a, b)
    local sa, sb = R.SYSTEM_ORDER[a.loc.system] or 9, R.SYSTEM_ORDER[b.loc.system] or 9
    if sa ~= sb then return sa < sb end
    local ta, tb = R.TYPE_ORDER[a.loc.type] or 9, R.TYPE_ORDER[b.loc.type] or 9
    if ta ~= tb then return ta < tb end
    return a.loc.name < b.loc.name
  end)

  -- chaque minerai va à l'arrêt où sa probabilité est la meilleure
  for _, c in ipairs(best) do res.stops[#res.stops + 1] = { loc = c.loc, ores = {}, also = {} } end
  for i = 1, n do
    local bs, be
    local pref = opts.prefer and opts.prefer[names[i]]
    for si, c in ipairs(best) do
      local e = c.best[i]
      if e and (not be or e.chance > be.chance) then bs, be = si, e end
    end
    if pref then
      for si, c in ipairs(best) do
        if c.loc.name == pref and c.best[i] then bs, be = si, c.best[i] end
      end
    end
    if bs then
      local st = res.stops[bs]
      st.ores[#st.ores + 1] = { ore = names[i], chance = be.chance, method = be.method, minPct = be.minPct, maxPct = be.maxPct,
        pinned = pref ~= nil and res.stops[bs].loc.name == pref }
      res.assign[names[i]] = bs
      for si, c in ipairs(best) do
        if si ~= bs and c.best[i] then
          local o = res.stops[si].also
          o[#o + 1] = names[i]
        end
      end
    end
  end
  for _, st in ipairs(res.stops) do
    table.sort(st.ores, function(a, b) return a.chance > b.chance end)
  end
  res.evals = evals
  return res
end

return R
