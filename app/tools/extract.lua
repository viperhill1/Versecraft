-- Extraction en ligne de commande (sans l'app) :
--   lua tools/extract.lua [live|ptu] [dossier_data] [source]
-- source = URL de base (défaut https://scmdb.net/data/) ou dossier local de .json
local here = (arg and arg[0] or ""):match("^(.*)[/\\]tools[/\\]") or "."
package.path = here .. "/?.lua;" .. package.path

local fetch = require("src.fetch")
local channel = arg[1] or "live"
local dataDir = arg[2] or (here .. "/../data")
local source = arg[3]

local ok, err = pcall(fetch.update, dataDir, channel, print, source)
if not ok then
  io.stderr:write("ERREUR : " .. tostring(err) .. "\n")
  os.exit(1)
end
