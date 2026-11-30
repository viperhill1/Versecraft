-- SC Companion — LANCEUR (compilé dans l'exe, ne change presque jamais)
-- Charge le code de l'app depuis le dossier app/ situé à côté de l'exécutable.
-- Pour mettre l'app à jour : remplacer le dossier app/, puis Ctrl+R dans l'app.
LAUNCHER_VERSION = 1

local root
if love.filesystem.isFused() then
  local base = love.filesystem.getSourceBaseDirectory()
  if love.filesystem.mount(base, "ext") and love.filesystem.getInfo("ext/app/app.lua") then
    root = "ext/app/"
  end
elseif love.filesystem.getInfo("app/app.lua") then
  root = "app/"
end

if not root then
  function love.draw()
    love.graphics.clear(0.04, 0.06, 0.09)
    love.graphics.setColor(0.95, 0.4, 0.4)
    love.graphics.printf("Dossier app/ introuvable.\n\nIl doit être placé à côté de SCCompanion.exe et contenir app.lua.",
      40, 60, love.graphics.getWidth() - 80)
  end
  return
end

APP_ROOT = root
love.filesystem.setRequirePath(root .. "?.lua;" .. root .. "?/init.lua")
require("app")
