-- Mise à jour des données de l'app directement depuis les fichiers du jeu installé
-- (…\StarCitizen\LIVE\Data.p4k), sans passer par un site web. Le jeu est seulement lu.
local B = require("src.gd.bigfile")
local P = require("src.gd.p4k")
local Z = require("src.gd.zstd")
local DCB = require("src.gd.dcb")
local X = require("src.gd.extract")
local convert = require("src.convert")
local serialize = require("lib.serialize")
local ffi = require("ffi")
local G = {}

local function readfile(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read("*a"); f:close(); return s
end

local function writefile(path, s)
  local tmp = path .. ".tmp"
  local f = assert(io.open(tmp, "wb"))
  f:write(s); f:close()
  os.remove(path)
  return os.rename(tmp, path)
end

-- Version du jeu d'après build_manifest.id (« 4.10.200.58746 », changement 13165946)
function G.version(liveDir)
  local s = readfile(liveDir .. "/build_manifest.id") or ""
  local v = s:match('"Version"%s*:%s*"([^"]+)"')
  local ch = s:match('"RequestedP4ChangeNum"%s*:%s*"([^"]+)"')
  local br = s:match('"Branch"%s*:%s*"([^"]+)"')
  return v, ch, br
end

function G.available(liveDir)
  local f = io.open(liveDir .. "/build_manifest.id", "rb")
  if f then f:close(); return true end
  return false
end

-- liveDir : dossier LIVE (ou PTU) du jeu ; dataDir : dossier data de l'app ; libPath : libzstd.dll
function G.update(liveDir, dataDir, log, libPath)
  log = log or print
  local t0 = os.clock()
  Z.load(libPath)
  local p4k = liveDir .. "/Data.p4k"
  local v, ch, br = G.version(liveDir)
  local channel = liveDir:match("([^/\\]+)[/\\]*$") or "?"
  local ver = ("jeu %s %s (%s)"):format(channel, v or "?", ch or "?")
  log("Jeu trouvé : " .. ver)

  log("Recherche des fichiers dans l'archive du jeu (Data.p4k)…")
  local EN, FR = "data\\localization\\english\\global.ini", "data\\localization\\french_(france)\\global.ini"
  local want = { ["data\\game2.dcb"] = true, [EN] = true, [FR] = true }
  local found = P.find(p4k, want, log)
  for _, k in ipairs({ "data\\game2.dcb", EN }) do
    if not found[k] then error("Fichier introuvable dans Data.p4k : " .. k, 0) end
  end

  log("Lecture des textes du jeu (anglais et français)…")
  local function loc_of(e)
    local lp, ln = P.extract(p4k, e)
    local t = X.load_loc(ffi.string(lp, ln))
    B.free(lp)
    return t
  end
  local L = loc_of(found[EN])
  local Lfr = found[FR] and loc_of(found[FR]) or nil
  -- Mods de langue installés à côté du jeu (ex. StarStrings) : Data\Localization\<langue>\global.ini
  local function loose(lang)
    local t = readfile(liveDir .. "/Data/Localization/" .. lang .. "/global.ini")
    return t and X.load_loc(t) or nil
  end
  local Lmod = loose("english")
  if Lmod then log("Mod de langue anglais détecté (titres de mission enrichis)") end
  local frMod = loose("french_(france)")
  if frMod then
    Lfr = Lfr or {}
    for k, v in pairs(frMod) do if v ~= "" then Lfr[k] = v end end
    log("Mod de langue français détecté")
  end

  log(("Lecture de la base de données du jeu (%d Mo)…"):format(math.floor(found["data\\game2.dcb"].usize / 1048576)))
  local dp, dn = P.extract(p4k, found["data\\game2.dcb"])
  local ok, err = pcall(function()
    local d = DCB.new(dp, dn)
    log(("Base du jeu : %d enregistrements"):format(d.nRec))
    local c = X.ctx(d, L, { mod = Lmod, fr = Lfr })
    local stamp = os.date("%Y-%m-%d %H:%M")
    local header = ver .. " — extrait le " .. stamp .. " — source : fichiers du jeu"

    log("Extraction du minage…")
    local md = X.mining(c)
    local st = require("src.gd.refineries_static")
    md.refineryProfiles, md.refineries = st.profiles, st.refineries
    md.version = ver
    local mining = convert.mining(md)
    mining.fetched, mining.source = stamp, "jeu"
    assert(writefile(dataDir .. "/mining.lua", serialize.module(mining, header)))
    log(("Minage : %d minerais, %d lieux"):format(#mining.ores, #mining.locations))

    log("Extraction des plans de fabrication…")
    local cb, ci = X.crafting(c)
    cb.version = ver
    local crafting = convert.crafting(cb, ci)
    crafting.fetched, crafting.source = stamp, "jeu"
    assert(writefile(dataDir .. "/crafting.lua", serialize.module(crafting, header)))
    log(("Crafting : %d plans"):format(#crafting.blueprints))

    log("Extraction des missions qui donnent des plans…")
    local mg = X.missions(c)
    mg.version = ver
    local missions = convert.missions(mg)
    missions.fetched, missions.source = stamp, "jeu"
    assert(writefile(dataDir .. "/missions.lua", serialize.module(missions, header)))
    local n = 0
    for _ in pairs(missions.sources) do n = n + 1 end
    log(("%d missions donnent des plans (%d plans couverts)."):format(#missions.missions, n))

    -- Vaisseaux et composants (configurateur) : une erreur ici ne bloque pas le reste
    log("Extraction des vaisseaux et des composants…")
    local okS, errS = pcall(function()
      local sh, n = require("src.gd.ships").extract(c, log)
      sh.version, sh.fetched, sh.source = ver, stamp, "jeu"
      assert(writefile(dataDir .. "/vaisseaux.lua", serialize.module(sh, header)))
      log(("Vaisseaux : %d vaisseaux et véhicules, %d composants"):format(#sh.ships, n))
    end)
    if not okS then log("ERREUR (vaisseaux) : " .. tostring(errS)) end

    -- Noms français des textes du jeu affichés par l'app (anglais -> français)
    local fr, nf = {}, 0
    for en, f in pairs(c.fr) do
      fr[en] = f
      local be, bf = convert.base(en), convert.base(f)
      if be ~= en and bf and bf ~= be and not fr[be] then fr[be] = bf end
    end
    for _ in pairs(fr) do nf = nf + 1 end
    assert(writefile(dataDir .. "/noms_fr.lua", serialize.module({ names = fr, version = ver },
      "Noms français officiels du jeu (anglais -> français) — " .. ver)))
    log(("Noms français : %d textes"):format(nf))
  end)
  B.free(dp)
  collectgarbage()
  if not ok then error(err, 0) end
  log(("Terminé en %.0f s."):format(os.clock() - t0))
  return ver
end

return G
