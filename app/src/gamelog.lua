-- Lecture (seule) du Game.log de Star Citizen pour retrouver les plans reçus
-- Ligne type : <2026-11-17T14:02:11.123Z> [Notice] <SHUDEvent_OnNotification> Added notification "Received Blueprint: FS-9 Magazine (75 cap): " ...
local S = require("src.store")
local L = require("lib.i18n").L

local G = { live = nil }

local IS_WIN = package.config:sub(1, 1) == "\\"

-- Préfixes connus (le texte suit la langue du client)
G.PREFIXES = {
  ["received blueprint"] = true, ["schéma reçu"] = true, ["schema recu"] = true, ["plan reçu"] = true,
  ["blueprint reçu"] = true, ["plano recibido"] = true, ["blueprint erhalten"] = true,
  ["bauplan erhalten"] = true, ["progetto ricevuto"] = true, ["projeto recebido"] = true,
}

-- Plans de départ que tout joueur possède (jamais écrits dans le log)
G.STARTERS = { "^P4%-AR Rifle$", "^P4%-AR.-Magazine", "^S%-38 Pistol$", "^S%-38.-Magazine", "^Field Recon Suit" }

local function norm(s)
  s = s:lower()
  for _, q in ipairs({ "’", "‘", "`", "´" }) do s = s:gsub(q, "'") end
  for _, q in ipairs({ "“", "”" }) do s = s:gsub(q, '"') end
  s = s:gsub("%s+", " ")
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local index
-- Noms français du jeu (data/noms_fr.lua, anglais -> français) : un client en français
-- écrit les noms traduits dans Game.log ; on remonte au nom anglais des plans.
local function fr_reverse()
  local ok, t = pcall(S.loadfile, "noms_fr.lua")
  local names = ok and type(t) == "table" and t.names or {}
  local rev = {}
  for en, fr in pairs(names) do
    if type(en) == "string" and type(fr) == "string" then
      local k = norm(fr)
      if rev[k] == nil then rev[k] = en elseif rev[k] ~= en then rev[k] = false end -- ambigu
    end
  end
  return rev
end

local function bp_index()
  if index and index.src == S.crafting then return index end
  index = { src = S.crafting, map = {}, fr = fr_reverse() }
  for _, b in ipairs(S.crafting and S.crafting.blueprints or {}) do index.map[norm(b.name)] = b end
  return index
end
function G.reset_index() index = nil end

local match_en
function G.match(name)
  local b = match_en(name)
  if b then return b end
  -- client du jeu en français : nom traduit -> nom anglais
  local idx = bp_index()
  local rest = name:match("^%a%a%a/%d+/%a%s+(.+)$")
  for _, cand in ipairs({ name, rest }) do
    local en = cand and idx.fr[norm(cand)]
    if en then
      b = match_en(en)
      if b then return b end
    end
  end
  return nil
end

match_en = function(name)
  local idx = bp_index()
  local n = norm(name)
  if idx.map[n] then return idx.map[n] end
  -- composants de vaisseau : « Civ/1/B Cryo-Star » = classe / taille / grade + nom
  local cls, size, grade, rest = name:match("^(%a%a%a)/(%d+)/(%a)%s+(.+)$")
  if rest then
    local b = idx.map[norm(rest)]
    if b then return b end
  end
  -- sans « Blueprint » final éventuel
  n = n:gsub("%s*blueprint$", "")
  return idx.map[n]
end

-- Analyse une ligne ; retourne nom, date si c'est une notification de plan
function G.parse_line(line)
  -- Le nom peut contenir des guillemets : Received Blueprint: Arclight "Pinecone": " [12] to queue…
  local msg = line:match('Added notification "(.-):%s*"%s*%[') or line:match('Added notification "(.*)"')
  if not msg then return nil end
  local prefix, name = msg:match("^%s*([^:]-)%s*:%s*(.+)$")
  if not prefix then return nil end
  name = name:gsub("%s*:%s*$", ""):gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" then return nil end
  local p = norm(prefix)
  local looks = G.PREFIXES[p] or p:find("blueprint", 1, true) or p:find("schéma", 1, true) or p:find("plan", 1, true)
  if not looks then return nil end
  local date = line:match("^<(%d%d%d%d%-%d%d%-%d%d)")
  return name, date
end

-- Analyse un texte complet ; ajoute au résultat res = { found = {nom=bp}, unknown = {nom=true}, lines = n }
function G.scan_line(line, res)
  res.notes = (res.notes or 0) + 1
  local name, date = G.parse_line(line)
  if name then
    res.lines = res.lines + 1
    res.samples = res.samples or {}
    if #res.samples < 6 then res.samples[#res.samples + 1] = line:sub(1, 260) end
    local bp = G.match(name)
    if bp then
      local e = res.found[bp.name]
      if not e or (date and (not e.date or date < e.date)) then res.found[bp.name] = { bp = bp, date = date } end
    else
      res.unknown[name] = true
    end
  end
end

function G.scan_text(text, res)
  for line in text:gmatch("[^\r\n]+") do
    if line:find("Added notification", 1, true) then G.scan_line(line, res) end
  end
end

-- Lecture en arrière-plan (fil séparé) : pour Game.log + logbackups, qui peuvent peser plusieurs Go.
-- G.scan_start(dossier LIVE) ou G.scan_start(nil, liste de fichiers) ; puis G.scan_poll(job) à chaque image.
function G.scan_start(dir, files)
  local paths = {}
  local res = G.new_result()
  if dir then
    paths[1] = dir .. "/Game.log"
    for _, f in ipairs(G.list_logs(dir .. "/logbackups")) do paths[#paths + 1] = f end
    res.backups = #paths - 1
  else
    for _, f in ipairs(files or {}) do paths[#paths + 1] = f end
  end
  local job = { res = res, paths = paths, done = 0, n = #paths, ch = love.thread.newChannel(), dir = dir }
  job.thread = love.thread.newThread((APP_ROOT or "") .. "src/gamelog_thread.lua")
  job.thread:start(paths, job.ch)
  return job
end

-- Traite ce que le fil a trouvé ; retourne true quand tout est lu
function G.scan_poll(job)
  local res = job.res
  local t0 = love.timer.getTime()
  while love.timer.getTime() - t0 < 0.012 do
    local m = job.ch:pop()
    if not m then break end
    local k = m:sub(1, 1)
    if k == "L" then
      G.scan_line(m:sub(3), res)
    elseif k == "F" then
      local i, n, size = m:match("^F\t(%d+)\t(%d+)\t(%d+)")
      job.done = tonumber(i) or job.done
      res.files = res.files + 1
      if job.dir and tonumber(i) == 1 then res.paths[#res.paths + 1] = "Game.log (" .. size .. " o)" end
    elseif k == "E" then
      local p = m:sub(3)
      if job.dir and p == job.dir .. "/Game.log" then res.errors[#res.errors + 1] = L("Game.log introuvable dans ") .. job.dir end
    elseif k == "D" then
      job.finished = true
    end
  end
  local err = job.thread:getError()
  if err then
    res.errors[#res.errors + 1] = L("Lecture interrompue : ") .. tostring(err)
    job.finished = true
  end
  return job.finished
end

function G.new_result() return { found = {}, unknown = {}, lines = 0, notes = 0, files = 0, errors = {}, paths = {}, samples = {} } end

local function readfile(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read("*a"); f:close()
  return s
end

-- Liste les .log d'un dossier (Windows : API Win32, sans console ; sinon ls)
function G.list_logs(dir)
  local okw, winfs = pcall(require, "src.winfs")
  if okw and winfs.available then
    local out = {}
    for _, n in ipairs(winfs.list(dir, "%.log$") or {}) do out[#out + 1] = dir .. "/" .. n end
    return out
  end
  local out = {}
  local cmd = IS_WIN and ('dir /b /a-d "' .. dir:gsub("/", "\\") .. '\\*.log" 2>nul') or ('ls -1 "' .. dir .. '" 2>/dev/null')
  local p = io.popen(cmd)
  if p then
    for l in p:lines() do
      l = l:gsub("\r", "")
      if l:lower():match("%.log$") then out[#out + 1] = dir .. "/" .. l end
    end
    p:close()
  end
  return out
end

-- Scanne un dossier LIVE (Game.log + logbackups/)
function G.scan_live(dir, res)
  res = res or G.new_result()
  local main = readfile(dir .. "/Game.log")
  if main then G.scan_text(main, res); res.files = res.files + 1; res.paths[#res.paths + 1] = "Game.log (" .. #main .. " o)"
  else res.errors[#res.errors + 1] = L("Game.log introuvable dans ") .. dir end
  local backs = G.list_logs(dir .. "/logbackups")
  res.backups = #backs
  for _, f in ipairs(backs) do
    local t = readfile(f)
    if t then G.scan_text(t, res); res.files = res.files + 1 end
  end
  return res
end

function G.scan_files(paths, res)
  res = res or G.new_result()
  for _, p in ipairs(paths) do
    local t = readfile(p)
    if t then G.scan_text(t, res); res.files = res.files + 1 end
  end
  return res
end

-- Recherche du dossier du jeu : chacun l'installe où il veut.
-- 1) fichiers du RSI Launcher (%APPDATA%\rsilauncher : log.log, réglages) qui contiennent le chemin
-- 2) emplacements habituels sur toutes les lettres de lecteur
-- Retourne une liste { {path=, channel=, hasLog=, source=} } sans doublons.
local function exists(path)
  local f = io.open(path, "rb")
  if f then f:close(); return true end
  return false
end

local function dir_exists(path)
  local okw, winfs = pcall(require, "src.winfs")
  if okw and winfs.available then return winfs.isdir(path) end
  if IS_WIN then
    local p = io.popen('if exist "' .. path:gsub("/", "\\") .. '\\" (echo 1)')
    if p then local r = p:read("*a"); p:close(); return r:find("1") ~= nil end
    return false
  end
  local ok = os.rename(path, path)
  return ok and true or false
end

local function clean(path)
  path = path:gsub("\\\\", "\\"):gsub("\\", "/"):gsub("/+", "/"):gsub("/+$", "")
  return path
end

local function paths_in_text(text, out)
  -- chemins vers ...StarCitizen/LIVE|PTU|EPTU|TECH-PREVIEW
  for p in text:gmatch("%a:[\\/][^\"\r\n<>|*?]-StarCitizen[\\/]+%u[%u%-]*") do out[#out + 1] = clean(p) end
  -- dossier de bibliothèque seul (…/Roberts Space Industries)
  for p in text:gmatch("%a:[\\/][^\"\r\n<>|*?]-Roberts Space Industries") do
    out[#out + 1] = clean(p) .. "/StarCitizen/LIVE"
  end
end

G._paths_in_text = paths_in_text

function G.detect_all()
  local found, seen = {}, {}
  local function add(path, source)
    path = clean(path)
    local key = path:lower()
    if seen[key] then return end
    local channel = path:match("[^/]+$") or "?"
    local hasLog = exists(path .. "/Game.log")
    if hasLog or dir_exists(path) then
      seen[key] = true
      found[#found + 1] = { path = path, channel = channel, hasLog = hasLog, source = source }
    end
  end
  -- 1) RSI Launcher
  local appdata = os.getenv("APPDATA")
  if appdata then
    local base = appdata .. "/rsilauncher"
    local files = { base .. "/logs/log.log", base .. "/logs/log.log.1", base .. "/logs/log.log.2", base .. "/log.log" }
    local okw, winfs = pcall(require, "src.winfs")
    if okw and winfs.available then
      for _, l in ipairs(winfs.list(base, "%.json$") or {}) do files[#files + 1] = base .. "/" .. l end
    end
    for _, f in ipairs(files) do
      local t = (function() local h = io.open(f, "rb"); if not h then return nil end; local x = h:read("*a"); h:close(); return x end)()
      if t then
        local ps = {}
        paths_in_text(t, ps)
        for _, pth in ipairs(ps) do add(pth, "RSI Launcher") end
      end
    end
  end
  -- 2) emplacements habituels, toutes lettres de lecteur
  local subs = { "/Program Files/Roberts Space Industries/StarCitizen", "/Roberts Space Industries/StarCitizen",
    "/Games/Roberts Space Industries/StarCitizen", "/Jeux/Roberts Space Industries/StarCitizen",
    "/StarCitizen", "/Star Citizen/StarCitizen", "/Program Files (x86)/Roberts Space Industries/StarCitizen" }
  for c = string.byte("C"), string.byte("Z") do
    local d = string.char(c) .. ":"
    for _, sub in ipairs(subs) do
      for _, ch in ipairs({ "LIVE", "PTU" }) do
        if exists(d .. sub .. "/" .. ch .. "/Game.log") then add(d .. sub .. "/" .. ch, "emplacement courant") end
      end
    end
  end
  -- LIVE avec Game.log d'abord
  table.sort(found, function(a, b)
    if a.hasLog ~= b.hasLog then return a.hasLog end
    if (a.channel == "LIVE") ~= (b.channel == "LIVE") then return a.channel == "LIVE" end
    return a.path < b.path
  end)
  return found
end

function G.detect()
  local all = G.detect_all()
  return all[1] and all[1].path or nil
end

-- Applique : marque les plans trouvés comme possédés ; retourne le nombre de nouveaux
function G.apply(res)
  local new = 0
  for name, e in pairs(res.found) do
    if not S.owned[name] then new = new + 1 end
    S.owned[name] = true
  end
  S.save_owned()
  return new
end

function G.starters()
  local list = {}
  for _, b in ipairs(S.crafting and S.crafting.blueprints or {}) do
    for _, pat in ipairs(G.STARTERS) do
      if b.name:match(pat) and not b.name:find("'", 1, true) and not b.name:find("\"", 1, true) then list[#list + 1] = b; break end
    end
  end
  return list
end

-- Surveillance en direct de Game.log (lecture des nouvelles lignes)
function G.watch_start(dir)
  local path = dir .. "/Game.log"
  local f = io.open(path, "rb")
  if not f then return false end
  local size = f:seek("end"); f:close()
  G.live = { path = path, pos = size, t = 0 }
  return true
end

function G.watch_stop() G.live = nil end

-- À appeler dans love.update ; retourne la liste des plans nouvellement reçus
function G.watch_tick(dt)
  local w = G.live
  if not w then return nil end
  w.t = w.t + dt
  if w.t < 3 then return nil end
  w.t = 0
  local f = io.open(w.path, "rb")
  if not f then return nil end
  local size = f:seek("end")
  if size < w.pos then w.pos = 0 end -- nouveau fichier (relance du jeu)
  if size == w.pos then f:close(); return nil end
  f:seek("set", w.pos)
  local chunk = f:read(size - w.pos); f:close()
  -- ne garder que les lignes complètes
  local last = chunk:match(".*()\n")
  if not last then return nil end
  w.pos = w.pos + last
  local res = G.new_result()
  G.scan_text(chunk:sub(1, last), res)
  local got = {}
  for name in pairs(res.found) do
    if not S.owned[name] then got[#got + 1] = name end
    S.owned[name] = true
  end
  if #got > 0 then S.save_owned() end
  return got
end

return G
