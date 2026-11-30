-- Synchronisation de l'inventaire, des plans possédés, de la file de craft et des configurations de vaisseaux entre ordinateurs
-- via un dossier synchronisé (Google Drive pour ordinateur, OneDrive, Dropbox…).
-- L'app lit/écrit un seul fichier : <dossier>/SCCompanion_sync.lua
local S = require("src.store")
local fetch = require("src.fetch")
local serialize = require("lib.serialize")
local L = require("lib.i18n").L

local C = { status = nil, t = 0 }
C.FILE = "SCCompanion_sync.lua"

local function device() return os.getenv("COMPUTERNAME") or os.getenv("HOSTNAME") or "cet ordinateur" end

function C.cfg()
  S.config.cloud = S.config.cloud or { dir = "", auto = false }
  return S.config.cloud
end

local function stamps()
  S.config.syncStamps = S.config.syncStamps or {}
  return S.config.syncStamps
end

-- Emplacements habituels d'un dossier Google Drive (Drive pour ordinateur)
function C.detect()
  local okw, winfs = pcall(require, "src.winfs")
  local function isdir(p)
    if okw and winfs.available then return winfs.isdir(p) end
    local f = io.open(p .. "/.", "rb"); if f then f:close(); return true end
    return false
  end
  local found = {}
  for c = string.byte("D"), string.byte("Z") do
    for _, sub in ipairs({ "Mon Drive", "My Drive", "Mon disque", "Mi unidad" }) do
      local p = string.char(c) .. ":/" .. sub
      if isdir(p) then found[#found + 1] = p .. "/SCCompanion" end
    end
  end
  local home = os.getenv("USERPROFILE")
  if home then
    for _, sub in ipairs({ "Google Drive/Mon Drive", "Google Drive/My Drive", "Google Drive", "OneDrive", "Dropbox" }) do
      local p = home:gsub("\\", "/") .. "/" .. sub
      if isdir(p) then found[#found + 1] = p .. "/SCCompanion" end
    end
  end
  return found
end

local function read_remote(dir)
  local src = fetch.readfile(dir .. "/" .. C.FILE)
  if not src then return nil end
  if src:byte(1) == 27 then return nil, "fichier de synchro illisible" end   -- texte seulement
  local fn = loadstring(src, "=" .. C.FILE)
  if not fn then return nil, "fichier de synchro illisible" end
  setfenv(fn, {})
  local ok, t = pcall(fn)
  if not ok or type(t) ~= "table" then return nil, "fichier de synchro illisible" end
  return t
end

-- Synchronise. Un seul compte Star Citizen = une seule vérité : pour les plans possédés,
-- l'inventaire et la file de craft, la version modifiée le plus récemment remplace l'autre.
-- choice : nil, "local" (garder ce PC) ou "remote" (prendre le Drive) pour la première synchro
function C.sync(choice)
  local c = C.cfg()
  local dir = (c.dir or ""):gsub("\\", "/"):gsub("/+$", "")
  if dir == "" then C.status = "Choisis d'abord le dossier de synchronisation."; return false end
  fetch.mkdir(dir)
  local remote, err = read_remote(dir)
  if err then C.status = L("ERREUR : ") .. err; return false end
  remote = remote or {}
  local st = stamps()
  local msgs = {}

  -- Première synchro de cet ordinateur : si les deux côtés ont des données différentes, demander
  if not c.last then
    local conflicts = {}
    for key, loc in pairs({ inventory = S.inv, queue = S.queue, plans = S.owned, ships = (S.shipcfg or {}).ships or {} }) do
      local r = remote[key]
      local rd = r and r.data or {}
      if key == "ships" then rd = rd.ships or {} end
      if r and next(loc) ~= nil and serialize.value(rd) ~= serialize.value(loc) then conflicts[#conflicts + 1] = key end
    end
    if #conflicts > 0 and not choice then
      C.conflict = conflicts
      C.status = "Première synchronisation : le Drive contient déjà des données différentes (plans, inventaire ou file). Choisis quelle version garder."
      return false, nil, "conflict"
    end
    for _, key in ipairs(conflicts) do
      st[key] = (choice == "local") and os.time() or 0
    end
    C.conflict = nil
  end

  S.quiet = true
  -- plans, inventaire, file : le plus récent gagne
  local function lww(key, label, getl, setl, save)
    local r = remote[key]
    local ls = st[key] or 0
    if r and (r.stamp or 0) > ls then
      setl(r.data or {})
      save()
      st[key] = r.stamp
      msgs[#msgs + 1] = label .. L(" récupéré(e) de ") .. (r.device or "l'autre ordinateur")
    end
  end
  lww("inventory", "inventaire", function() return S.inv end, function(d) S.inv = d end, S.save_inv)
  lww("queue", "file de craft", function() return S.queue end, function(d) S.queue = d end, S.save_queue)
  lww("plans", "plans possédés", function() return S.owned end, function(d) S.owned = d end, S.save_owned)
  lww("ships", "configurations de vaisseaux", function() return S.shipcfg end,
    function(d) S.shipcfg = d; d.ships = d.ships or {} end, S.save_shipcfg)
  S.quiet = false

  -- écrire l'état fusionné
  local now = os.time()
  local function block(key, data)
    local r = remote[key]
    local ls = st[key] or 0
    if r and (r.stamp or 0) >= ls then return r end -- inchangé
    -- jamais modifié ici : poussé avec une date très ancienne (n'écrase rien ailleurs)
    return { stamp = ls > 0 and ls or 1, device = device(), data = data }
  end
  local out = {
    format = 1, updated = now, device = device(),
    plans = block("plans", S.owned),
    inventory = block("inventory", S.inv),
    queue = block("queue", S.queue),
    ships = block("ships", S.shipcfg or { ships = {} }),
  }
  local ok = fetch.writefile(dir .. "/" .. C.FILE, L("-- Synchronisation SC Companion (ne pas modifier)\nreturn ") .. serialize.value(out) .. L("\n"))
  if not ok then C.status = L("ERREUR : impossible d'écrire dans ") .. dir; return false end
  c.last = now
  S.save_config()
  S.rev = S.rev + 1
  C.status = L("Synchronisé à %s.%s"):format(os.date("%H:%M", now), #msgs > 0 and (" " .. table.concat(msgs, " · ") .. ".") or " Rien de nouveau.")
  return true, msgs
end

-- Synchro automatique : au démarrage, puis toutes les 5 minutes et après chaque modification
function C.tick(dt, dirty)
  local c = C.cfg()
  if not c.auto or (c.dir or "") == "" then return nil end
  C.t = C.t + dt
  if C.conflict then return nil end
  if C.t >= 300 or (dirty and C.t >= 10) then
    C.t = 0
    local ok, msgs = C.sync()
    if ok and msgs and #msgs > 0 then return msgs end
  end
  return nil
end

return C
