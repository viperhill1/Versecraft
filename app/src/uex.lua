-- Prix et boutiques des composants de vaisseau, depuis l'API publique d'UEX (uexcorp.space).
-- Les identifiants d'objets d'UEX (item_uuid) sont ceux du jeu : on les relie directement aux
-- composants lus dans les fichiers du jeu (data/vaisseaux.lua). Données de la communauté.
-- Écrit data/boutiques.lua : { fetched, items = { [uuid] = { {t = terminal, p = prix, d = date}, … } },
--                              terminals = { [id] = { name, sys, path } } }
local json = require("lib.json")
local serialize = require("lib.serialize")
local fetch = require("src.fetch")

local U = { API = "https://api.uexcorp.space/2.0/" }
local IS_WIN = package.config:sub(1, 1) == "\\"

-- Téléchargement sans fenêtre console sous Windows (urlmon), curl ailleurs
local function download(url, dest)
  if IS_WIN then
    local ffi = require("ffi")
    pcall(ffi.cdef, [[
      long URLDownloadToFileW(void *caller, const uint16_t *url, const uint16_t *file, unsigned long reserved, void *cb);
      int MultiByteToWideChar(unsigned int cp, unsigned long flags, const char *s, int n, uint16_t *w, int wn);
    ]])
    local function W(s)
      local n = ffi.C.MultiByteToWideChar(65001, 0, s, -1, nil, 0)
      local b = ffi.new("uint16_t[?]", n)
      ffi.C.MultiByteToWideChar(65001, 0, s, -1, b, n)
      return b
    end
    local urlmon = ffi.load("urlmon")
    local hr = urlmon.URLDownloadToFileW(nil, W(url), W((dest:gsub("/", "\\"))), 0, nil)
    if hr ~= 0 then error(("téléchargement impossible (%s, code %d)"):format(url, tonumber(hr)), 0) end
  else
    local ok = os.execute('curl -sSL --fail --retry 2 -A SC-Companion -o "' .. dest .. '" "' .. url .. '"')
    if ok ~= true and ok ~= 0 then error("téléchargement impossible : " .. url, 0) end
  end
  local s = fetch.readfile(dest)
  if not s or #s == 0 then error("réponse vide : " .. url, 0) end
  return s
end

local function api(name, cache, src)
  local s
  if src then s = fetch.readfile(src .. "/" .. name .. ".json") or error("fichier de test absent : " .. name, 0)
  else s = download(U.API .. name, cache .. "/uex_" .. name .. ".json") end
  local j = json.decode(s)
  if type(j) ~= "table" or j.status ~= "ok" or type(j.data) ~= "table" then
    error("réponse inattendue d'UEX pour " .. name .. " (" .. tostring(type(j) == "table" and j.status) .. ")", 0)
  end
  return j.data
end

local function nz(s) return (type(s) == "string" and s ~= "") and s or nil end

-- wanted : ensemble des GUID d'objets à garder (composants de vaisseau) ou nil = tout
-- src (tests) : dossier contenant terminals.json et items_prices_all.json au lieu de l'API
function U.update(dataDir, log, wanted, src)
  local cache = dataDir .. "/_cache"
  fetch.mkdir(cache)
  log("Prix des boutiques (UEX)…")
  local terms = api("terminals", cache, src)
  local prices = api("items_prices_all", cache, src)
  local T = {}
  for _, t in ipairs(terms) do
    if type(t) == "table" and t.id then
      local path = {}
      for _, k in ipairs({ "star_system_name", "planet_name", "moon_name", "space_station_name", "city_name", "outpost_name" }) do
        local v = nz(t[k])
        if v and v ~= path[#path] then path[#path + 1] = v end
      end
      T[t.id] = { name = nz(t.displayname) or nz(t.name) or ("#" .. t.id), sys = nz(t.star_system_name), path = path }
    end
  end
  local items, used, n = {}, {}, 0
  for _, r in ipairs(prices) do
    local id = type(r) == "table" and nz(r.item_uuid)
    local p = id and tonumber(r.price_buy)
    if id and p and p > 0 and T[r.id_terminal] and (not wanted or wanted[id]) then
      -- nom de la boutique (« CenterMass Area 18 ») : celui des prix, plus précis que celui du terminal
      if nz(r.terminal_name) and not T[r.id_terminal].shop then T[r.id_terminal].shop = r.terminal_name end
      local l = items[id]
      if not l then l = {}; items[id] = l end
      l[#l + 1] = { t = r.id_terminal, p = math.floor(p + 0.5), d = tonumber(r.date_modified) }
      used[r.id_terminal] = true
      n = n + 1
    end
  end
  -- prix de vente du RMC et des Construction Materials (récupération), par terminal, du plus payant au moins payant
  local commodities = {}
  local okc, cp = pcall(api, "commodities_prices_all", cache, src)
  if okc and type(cp) == "table" then
    for _, r in ipairs(cp) do
      if type(r) == "table" then
        local nm = (nz(r.commodity_name) or ""):lower()
        local key = (nm:find("recycled material") or nz(r.commodity_code) == "RMC") and "RMC"
          or (nm:find("construction material") and "CM") or nil
        local p = tonumber(r.price_sell)
        if key and p and p > 0 and T[r.id_terminal] then
          if nz(r.terminal_name) and not T[r.id_terminal].shop then T[r.id_terminal].shop = r.terminal_name end
          local l = commodities[key] or {}
          commodities[key] = l
          l[#l + 1] = { t = r.id_terminal, p = math.floor(p + 0.5), d = tonumber(r.date_modified) }
          used[r.id_terminal] = true
        end
      end
    end
    for _, l in pairs(commodities) do table.sort(l, function(a, b) return a.p > b.p end) end
  elseif not okc then
    log("Prix du RMC non disponibles (UEX) : " .. tostring(cp))
  end
  local terminals = {}
  for id in pairs(used) do
    local t = T[id]
    terminals[id] = { name = t.shop or t.name, sys = t.sys, path = t.path }
  end
  for _, l in pairs(items) do table.sort(l, function(a, b) return a.p < b.p end) end
  local out = { fetched = os.date("%Y-%m-%d %H:%M"), fetchedT = os.time(), items = items, terminals = terminals, commodities = commodities,
    source = "UEX (uexcorp.space)" }
  assert(fetch.writefile(dataDir .. "/boutiques.lua",
    serialize.module(out, "Prix et boutiques des composants — données de la communauté UEX (uexcorp.space)")))
  local ni, nt = 0, 0
  for _ in pairs(items) do ni = ni + 1 end
  for _ in pairs(terminals) do nt = nt + 1 end
  log(("Boutiques : %d composants en vente dans %d boutiques (UEX)"):format(ni, nt))
  return ni
end

return U
