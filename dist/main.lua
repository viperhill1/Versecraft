-- Lanceur de la version publique (compilée sur GitHub). Identique à celui de src/publish.lua.
PUBLIC_BUILD = true
APP_ROOT = "app/"
love.filesystem.setRequirePath("app/?.lua;app/?/init.lua")
require("app")
