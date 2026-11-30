-- Thread de mise à jour des données (ne bloque pas l'interface)
require("love.filesystem")
local dataDir, channel, source, root, gameDir, zstdLib = ...
if source == "" then source = nil end
if root and root ~= "" then love.filesystem.setRequirePath(root .. "?.lua;" .. root .. "?/init.lua") end
local out = love.thread.getChannel("update")
local function log(msg) out:push({ "log", msg }) end
local ok, res
if gameDir and gameDir ~= "" then
  -- Fichiers du jeu installé ; en cas d'échec, repli sur scmdb.net
  ok, res = pcall(require("src.gd.game").update, gameDir, dataDir, log, zstdLib)
  if not ok then
    log("ERREUR (fichiers du jeu) : " .. tostring(res))
    log("Repli : téléchargement depuis scmdb.net…")
    ok, res = pcall(require("src.fetch").update, dataDir, channel, log, source)
  end
else
  ok, res = pcall(require("src.fetch").update, dataDir, channel, log, source)
end
-- Prix des composants en boutique (UEX) : facultatif, une erreur ne bloque pas la mise à jour
if ok then
  local okU, errU = pcall(function()
    local wanted
    local f = io.open(dataDir .. "/vaisseaux.lua", "rb")
    if f then
      local src = f:read("*a"); f:close()
      local fn = src:byte(1) ~= 27 and loadstring(src) or nil
      if fn then
        setfenv(fn, {})
        local okV, V = pcall(fn)
        if okV and type(V) == "table" and V.items then
          wanted = {}
          for _, it in pairs(V.items) do if it.guid then wanted[it.guid] = true end end
        end
      end
    end
    local src = os.getenv("SCC_UEX_DIR")
    require("src.uex").update(dataDir, log, wanted, (src and src ~= "") and src or nil)
  end)
  if not okU then log("Prix des boutiques non disponibles (UEX) : " .. tostring(errU)) end
end
if ok then out:push({ "done", res }) else out:push({ "error", tostring(res) }) end
