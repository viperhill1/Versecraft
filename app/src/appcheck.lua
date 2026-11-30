-- Nouvelle version de l'app : au démarrage, lit la dernière Release GitHub (dans un thread)
-- et affiche un avis avec les étapes de mise à jour.
local ui = require("lib.ui")
local S = require("src.store")
local L = require("lib.i18n").L
local T = ui.theme
local fetch = require("src.fetch")

local A = {
  REPO = "viperhill1/SCCompanion",   -- GitHub redirige l'ancien nom si le dépôt est renommé (Versecraft)
  open = false,
  latest = nil,   -- { tag = "v0.57", url = "https://github.com/…/releases/tag/v0.57" }
}
A.API = "https://api.github.com/repos/" .. A.REPO .. "/releases/latest"
A.PAGE = "https://github.com/" .. A.REPO .. "/releases/latest"

-- "v0.57" / "0.57" -> { 0, 57 }
local function parts(v)
  local t = {}
  for n in tostring(v or ""):gmatch("%d+") do t[#t + 1] = tonumber(n) end
  return t
end

function A.newer(a, b)          -- a plus récente que b ?
  local x, y = parts(a), parts(b)
  for i = 1, math.max(#x, #y) do
    local p, q = x[i] or 0, y[i] or 0
    if p ~= q then return p > q end
  end
  return false
end

function A.start()
  local fake = os.getenv("SCC_NEWVER")   -- tests : simule une Release
  if fake then A.got({ tag = fake, url = A.PAGE }); return end
  if os.getenv("SCC_SHOT") or os.getenv("SCC_NOCHECK") then return end
  fetch.mkdir(S.dir .. "/_cache")   -- installation neuve : le dossier n'existe pas encore
  local dest = S.dir .. "/_cache/derniere_version.json"
  A.thread = love.thread.newThread((APP_ROOT or "") .. "src/appcheck_thread.lua")
  A.thread:start(A.API, dest, APP_ROOT or "")
end

-- vérification demandée par le joueur (⚙ Réglages) : répond toujours, même si l'app est à jour
function A.check_now()
  if A.thread then return end
  A.manual = true
  A.status, A.statusErr, A.detail = "Vérification…", false, nil
  local fake = os.getenv("SCC_NEWVER")
  if fake then A.thread = nil; A.result({ tag = fake, url = A.PAGE }); return end
  fetch.mkdir(S.dir .. "/_cache")   -- installation neuve : le dossier n'existe pas encore
  local dest = S.dir .. "/_cache/derniere_version.json"
  A.thread = love.thread.newThread((APP_ROOT or "") .. "src/appcheck_thread.lua")
  A.thread:start(A.API, dest, APP_ROOT or "")
end

function A.result(m)
  local manual = A.manual
  A.manual = nil
  if m.tag then
    if A.newer(m.tag, APP_VERSION) then
      if manual then S.config.skipVersion = nil end
      A.got(m)
      A.status = nil
    elseif manual then
      A.status = L("Tu as la dernière version (v%s).")
      A.status = A.status:format(APP_VERSION)
      A.statusErr = false
    end
  elseif manual then
    A.status = L("Impossible de vérifier : vérifie ta connexion Internet.")
    A.statusErr = true
    A.detail = m.err and tostring(m.err):sub(1, 120) or nil
  end
end

function A.got(r)
  if not r or not r.tag or not A.newer(r.tag, APP_VERSION) then return end
  -- tag « v0.57 » ou « SCCompanion-v0.57 » : on n'affiche que « v0.57 »
  local v = r.tag:match("%d+%.%d+[%.%d]*")
  if v then r.tag = "v" .. v end
  A.latest = r
  if S.config.skipVersion ~= r.tag then A.open = true end
end

function A.tick()
  if not A.thread then return end
  local m = love.thread.getChannel("appcheck"):pop()
  if m then
    A.thread = nil
    A.result(m)
  end
end

-- Lien discret dans l'en-tête quand une version plus récente existe (même si l'avis a été ignoré)
function A.badge(x, y)
  if not A.latest then return end
  local t = L("⬆ Nouvelle version ") .. A.latest.tag
  local w = ui.fonts.small:getWidth(t) + 16
  if ui.button(t, x, y, w, 20, { font = "small", color = T.ok }) then A.open = true end
end

local STEPS = {
  "Clique « Ouvrir la page de téléchargement » ci-dessous, télécharge %s et fais « Extraire tout » dans un dossier temporaire.",
  "Ferme Versecraft.",
  "Copie tous les fichiers extraits dans ton dossier actuel de l'app et choisis « Remplacer les fichiers dans la destination ».",
  "Lance Versecraft.exe : %s s'affiche en haut à gauche.",
  "Clique « METTRE À JOUR » une fois : une nouvelle version lit parfois de nouvelles informations dans le jeu.",
}

function A.draw(W, H)
  local r = A.latest
  if not r then A.open = false; return end
  local w, h = math.min(680, W - 80), 410
  local x, y = math.floor((W - w) / 2), math.floor((H - h) / 2)
  ui.rect(0, 0, W, H, { 0, 0, 0, 0.6 })
  local cy = ui.panel(x, y, w, h, "Nouvelle version disponible")
  ui.text(L("Versecraft %s est disponible (tu as la v%s)."):format(r.tag, APP_VERSION), x + 18, cy + 4, T.ok, "medium", w - 36)
  local yy = cy + 40
  for i, s in ipairs(STEPS) do
    ui.color(T.accent); love.graphics.circle("fill", x + 29, yy + 10, 11)
    ui.text(tostring(i), x + 18, yy + 1, T.bg, "bold", 22, "center")
    local txt = L(s)
    if i == 1 then txt = txt:format("Versecraft-" .. r.tag .. ".zip") elseif i == 4 then txt = txt:format(r.tag) end
    yy = yy + math.max(24, ui.wrap(txt, x + 50, yy, w - 70, T.text)) + 10
  end
  ui.rect(x + 18, yy + 2, w - 36, 52, { 1, 1, 1, 0.04 }, 4)
  ui.wrap(L("Ne supprime jamais le dossier « data » : il contient ton inventaire, ta file, tes plans, ton hangar et tes réglages (langue, dossiers). Le zip n'en contient pas, il n'est donc jamais écrasé. Par prudence, tu peux en faire une copie avant."),
    x + 28, yy + 8, w - 56, T.dim, "small")
  local by = y + h - 48
  if ui.button("Ouvrir la page de téléchargement", x + 18, by, 270, 32, { color = T.ok, font = "bold" }) then
    love.system.openURL(r.url or A.PAGE)
  end
  if ui.button("Ignorer cette version", x + w - 340, by, 180, 32, { font = "small", color = T.dim }) then
    S.config.skipVersion = r.tag; S.save_config(); A.open = false
  end
  if ui.button("Plus tard", x + w - 150, by, 132, 32) then A.open = false end
end

return A
