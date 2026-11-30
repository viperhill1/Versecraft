-- Téléchargement des données SCMDB (via curl) et écriture des fichiers Lua
-- Utilisé par le thread de l'app et par tools/extract.lua
local json = require("lib.json")
local convert = require("src.convert")
local serialize = require("lib.serialize")

local F = {}
F.BASE = "https://scmdb.net/data/"

local IS_WIN = package.config:sub(1, 1) == "\\"

local function q(s) return '"' .. s .. '"' end

local function readfile(path)
  local f, e = io.open(path, "rb")
  if not f then return nil, e end
  local s = f:read("*a")
  f:close()
  return s
end
F.readfile = readfile

local function writefile(path, s)
  local f, e = io.open(path, "wb")
  if not f then return nil, e end
  f:write(s)
  f:close()
  return true
end
F.writefile = writefile

function F.mkdir(path)
  -- dans le fil principal : appel Win32 direct (lancer cmd.exe prenait plusieurs secondes au démarrage)
  if IS_WIN and love and love.system then
    local ok, winfs = pcall(require, "src.winfs")
    if ok and winfs.available and winfs.mkdir(path) then return end
  end
  if IS_WIN then
    os.execute('mkdir ' .. q(path:gsub("/", "\\")) .. ' 2>nul')
  else
    os.execute('mkdir -p ' .. q(path))
  end
end

-- source: URL de base (http...) ou dossier local contenant les .json (tests/hors-ligne)
local function get(source, name, dest)
  if not source:match("^https?://") then
    local s, e = readfile(source .. "/" .. name)
    if not s then error("Fichier introuvable : " .. source .. "/" .. name .. " (" .. tostring(e) .. ")", 0) end
    return s
  end
  local cmd = (IS_WIN and "curl.exe" or "curl") .. " -sSL --fail --retry 2 -A SC-Companion -o "
    .. q(dest) .. " " .. q(source .. name)
  local ok = os.execute(cmd)
  if ok ~= true and ok ~= 0 then error("Échec du téléchargement de " .. name .. " (curl)", 0) end
  local s = readfile(dest)
  if not s or #s == 0 then error("Fichier vide : " .. name, 0) end
  return s
end

-- channel: "live" ou "ptu"
function F.update(dataDir, channel, log, source)
  log = log or print
  source = source or F.BASE
  channel = channel or "live"
  local cache = dataDir .. "/_cache"
  F.mkdir(dataDir); F.mkdir(cache)

  log("Lecture de la liste des versions…")
  local versions = json.decode(get(source, "versions.json", cache .. "/versions.json"))
  local ver, mergedFile
  for _, v in ipairs(versions or {}) do
    if v.version and v.version:find(channel, 1, true) then ver = v.version; mergedFile = v.file; break end
  end
  if not ver then error("Aucune version '" .. channel .. "' trouvée sur SCMDB", 0) end
  log("Version trouvée : " .. ver)

  local stamp = os.date("%Y-%m-%d %H:%M")
  local header = "SCMDB " .. ver .. " — extrait le " .. stamp .. " — source scmdb.net"

  log("Téléchargement des données de minage…")
  local md = json.decode(get(source, "mining_data-" .. ver .. ".json", cache .. "/mining_data.json"))
  log("Conversion minage…")
  local mining = convert.mining(md)
  md = nil
  mining.fetched = stamp
  assert(writefile(dataDir .. "/mining.lua", serialize.module(mining, header)))

  log("Téléchargement des plans de fabrication…")
  local cb = json.decode(get(source, "crafting_blueprints-" .. ver .. ".json", cache .. "/crafting_blueprints.json"))
  log("Téléchargement des caractéristiques des objets…")
  local okItems, ci = pcall(function()
    return json.decode(get(source, "crafting_items-" .. ver .. ".json", cache .. "/crafting_items.json"))
  end)
  if not okItems then log("(objets indisponibles : " .. tostring(ci) .. ")"); ci = nil end
  log("Conversion crafting…")
  local crafting = convert.crafting(cb, ci)
  cb, ci = nil, nil
  crafting.fetched = stamp
  assert(writefile(dataDir .. "/crafting.lua", serialize.module(crafting, header)))

  log("Téléchargement des missions (sources des plans)…")
  local okM, mg = pcall(function()
    return json.decode(get(source, mergedFile or ("merged-" .. ver .. ".json"), cache .. "/merged.json"))
  end)
  if okM and mg then
    log("Conversion des missions…")
    local missions = convert.missions(mg)
    mg = nil
    missions.fetched = stamp
    assert(writefile(dataDir .. "/missions.lua", serialize.module(missions, header)))
    local n = 0
    for _ in pairs(missions.sources) do n = n + 1 end
    log(("%d missions donnent des plans (%d plans couverts)."):format(#missions.missions, n))
  else
    log("(missions indisponibles : " .. tostring(mg) .. ")")
  end

  log(("Terminé : %d minerais, %d lieux, %d raffineries, %d plans."):format(
    #mining.ores, #mining.locations, #mining.refineries, #crafting.blueprints))
  return ver
end

return F
