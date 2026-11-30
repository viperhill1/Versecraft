-- Commandes de raffinage lues sur l'écran « REFINEMENT CENTER »
--  * une capture de la commande EN COURS (PROCESSING) crée / complète la commande et sa minuterie ;
--  * une capture de la PRÉPARATION (SETUP) mémorise le minerai brut envoyé et la méthode.
--  Les deux ensemble donnent le rendement réel (raffiné ÷ brut) -> calibrage de la route de minage.
--  « Récupéré » ajoute le raffiné à l'inventaire (cSCU -> SCU, même qualité).
local S = require("src.store")
local Ref = require("src.refining")
local L = require("lib.i18n").L

local J = { orders = {}, setups = {} }

function J.load()
  local d = S.loadfile("raffinages.lua") or {}
  J.orders = d.orders or {}
  J.setups = d.setups or {}
end

function J.save()
  S.savefile("raffinages.lua", { orders = J.orders, setups = J.setups }, "Commandes de raffinage (lues sur les captures)")
end

local function key(r) return (r.mat or "?") .. "#" .. tostring(r.q or "?") end

-- même ligne ? (qualité illisible : on compare le minerai et la quantité)
local function same_row(a, b)
  if a.mat ~= b.mat then return false end
  if a.q and b.q then return a.q == b.q end
  local qa, qb = a.yield or a.todo or a.rawc, b.yield or b.todo or b.rawc
  return qa ~= nil and qb ~= nil and math.abs(qa - qb) <= 1
end

-- ajoute / remplace les rangées (une liste trop longue se lit en 2 captures, avec un défilement)
local function merge_rows(dst, src)
  local added = 0
  for _, r in ipairs(src) do
    local hit
    for _, d in ipairs(dst) do if same_row(d, r) then hit = d; break end end
    if hit then
      for k, v in pairs(r) do if v ~= nil and hit[k] == nil then hit[k] = v end end   -- compléter ce qui manquait
    else
      dst[#dst + 1] = r; added = added + 1
    end
  end
  return added
end

local function same_station(a, b) return (a or ""):lower() == (b or ""):lower() end

local function station_bonus(station, mat)
  for _, r in ipairs((S.mining or {}).refineries or {}) do
    if same_station(r.name, station) then return (r.bonus or {})[mat] or 0 end
  end
  return 0
end

-- Préparation qui correspond à une commande : même station et des (minerai, qualité) en commun
local function find_setup(o)
  local best, bn
  for _, s in ipairs(J.setups) do
    if same_station(s.station, o.station) then
      local have, n = {}, 0
      for _, r in ipairs(s.rows) do have[key(r)] = true end
      for _, r in ipairs(o.rows) do if have[key(r)] then n = n + 1 end end
      -- la majorité des lignes de la commande doivent venir de cette préparation (pas un hasard de qualité)
      local withQ = 0
      for _, r in ipairs(o.rows) do if r.q then withQ = withQ + 1 end end
      if n >= 2 and n >= 0.6 * withQ and (s.t or 0) <= (o.t or math.huge) + 600 and (not bn or n > bn) then best, bn = s, n end
    end
  end
  return best
end

-- Rendement réel : raffiné / brut par ligne, ramené à la méthode sans le bonus de la station
local function measure(o)
  local s = find_setup(o)
  if not s then return end
  o.method = o.method or s.method
  -- qualité illisible sur la commande : la reprendre de la préparation (même minerai, quantité cohérente)
  local used = {}
  for _, r in ipairs(o.rows) do if r.q then used[key(r)] = true end end
  for _, r in ipairs(o.rows) do
    local y = r.yield or r.todo
    if not r.q and y then
      local best, bd
      for _, sr in ipairs(s.rows) do
        if sr.mat == r.mat and sr.q and sr.rawc and not used[key(sr)] then
          local d = math.abs(y / sr.rawc - 0.47)
          if d < 0.15 and (not bd or d < bd) then best, bd = sr, d end
        end
      end
      if best then r.q = best.q; used[key(best)] = true end
    end
  end
  local raw = {}
  for _, r in ipairs(s.rows) do raw[key(r)] = r.rawc end
  local vals = {}
  for _, r in ipairs(o.rows) do
    local b = raw[key(r)]
    local y = r.yield or r.todo
    if b and y and b > 20 then   -- les petites lignes sont trop arrondies pour mesurer
      local ratio = y / b
      if ratio > 0.15 and ratio < 0.95 then
        vals[#vals + 1] = ratio / (1 + station_bonus(o.station, r.mat) / 100)
      end
    end
  end
  if #vals == 0 then return end
  table.sort(vals)
  local med = vals[math.floor((#vals + 1) / 2)]
  o.measured, o.samples = med, #vals
  if o.method then
    local c = Ref.cfg()
    c.yields[o.method] = math.floor(med * 1000 + 0.5) / 1000
    c.measured = c.measured or {}
    c.measured[o.method] = { y = c.yields[o.method], n = #vals, station = o.station }
    S.save_config()
  end
  return med
end

-- Reçoit le résultat de refinery_ocr ; retourne un court résumé pour l'utilisateur
function J.ingest(res, shot, path)
  local msgs = {}
  if res.station then
    res.station = res.station:lower():gsub("(%a)(%w*)", function(a, b) return a:upper() .. b end)
    J.lastStation = res.station
  else res.station = J.lastStation end
  shot = shot or os.time()
  for _, p in ipairs(res.panels or {}) do
    if p.status == "setup" then
      local s
      for _, x in ipairs(J.setups) do
        if same_station(x.station, res.station) and math.abs((x.t or 0) - shot) < 3 * 3600 then s = x end
      end
      if not s then
        s = { station = res.station, method = p.method, t = shot, rows = {} }
        table.insert(J.setups, s)
      end
      s.method = p.method or s.method
      merge_rows(s.rows, p.rows)
      if path then s.files = s.files or {}; s.files[path] = true end
      while #J.setups > 20 do table.remove(J.setups, 1) end
      msgs[#msgs + 1] = L("préparation (%d minerais)"):format(#s.rows)
    else
      local o
      for _, x in ipairs(J.orders) do
        if same_station(x.station, res.station) and p.n and x.n == p.n then o = x end
      end
      if not o then
        -- n° illisible : la commande de la même station qui a le plus de lignes en commun
        local have, bn = {}, 0
        for _, r in ipairs(p.rows) do have[key(r)] = true end
        for _, x in ipairs(J.orders) do
          if same_station(x.station, res.station) and (not p.n or not x.n) then
            local n = 0
            for _, r in ipairs(x.rows) do if have[key(r)] then n = n + 1 end end
            if n > bn and n >= 0.5 * math.min(#x.rows, #p.rows) then o, bn = x, n end
          end
        end
        if o and p.n then o.n = p.n end
      end
      if not o then
        o = { station = res.station, n = p.n, rows = {}, t = shot }
        J.orders[#J.orders + 1] = o
      end
      merge_rows(o.rows, p.rows)
      if path then o.files = o.files or {}; o.files[path] = true end
      -- le temps restant ne fait que baisser : une lecture plus courte pour la même capture = heures perdues
      if p.remain then o.ends = math.max(o.ends or 0, shot + p.remain) end
      if p.status == "done" then o.ends = math.min(o.ends or shot, shot) end
      local m = measure(o)
      msgs[#msgs + 1] = L("commande %s (%d matériaux%s)"):format(tostring(o.n or "?"), #o.rows,
        m and (L(", rendement mesuré ") .. math.floor(m * 100 + 0.5) .. " %") or "")
    end
  end
  -- une préparation lue APRÈS sa commande : recalculer
  for _, o in ipairs(J.orders) do if not o.measured then measure(o) end end
  J.save()
  return table.concat(msgs, ", ")
end

function J.remaining(o)
  if not o.ends then return nil end
  return o.ends - os.time()
end

-- Raffiné d'une commande -> inventaire (cSCU -> SCU)
function J.collect(i)
  local o = J.orders[i]
  if not o then return 0 end
  local n, unk = 0, 0
  for _, r in ipairs(o.rows) do
    local c = r.yield or r.todo
    if c and c > 0 and r.mat then
      S.add_stack(r.mat, c / 100, r.q or 0); n = n + 1
      if not r.q then unk = unk + 1 end
    end
  end
  -- captures de cette commande (et de sa préparation) : à la Corbeille si plus aucune autre commande ne s'en sert
  local files = {}
  for f in pairs(o.files or {}) do files[f] = true end
  local s = find_setup(o)
  table.remove(J.orders, i)
  if s then
    for f in pairs(s.files or {}) do files[f] = true end
    for k, x in ipairs(J.setups) do if x == s then table.remove(J.setups, k); break end end
  end
  local OCR = require("src.ocr")
  for f in pairs(files) do
    local still = false
    for _, x in ipairs(J.orders) do if x.files and x.files[f] then still = true end end
    for _, x in ipairs(J.setups) do if x.files and x.files[f] then still = true end end
    if not still then OCR.discard({ path = f }) end
  end
  J.save()
  return n, unk
end

function J.remove(i)
  table.remove(J.orders, i)
  J.save()
end

-- Préparations pas encore lancées (affichées dans « Mes raffinages »)
function J.pending_setups()
  local out = {}
  for i, x in ipairs(J.setups) do if not x.launched then out[#out + 1] = i end end
  return out
end

-- Raffiné estimé d'une ligne de préparation (cSCU) : brut × rendement de la méthode × bonus de la station
function J.estimate(s, r)
  if not r.rawc then return nil end
  local m
  for _, mm in ipairs(Ref.METHODS or {}) do if mm.id == s.method then m = mm end end
  local y = m and Ref.yield(m) or 0.5
  return math.floor(r.rawc * y * (1 + station_bonus(s.station, r.mat) / 100) + 0.5)
end

-- « Lancée » : la préparation devient une commande (quantités estimées, durée inconnue).
-- Une capture de l'onglet des commandes la complétera ensuite (n°, temps restant, quantités réelles).
function J.launch_setup(i)
  local s = J.setups[i]
  if not s then return end
  local o = { station = s.station, method = s.method, t = os.time(), rows = {}, files = {} }
  for _, r in ipairs(s.rows) do
    o.rows[#o.rows + 1] = { mat = r.mat, q = r.q, known = r.known, todo = J.estimate(s, r), est = true }
  end
  for f in pairs(s.files or {}) do o.files[f] = true end
  s.launched = true
  J.orders[#J.orders + 1] = o
  J.save()
  return o
end

function J.remove_setup(i)
  table.remove(J.setups, i)
  J.save()
end

-- Raffiné attendu pour un matériau (pour la file de craft)
function J.incoming(mat)
  local t = 0
  for _, o in ipairs(J.orders) do
    for _, r in ipairs(o.rows) do if r.mat == mat then t = t + (r.yield or r.todo or 0) / 100 end end
  end
  return t
end

return J
