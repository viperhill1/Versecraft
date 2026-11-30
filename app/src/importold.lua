-- Reprendre les données d'une ancienne installation (zip de SC Companion ou de Versecraft) :
-- inventaire, file, plans, hangar, réglages… On copie les fichiers du dossier « data » choisi.
local ui = require("lib.ui")
local T = ui.theme
local S = require("src.store")
local L = require("lib.i18n").L

local M = { ask = false }

local function copy(src, dst)
  local f = io.open(src, "rb")
  if not f then return false end
  local d = f:read("*a"); f:close()
  local o = io.open(dst, "wb")
  if not o then return false end
  o:write(d); o:close()
  return true
end

-- retourne (nombre de fichiers copiés) ou (nil, message)
function M.run()
  local ok, W = pcall(require, "src.winfs")
  if not (ok and W.available) then return nil, L("Disponible seulement sous Windows.") end
  local path = W.pick_folder(L("Choisis le dossier de ton ancienne version (celui où se trouvait SCCompanion.exe ou Versecraft.exe)"))
  if not path then return nil end
  path = path:gsub("\\", "/"):gsub("/$", "")
  local src
  if W.isdir(path .. "/data") and io.open(path .. "/data/config.lua", "rb") then src = path .. "/data"
  elseif io.open(path .. "/config.lua", "rb") then src = path end
  if not src then return nil, L("Aucune donnée de l'app dans ce dossier (il doit contenir un dossier « data »).") end
  if src:lower() == S.dir:lower():gsub("\\", "/") then return nil, L("C'est déjà le dossier de cette installation.") end
  local n = 0
  for _, name in ipairs(W.list(src) or {}) do
    if name ~= ".ecriture_test" and name ~= "_demarrage.txt" then
      if copy(src .. "/" .. name, S.dir .. "/" .. name) then n = n + 1 end
    end
  end
  return n
end

-- fenêtre de premier lancement : « Tu avais déjà l'app ? »
function M.draw(w, h)
  if not M.ask then return end
  ui.state.blocked = false
  love.graphics.setColor(0, 0, 0, 0.6)
  love.graphics.rectangle("fill", 0, 0, w, h)
  local mw, mh = 560, 230
  local x, y = math.floor((w - mw) / 2), math.floor((h - mh) / 2)
  ui.rect(x, y, mw, mh, T.panel, 8)
  ui.outline(x, y, mw, mh, T.accent, 8)
  ui.text("Bienvenue dans Versecraft", x + 20, y + 16, T.accent, "bold")
  ui.wrap(ui.tr("Tu avais déjà l'app (SC Companion ou Versecraft en zip) ? Reprends ton inventaire, ta file de craft, tes plans et ton hangar."),
    x + 20, y + 50, mw - 40, T.text, "normal")
  if M.msg then ui.wrap(M.msg, x + 20, y + 122, mw - 40, T.warn, "small") end
  if ui.button("Reprendre mes données…", x + 20, y + mh - 54, 250, 34, { color = T.accent, font = "bold" }) then
    local n, err = M.run()
    if n then
      M.ask = false
      love.event.quit("restart")
    elseif err then
      M.msg = err
    end
  end
  if ui.button("Non, je commence", x + mw - 200, y + mh - 54, 180, 34) then
    M.ask = false
    if M.after then M.after() end
  end
  ui.state.blocked = true
end

return M
