-- Mesure du démarrage (écrite dans data/_demarrage.txt) : sert à trouver ce qui ralentit l'ouverture
BOOT = { clock0 = os.clock(), t0 = love.timer.getTime(), marks = {} }
function BOOT.mark(name) BOOT.marks[#BOOT.marks + 1] = { name, love.timer.getTime() } end
local utf8 = require("utf8")
-- Versecraft — app compagnon Star Citizen (minage, raffinage, crafting)
-- Données : fichiers du jeu installé (Data.p4k), sinon scmdb.net ; converties en fichiers Lua dans data/
local ui = require("lib.ui")
local S = require("src.store")
S.locate()            -- langue choisie connue avant de charger les écrans
local T = ui.theme

-- Ordre d'importance : le crafting d'abord, le reste en soutien
local screens = {
  { id = "craft", label = "Crafting", mod = require("src.screens.crafting"), needs = "crafting" },
  { id = "queue", label = "File de craft", mod = require("src.screens.queue"), needs = "crafting" },
  { id = "basket", label = "Panier", mod = require("src.screens.basket"), needs = "ships" },
  { id = "route", label = "Route de minage", mod = require("src.screens.route"), needs = "mining" },
  { id = "inv", label = "Inventaire", mod = require("src.screens.inventory") },
  { id = "ships", label = "Vaisseaux", mod = require("src.screens.ships"), needs = "ships" },
  { id = "missions", label = "Missions", mod = require("src.screens.missions"), needs = "missions" },
  { id = "ores", label = "Minerais", mod = require("src.screens.ores"), needs = "mining", support = true },
  { id = "locs", label = "Lieux", mod = require("src.screens.locations"), needs = "mining", support = true },
  { id = "refs", label = "Raffineries", mod = require("src.screens.refineries"), needs = "mining", support = true },
  { id = "scan", label = "Scanner", mod = require("src.screens.scanner"), needs = "mining", support = true },
}
local Sync = require("src.screens.sync")
local Glog = require("src.gamelog")
local OCR = require("src.ocr")
local Help = require("src.screens.help")
local Cloud = require("src.screens.cloud")
local Settings = require("src.screens.settings")
local AppCheck = require("src.appcheck")
local ImportOld = require("src.importold")
BOOT.mark("chargement du code")
local ScanLive = require("src.scanlive")
local Ships = require("src.screens.ships")
local Cl = require("src.cloudsync")
local L = require("lib.i18n").L
local byId = {}
for _, sc in ipairs(screens) do byId[sc.id] = sc end

APP_VERSION = "0.60"
local app = { tab = "craft", toastMsg = nil, toastT = 0, updating = false, log = {} }

function app.tab_index()
  for i, s in ipairs(screens) do if s.id == app.tab then return i end end
end

function app.toast(msg) app.toastMsg = msg; app.toastT = 4 end
function app.goto_ore(name) byId.ores.mod.select(name); app.tab = "ores" end
function app.open_sync() Sync.show() end
function app.search_bp(q)
  local C = byId.craft.mod
  C.node = S.tree; C.q = q; C.only = "all"; C.sel = nil; app.tab = "craft"
end
function app.open_cloud() Cloud.show() end
DONATE_URL = "https://buymeacoffee.com/viperhill"
function app.donate()
  love.system.openURL(DONATE_URL)
  app.toast(L("Merci ! La page de don s'ouvre dans ton navigateur."))
end
function app.open_help(sec) Sync.open = false; Help.show(sec) end
function app.goto_loc(name)
  for _, l in ipairs((S.mining or {}).locations or {}) do
    if l.name == name then byId.locs.mod.sel = l; app.tab = "locs"; return end
  end
end
function app.goto_bp(name) byId.craft.mod.select(name); app.tab = "craft" end
-- q (facultatif) : qualité visée par emplacement de la recette { [n°] = qualité }
local function same_q(a, b)
  a, b = a or {}, b or {}
  for k, v in pairs(a) do if b[k] ~= v then return false end end
  for k, v in pairs(b) do if a[k] ~= v then return false end end
  return true
end
function app.queue_add(name, n, q, grp)
  if q and next(q) == nil then q = nil end
  for _, e in ipairs(S.queue) do
    if e.name == name and not e.buy and e.grp == grp and same_q(e.q, q) then e.n = e.n + n; S.save_queue(); app.toast(L("File : ") .. e.n .. L(" × ") .. name); return end
  end
  local qc
  if q then qc = {}; for k, v in pairs(q) do qc[k] = v end end
  S.queue[#S.queue + 1] = { name = name, n = n, q = qc, grp = grp }
  S.save_queue()
  app.toast(L("Ajouté à la file : ") .. n .. L(" × ") .. name)
end

-- Dossier du jeu (LIVE ou PTU) pour la mise à jour : celui de la synchro Game.log, sinon détection
function app.game_dir(channel)
  local GD = require("src.gd.game")
  local base = S.config.gamelog and S.config.gamelog.path
  if not base or base == "" then
    local okd, d = pcall(require("src.gamelog").detect)
    base = okd and d or nil
    if base then S.config.gamelog = S.config.gamelog or {}; S.config.gamelog.path = base; S.save_config() end
  end
  if not base then return nil end
  local dir = base:gsub("[/\\]+$", ""):gsub("[^/\\]+$", channel:upper())
  if GD.available(dir) then return dir end
  return nil
end

function app.start_update()
  if app.updating then return end
  app.updating = true
  love.thread.getChannel("update"):clear()
  local ch = S.config.channel
  local gameDir = (S.config.dataSource ~= "scmdb") and app.game_dir(ch) or nil
  -- version publique : libzstd.dll à côté de l'exe ; développement : dans app/bin
  local lib = (love.filesystem.getSourceBaseDirectory() or ".") .. (PUBLIC_BUILD and "/libzstd.dll" or "/app/bin/libzstd.dll")
  if os.getenv("SCC_ZSTD") then lib = os.getenv("SCC_ZSTD") end
  if gameDir then
    app.log = { L("Mise à jour (") .. ch:upper() .. L(") depuis les fichiers du jeu : ") .. gameDir }
  else
    app.log = { L("Mise à jour (") .. ch:upper() .. L(") depuis scmdb.net…") }
    if S.config.dataSource ~= "scmdb" then
      app.log[2] = L("(jeu ") .. ch:upper() .. L(" introuvable sur ce PC : données prises sur scmdb.net)")
    end
  end
  app.thread = love.thread.newThread((APP_ROOT or "") .. "src/update_thread.lua")
  app.thread:start(S.dir, ch, os.getenv("SCC_SOURCE") or "", APP_ROOT or "", gameDir or "", lib)
end

local function poll_update()
  if not app.updating then return end
  local ch = love.thread.getChannel("update")
  while true do
    local m = ch:pop()
    if not m then break end
    if m[1] == "log" then app.log[#app.log + 1] = m[2]
    elseif m[1] == "done" then
      app.updating = false
      S.reload()
      if S.config.names == "fr" then ui.i18n.load_names(S.dir) end
      app.toast(L("Données à jour : ") .. m[2])
    elseif m[1] == "error" then
      app.updating = false
      app.log[#app.log + 1] = L("ERREUR : ") .. m[2]
      app.toast("Échec de la mise à jour — voir le journal")
    end
  end
  local e = app.thread and app.thread:getError()
  if e then app.updating = false; app.log[#app.log + 1] = L("ERREUR : ") .. e end
end

-- Capture d'écran automatique pour les tests : SCC_SHOT=fichier.png SCC_TAB=craft
local shot = { path = os.getenv("SCC_SHOT"), frames = 0 }

function love.load(largs)
  love.keyboard.setKeyRepeat(true)
  -- icône de la fenêtre et de la barre des tâches (remplace le cœur de LÖVE)
  pcall(function() love.window.setIcon(love.image.newImageData((APP_ROOT or "") .. "assets/icon.png")) end)
  pcall(love.window.setTitle, "Versecraft — Star Citizen crafting & mining")
  BOOT.mark("début")
  ui.load(); BOOT.mark("polices et interface")
  S.init(); BOOT.mark("données (total)")
  -- « Publier.bat » (SCCompanion.exe --publier, lanceur de dev) : prépare la version publique verrouillée dans Publication/
  local publish = os.getenv("SCC_PUBLIER") ~= nil
  for _, a in ipairs(largs or arg or {}) do if a == "--publier" then publish = true end end
  if publish and not PUBLIC_BUILD then
    app.log = { "Préparation de la version publique (dossier Publication)…" }
    local ok, res, err = pcall(function() return require("src.publish").run(function(m) app.log[#app.log + 1] = m end) end)
    if not ok then app.log[#app.log + 1] = "ERREUR : " .. tostring(res)
    elseif not res then app.log[#app.log + 1] = "ERREUR : " .. tostring(err) end
  end
  if os.getenv("SCC_TAB") then app.tab = os.getenv("SCC_TAB") end
  if os.getenv("SCC_SCAN_TEXT") then   -- tests du scanner
    local c = ScanLive.cfg(); c.loc = os.getenv("SCC_SCAN_LOC"); c.x, c.y, c.w, c.h = 800, 500, 160, 40
    if os.getenv("SCC_SCAN_ROUTE") then
      S.config.route = { extra = { os.getenv("SCC_SCAN_ROUTE") }, excluded = {}, methods = { ship = true, roc = true, fps = true }, systems = {}, thr = 0.01 }
      S.craft_queue = function() return {} end
    end
    ScanLive.ingest(os.getenv("SCC_SCAN_TEXT"))
  end
  if os.getenv("SCC_SCAN_SNAP") then
    ScanLive.snapImg = ScanLive.load_image(os.getenv("SCC_SCAN_SNAP")); ScanLive.selecting = true
    ScanLive.snapBounds = { x = 0, y = 0, w = 1360, h = 820 }
  end
  if os.getenv("SCC_SELECT_ORE") then byId.ores.mod.select(os.getenv("SCC_SELECT_ORE")) end
  if os.getenv("SCC_SELECT_BP") then byId.craft.mod.select(os.getenv("SCC_SELECT_BP")) end
  if os.getenv("SCC_SELECT_SHIP") and byId.ships then byId.ships.mod.select(os.getenv("SCC_SELECT_SHIP")) end
  if os.getenv("SCC_SELECT_LOC") and S.mining then
    for _, l in ipairs(S.mining.locations) do if l.name == os.getenv("SCC_SELECT_LOC") then byId.locs.mod.sel = l end end
  end
  if os.getenv("SCC_CLIP") then love.system.setClipboardText(os.getenv("SCC_CLIP")) end
  if os.getenv("SCC_SEARCH") then app.search_bp(os.getenv("SCC_SEARCH")) end
  if os.getenv("SCC_VIEW") then byId.craft.mod.view = os.getenv("SCC_VIEW") end
  if os.getenv("SCC_AUTOUPDATE") then app.start_update() end
  local gl = S.config.gamelog
  if gl and gl.watch and gl.path then Glog.watch_start(gl.path) end
  if os.getenv("SCC_SYNC") then Sync.show()
    if os.getenv("SCC_SYNC_SCAN") then Sync.path = os.getenv("SCC_SYNC_SCAN"); Sync.scan_live() end
  end
  OCR.init()
  require("src.jobs").load(); BOOT.mark("raffinages")
  local function welcome()
    if not S.config.helpSeen and not os.getenv("SCC_SHOT") then
      S.config.helpSeen = true; S.save_config(); Help.show(1)
    end
  end
  -- premier lancement d'une nouvelle installation : proposer de reprendre les données d'une ancienne version (zip)
  if (S.firstRun and love.filesystem.isFused() and not os.getenv("SCC_SHOT")) or os.getenv("SCC_IMPORT") then
    ImportOld.ask = true
    ImportOld.after = welcome
  else
    welcome()
  end
  if Cl.cfg().auto and (Cl.cfg().dir or "") ~= "" then
    local ok, _, why = Cl.sync()
    if ok then app.toast(Cl.status) elseif why == "conflict" then Cloud.show() end
  end
  BOOT.mark("synchronisation cloud")
  if os.getenv("SCC_CLOUD") then Cloud.show() end
  if os.getenv("SCC_SETTINGS") then Settings.show() end
  if os.getenv("SCC_SHIP") then Ships.select(os.getenv("SCC_SHIP")) end
  if os.getenv("SCC_SHIP_PICK") then Ships.test_pick = os.getenv("SCC_SHIP_PICK") end
  if os.getenv("SCC_HELP") then Help.show(tonumber(os.getenv("SCC_HELP"))) end
  if os.getenv("SCC_OCRTEST") then OCR.pos = 0; OCR.dir = "C:/test" end
  pcall(AppCheck.start)   -- nouvelle version de l'app sur GitHub ?
  BOOT.mark("vérification de version")
end

-- après les premières images : écrire le détail du démarrage
local function boot_report()
  local out = { ("Versecraft v%s — démarrage du %s"):format(APP_VERSION, os.date("%Y-%m-%d %H:%M:%S")),
    ("Avant le code de l'app (lancement, fenêtre) : %.2f s"):format(BOOT.clock0) }
  local prev = BOOT.t0
  for _, m in ipairs(BOOT.marks) do
    out[#out + 1] = ("%-28s %6.3f s"):format(m[1], m[2] - prev); prev = m[2]
  end
  for _, f in ipairs(S.bootLoads or {}) do out[#out + 1] = ("  fichier %-22s %6.3f s  (%d Ko)"):format(f[1], f[2], math.floor(f[3] / 1024)) end
  out[#out + 1] = ("Total jusqu'à l'affichage : %.2f s"):format(BOOT.clock0 + (prev - BOOT.t0))
  pcall(function()
    local fh = io.open(S.dir .. "/_demarrage.txt", "w")
    if fh then fh:write(table.concat(out, "\n"), "\n"); fh:close() end
  end)
end

function love.update(dt)
  ui.begin_frame(dt)
  poll_update()
  AppCheck.tick()
  if app.toastT > 0 then app.toastT = app.toastT - dt end
  ScanLive.tick(dt)
  local caps = OCR.tick(dt)
  if caps and #caps > 0 then
    local r = caps[#caps]
    if r.toast then app.toast(r.toast) else app.toast(L("Capture lue : ") .. r.mat .. " · " .. (r.qty and ui.fmt(r.qty, 3) or "?") .. L(" SCU · Q")
      .. (r.q and tostring(r.q) or "?") .. L("  (onglet Inventaire pour valider)")) end
  end
  local cl = Cl.cfg()
  local dirty = false
  for _, t in pairs(S.config.syncStamps or {}) do if t > (cl.last or 0) then dirty = true end end
  local cm = Cl.tick(dt, dirty)
  if cm then app.toast(L("Synchro : ") .. table.concat(cm, " · ")) end
  if Sync.job then Sync.poll() end   -- lecture des journaux en arrière-plan
  local got = Glog.watch_tick(dt)
  if got and #got > 0 then app.toast(L("Plan reçu en jeu : ") .. table.concat(got, ", ") .. "  ✓") end
end

local function emblem(cx, cy, r)
  local lg = love.graphics
  local function hex(rad)
    local p = {}
    for i = 0, 5 do
      local a = math.pi / 6 + i * math.pi / 3
      p[#p + 1] = cx + math.cos(a) * rad; p[#p + 1] = cy + math.sin(a) * rad
    end
    return p
  end
  ui.color(T.accent, 0.15); lg.polygon("fill", hex(r))
  ui.color(T.accent); lg.setLineWidth(2); lg.polygon("line", hex(r)); lg.setLineWidth(1)
  ui.color(T.accent); lg.polygon("fill", hex(r * 0.38))
  ui.color(T.accent2); lg.line(cx - r * 0.75, cy + r * 0.62, cx + r * 0.75, cy - r * 0.62)
end

local function spaced(text, x, y, font, color, gap)
  love.graphics.setFont(ui.fonts[font]); ui.color(color)
  for _, cp in utf8.codes(text) do
    local ch = utf8.char(cp)
    love.graphics.print(ch, x, y)
    x = x + ui.fonts[font]:getWidth(ch) + gap
  end
  love.graphics.setFont(ui.fonts.normal)
  return x
end

local function draw_header(w)
  ui.rect(0, 0, w, 60, T.panel)
  -- liseré bas : ambre segmenté
  ui.rect(0, 59, w, 1, T.line)
  ui.rect(0, 58, 240, 2, T.accent)
  ui.rect(246, 58, 12, 2, T.accent)
  ui.rect(262, 58, 4, 2, T.accent)
  emblem(32, 30, 20)
  spaced("VERSECRAFT", 62, 6, "title", T.text, 3)
  ui.text(L("STAR CITIZEN · MINAGE & CRAFT · v") .. APP_VERSION, 63, 38, T.accent, "small")
  AppCheck.badge(63 + ui.fonts.small:getWidth(ui.tr(L("STAR CITIZEN · MINAGE & CRAFT · v") .. APP_VERSION)) + 10, 36)
  -- droite d'abord : canal, mise à jour, ⚙ ☁ ?  (largeur fixe)
  local rx = w - 16
  local label = app.updating and "Mise à jour…" or "Mettre à jour"
  local ulab = ui.upper(label)
  local uw = math.max(128, ui.fonts.bold:getWidth(ulab) + 24)
  rx = rx - uw
  if ui.button(ulab, rx, 14, uw, 32, { disabled = app.updating, color = T.accent, font = "bold" }) then app.start_update() end
  rx = rx - 90
  local ch = ui.cycle(rx, 14, 84, 32, { { "live", "LIVE" }, { "ptu", "PTU" } }, S.config.channel)
  if ch ~= S.config.channel then S.config.channel = ch; S.save_config() end
  if ui.button("?", rx - 36, 14, 32, 32, { font = "bold", color = T.accent2 }) then Help.show() end
  local cc = Cl.cfg()
  if ui.button("☁", rx - 72, 14, 32, 32, { font = "bold", color = (cc.auto and (cc.dir or "") ~= "") and T.ok or T.text }) then Cloud.show() end
  if ui.button("⚙", rx - 108, 14, 32, 32, { font = "bold", color = T.text }) then Settings.show() end
  local limit = rx - 116

  -- onglets : marges réduites (puis petite police) si la fenêtre est étroite ou la langue plus longue
  local x0 = 330
  local labs = {}
  for i, s in ipairs(screens) do labs[i] = ui.upper(s.label) end
  local mainFont, pad = "bold", 20
  local function total(mf, p)
    local t = 14
    for i, s in ipairs(screens) do
      local f = s.support and "small" or mf
      t = t + ui.fonts[f]:getWidth(labs[i]) + (s.support and math.min(16, p) or p) + 4
    end
    return t
  end
  while pad > 8 and x0 + total(mainFont, pad) > limit do pad = pad - 2 end
  if x0 + total(mainFont, pad) > limit then mainFont = "small" end
  local x = x0
  local sep = false
  for i, s in ipairs(screens) do
    if s.support and not sep then
      sep = true
      ui.color(T.line); love.graphics.line(x + 6, 18, x + 6, 42)
      x = x + 14
    end
    local lab = labs[i]
    local f = s.support and "small" or mainFont
    local bw = ui.fonts[f]:getWidth(lab) + (s.support and math.min(16, pad) or pad)
    local active = app.tab == s.id
    if ui.button(lab, x, s.support and 18 or 14, bw, s.support and 26 or 32,
        { active = active, font = f, color = (s.support and not active) and T.dim or nil }) then app.tab = s.id end
    x = x + bw + 4
  end
end

local function draw_status(w, h)
  ui.rect(0, h - 26, w, 26, T.panel)
  ui.rect(0, h - 26, w, 1, T.line)
  local m, c = S.mining, S.crafting
  local info
  if m or c then
    local src = (m or c).source == "jeu" and "Données du " or "Données SCMDB "
    info = L("%s%s  ·  extraites le %s  ·  %d minerais · %d plans  ·  %s"):format(
      src, (m or c).version or "?", (m or c).fetched or "?", m and #m.ores or 0, c and #c.blueprints or 0, S.dir)
  else
    info = L("Aucune donnée — clique « Mettre à jour » pour lire les fichiers du jeu  ·  ") .. S.dir
  end
  -- don (Buy Me a Coffee) : bouton discret à droite de la barre d'état
  local dlab = ui.tr("Soutenir le projet")
  local dw = ui.fonts.bold:getWidth(dlab) + 50
  if ui.button("", w - dw - 8, h - 26, dw, 25, { color = T.accent }) then app.donate() end
  ui.coffee(w - dw + 2, h - 25, 22, T.accent)
  ui.text(dlab, w - dw + 32, h - 23, T.accent, "bold")
  local by = ui.tr("Codé et entretenu par Viperhill")
  local bw = ui.fonts.small:getWidth(by)
  ui.text(by, w - dw - 20 - bw, h - 21, T.accent, "small")
  ui.text(info, 12, h - 21, T.dim, "small", w - dw - bw - 48)
  if app.toastMsg and app.toastT > 0 then
    local f = ui.fonts.normal
    local tw = f:getWidth(app.toastMsg) + 32
    local a = math.min(1, app.toastT)
    ui.rect(w / 2 - tw / 2, h - 74, tw, 36, { T.sel[1], T.sel[2], T.sel[3], a }, 6)
    ui.text(app.toastMsg, w / 2 - tw / 2 + 16, h - 65, { T.text[1], T.text[2], T.text[3], a })
  end
end

local function draw_welcome(x, y, w, h)
  local cy = ui.panel(x, y, w, h, "Bienvenue")
  ui.text("Aucune donnée de jeu n'est encore chargée.", x + 24, cy + 10, T.text, "medium")
  ui.wrap(L("L'app lit les données directement dans les fichiers de Star Citizen installé sur ce PC (minerais, lieux, ")
    .. L("plans de fabrication, missions) — le jeu est seulement lu, jamais modifié. Si le jeu n'est pas sur ce PC, ")
    .. L("elle les télécharge sur scmdb.net (Internet requis). Choisis LIVE ou PTU en haut à droite, puis lance la ")
    .. L("mise à jour. Besoin d'aide ? Bouton « ? » en haut, ou F1."), x + 24, cy + 40, math.min(760, w - 48), T.dim)
  if ui.button(L("Charger les données ") .. S.config.channel:upper(), x + 24, cy + 130, 300, 40,
      { disabled = app.updating, color = T.accent, font = "bold" }) then app.start_update() end
end

local function draw_log(x, y, w, h)
  local cy = ui.panel(x, y, w, h, "Journal de mise à jour")
  for i, l in ipairs(app.log) do
    ui.text(l, x + 16, cy + (i - 1) * 20, l:find("^ERREUR") and T.bad or T.text, nil, w - 32)
  end
  if not app.updating and ui.button("Fermer", x + w - 100, y + h - 40, 84, 28) then app.log = {} end
end

function love.draw()
  if BOOT.frames then BOOT.frames = BOOT.frames + 1 else BOOT.frames = 1 end
  if BOOT.frames == 2 then BOOT.mark("première image"); boot_report() end
  local w, h = love.graphics.getDimensions()
  ui.background(w, h)
  local shipOverlay = Ships.picker ~= nil and (app.tab == "ships" or (Ships.picker.mode == "qcart" and app.tab == "queue"))
  ui.state.blocked = Sync.open or Help.open or Cloud.open or Settings.open or shipOverlay or AppCheck.open or ImportOld.ask
  draw_header(w)
  local x, y, cw, ch = 12, 72, w - 24, h - 72 - 38
  local cur
  for _, s in ipairs(screens) do if s.id == app.tab then cur = s end end
  if #app.log > 0 then
    draw_log(x, y, cw, ch)
  elseif cur.needs and not S[cur.needs] then
    draw_welcome(x, y, cw, ch)
  else
    cur.mod.draw(x, y, cw, ch, app)
  end
  draw_status(w, h)
  ui.state.blocked = false
  ui.draw_overlays()
  if Sync.open then Sync.draw(w, h, app) end
  if Cloud.open then Cloud.draw(w, h, app) end
  if Help.open then Help.draw(w, h, app) end
  if shipOverlay and not (Sync.open or Help.open or Cloud.open or Settings.open) then
    Ships.draw_picker(w, h, app)
    ui.draw_overlays()          -- listes déroulantes ouvertes dans la fenêtre (panier) : par-dessus
  end
  if Settings.open then Settings.draw(w, h, app) end
  if AppCheck.open and not (Sync.open or Help.open or Cloud.open or Settings.open or ImportOld.ask) then AppCheck.draw(w, h) end
  ImportOld.draw(w, h)
  ui.end_frame()
  if ui.i18n.miss and love.timer.getTime() % 2 < 0.05 then ui.i18n.dump_missing() end

  if shot.path then
    shot.frames = shot.frames + 1
    if shot.frames == 8 then
      love.graphics.captureScreenshot(function(img)
        local fd = img:encode("png")
        local f = io.open(shot.path, "wb"); f:write(fd:getString()); f:close()
        love.event.quit()
      end)
    end
  end
end

-- Boucle principale économe : l'app tourne à côté du jeu, donc on ne redessine que si quelque chose bouge
-- (souris, clavier, fenêtre, message, travail en cours). Au repos : quelques images par seconde seulement.
local function busy()
  return app.toastT > 0 or app.updating or Sync.job ~= nil or ImportOld.ask or AppCheck.open or ScanLive.snapWait ~= nil
end
app.wake = function() app.lastActive = love.timer.getTime() end
function love.run()
  if love.load then love.load(love.arg.parseGameArguments(arg), arg) end
  if love.timer then love.timer.step() end
  local full = os.getenv("SCC_FULLFPS") ~= nil      -- tests de performance : tout redessiner
  app.lastActive = love.timer.getTime()
  local nextDraw = 0
  return function()
    love.event.pump()
    for name, a, b, c, d, e, f in love.event.poll() do
      if name == "quit" then
        if not love.quit or not love.quit() then return a or 0 end
      end
      love.handlers[name](a, b, c, d, e, f)
      app.lastActive = love.timer.getTime()
    end
    local dt = love.timer.step()
    if love.update then love.update(dt) end
    local now = love.timer.getTime()
    local visible = love.window.isVisible() and not love.window.isMinimized()
    local active = full or now - app.lastActive < 0.75 or busy()
    if visible and love.graphics.isActive() and (active or now >= nextDraw) then
      love.graphics.origin()
      love.graphics.clear(love.graphics.getBackgroundColor())
      if love.draw then love.draw() end
      love.graphics.present()
      -- au repos : 1 image/s (minuteries de raffinage, travaux en fond) ; 4 images/s si on écrit dans un champ (curseur)
      nextDraw = now + ((ui.has_focus() and love.window.hasFocus()) and 0.25 or 1)
      if not active then love.timer.sleep(0.015) end
    else
      love.timer.sleep(visible and 0.015 or 0.1)
    end
  end
end

function love.mousepressed(...) ui.mousepressed(...) end
function love.mousereleased(...) ui.mousereleased(...) end
function love.wheelmoved(...) ui.wheelmoved(...) end
function love.textinput(t) ui.textinput(t) end
function love.directorydropped(path)
  if app.tab == "inv" and not Sync.open then byId.inv.mod.dropped_dir(path); return end
  Sync.dropped_dir(path)
end
function love.quit() if OCR.running then OCR.stop() end; if ScanLive.running then ScanLive.stop() end; ui.i18n.dump_missing() end
function love.filedropped(file) Sync.dropped_file(file) end
function love.keypressed(k)
  if k == "r" and love.keyboard.isDown("lctrl", "rctrl") then love.event.quit("restart"); return end
  ui.keypressed(k)
  if Help.open then
    if k == "escape" or k == "backspace" then Help.open = false end
    return
  end
  if AppCheck.open then
    if k == "escape" then AppCheck.open = false end
    return
  end
  if Cloud.open then
    if k == "escape" and not ui.has_focus() then Cloud.open = false end
    return
  end
  if Settings.open then
    if k == "escape" then Settings.open = false end
    return
  end
  if Ships.picker and (app.tab == "ships" or (Ships.picker.mode == "qcart" and app.tab == "queue")) then
    if (k == "escape" or k == "backspace") and not ui.has_focus() then Ships.picker = nil end
    return
  end
  if Sync.open then
    if k == "escape" and not ui.has_focus() then Sync.open = false end
    return
  end
  if k == "f1" then Help.show(); return end
  if ui.state.dd then return end
  if not ui.has_focus() then
    local n = tonumber(k)
    if n and screens[n] then app.tab = screens[n].id end
    if k == "f5" then app.start_update() end
    if (k == "backspace" or k == "escape") and screens[app.tab_index()] and screens[app.tab_index()].mod.back then
      screens[app.tab_index()].mod.back()
    end
  end
end
