-- Scanner en direct : un PowerShell caché lit en continu une zone de l'écran (OCR de Windows),
-- l'app décode le nombre lu en « N × type de roche » avec les signatures du jeu,
-- et l'affiche dans l'app et/ou dans un overlay au-dessus du jeu (dessiné par le même PowerShell).
-- Lecture des pixels de l'écran seulement : rien n'est envoyé au jeu, sa mémoire n'est pas lue.
local S = require("src.store")
local fetch = require("src.fetch")
local IS_WIN = love.system.getOS() == "Windows"

local SC = {
  running = false, status = nil, last = nil, history = {}, raw = "", ms = nil, stamp = nil,
  snapImg = nil, snapBounds = nil, viewImg = nil,
}

local function win(p) return (p:gsub("/", "\\")) end
local function file(n) return S.dir .. "/" .. n end
local function grp(n) return (tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", "")) end
SC.grp = grp

local function run_hidden(exe, args)
  local ok, ffi = pcall(require, "ffi")
  if ok and IS_WIN then
    pcall(ffi.cdef, [[
      void* ShellExecuteA(void* hwnd, const char* op, const char* file, const char* params, const char* dir, int show);
    ]])
    local r = ffi.load("shell32").ShellExecuteA(nil, "open", exe, args, nil, 0)
    return tonumber(ffi.cast("intptr_t", r)) > 32
  end
  return false
end

-- Réglages mémorisés : zone (pixels de l'écran), intervalle, texte clair/foncé, contraste, lieu, méthode, overlay
function SC.cfg()
  S.config.scan = S.config.scan or {}
  local c = S.config.scan
  c.ms = c.ms or 1000
  if c.inv == nil then c.inv = 2 end
  c.th = c.th or 0.5
  if not c.v2 then c.v2 = true; c.inv = 2; c.th = 0.5 end   -- réglage conseillé pour le HUD de SC (canal rouge)
  c.method = c.method or "ship"
  if c.overlay == nil then c.overlay = true end
  c.opos = c.opos or "follow"
  c.fs = c.fs or 18
  return c
end

-- position de l'overlay (pixels de l'écran) selon la zone : dessous, à droite ou au-dessus
function SC.overlay_pos()
  local c = SC.cfg()
  if c.opos == "follow" then return c.x, c.y + c.h + 8 end   -- repli si aucun nombre n'est lu
  if c.opos == "right" then return c.x + c.w + 12, c.y end
  if c.opos == "above" then return c.x, math.max(0, c.y - (c.fs * 2 + 24)) end
  return c.x, c.y + c.h + 8
end

function SC.write_zone()
  local c = SC.cfg()
  if not c.w then return end
  local ox, oy = SC.overlay_pos()
  fetch.writefile(file("scan_zone.txt"), ("%d %d %d %d %d %d %.2f %d %d %d %d"):format(
    c.x, c.y, c.w, c.h, c.ms, c.inv, c.th, c.overlay and 1 or 0, ox, oy, c.fs))
end

local function heartbeat() fetch.writefile(file("scan_heartbeat.txt"), tostring(os.time())) end

local function script_path()
  if PUBLIC_BUILD then
    fetch.mkdir(S.dir .. "/_cache")
    local p = S.dir .. "/_cache/scan_live.ps1"
    local f = io.open(p, "wb")
    if f then f:write(love.filesystem.read(APP_ROOT .. "tools/scan_live.ps1") or ""); f:close() end
    return p
  end
  local base = love.filesystem.getSource():gsub("\\", "/")
  if love.filesystem.isFused() then base = love.filesystem.getSourceBaseDirectory():gsub("\\", "/") .. "/app" end
  return base .. "/tools/scan_live.ps1"
end

local function launch(mode, extra)
  if not IS_WIN then SC.status = "Le scanner utilise l'OCR de Windows : disponible seulement sous Windows."; return false end
  os.remove(file("scan_statut.txt"))
  heartbeat()
  local args = ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%s" -Data "%s" -Mode %s%s')
    :format(win(script_path()), win(S.dir), mode, extra or "")
  return run_hidden("powershell.exe", args)
end

-- 1) photo de tout l'écran, pour dessiner la zone à lire
-- délai : le temps de retourner dans le jeu (la fenêtre de l'app ne doit pas cacher le scanner)
SC.DELAY = 5

-- zone « centre de l'écran » : il suffit de connaître la taille de l'écran (pas de photo à dessiner)
function SC.preset_center()
  SC.presetCenter = true
  os.remove(file("scan_ecran.png"))
  if launch("snap") then SC.snapWait = SC.DELAY; SC.status = nil
  else SC.presetCenter = nil; SC.status = SC.status or "Impossible de lancer PowerShell" end
end
function SC.snap()
  os.remove(file("scan_ecran.png"))
  SC.snapImg = nil
  if launch("snap", " -Delay " .. SC.DELAY) then SC.snapWait = 0; SC.status = nil
  else SC.status = SC.status or "Impossible de lancer PowerShell" end
end

function SC.load_image(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local data = f:read("*a"); f:close()
  if not data or #data < 64 then return nil end
  local ok, img = pcall(function()
    return love.graphics.newImage(love.image.newImageData(love.filesystem.newFileData(data, "img.png")))
  end)
  return ok and img or nil
end

-- 2) lecture en continu
local function write_overlay(t)
  if t == SC.ovText then return end
  SC.ovText = t
  fetch.writefile(file("scan_overlay.txt"), t)
end

function SC.start()
  local c = SC.cfg()
  if not c.w then SC.status = "Choisis d'abord la zone à lire."; return end
  os.remove(file("scan_stop.txt"))
  write_overlay("")
  SC.write_zone()
  if launch("live") then
    SC.running = true; SC.status = "Lecture en direct démarrée"; SC.hbT = 0
  else SC.status = SC.status or "Impossible de lancer PowerShell" end
end

function SC.stop()
  write_overlay("")
  fetch.writefile(file("scan_stop.txt"), "1")
  SC.running = false
  SC.status = "Lecture arrêtée"
end

-- Nombres lus : « 9,510 », « 9 510 », « 9.510 » ; corrige O->0, l/I->1, S->5, B->8 dans un bloc de chiffres
local FIX = { O = "0", o = "0", D = "0", Q = "0", l = "1", I = "1", i = "1", ["|"] = "1", S = "5", s = "5", B = "8", Z = "2", z = "2" }
function SC.numbers(text)
  -- mots -> morceaux de chiffres (lettres confondues corrigées seulement dans un mot surtout numérique)
  local pieces = {}
  for word in (text or ""):gmatch("%S+") do
    -- pourcentages, angles, fractions (100 %, 90°, 0/16) : pas des signatures
    local w = word:find("[%%°º/]") and "" or word:gsub("[^%w,%.'|]", "")
    local nd, nl = 0, 0
    for ch in w:gmatch("[%w|]") do if ch:match("%d") then nd = nd + 1 elseif FIX[ch] then nl = nl + 1 end end
    local p
    if nd > 0 and nd >= nl then
      local t = w:gsub("[%a|]", function(ch) return FIX[ch] or ch end)
      if not t:find("%a") then p = t:gsub("[,%.']", "") end
    end
    pieces[#pieces + 1] = (p and p:match("^%d+$")) and p or false
  end
  local out, seen = {}, {}
  local function add(n) if n and n >= 1000 and n <= 999999 and not seen[n] then seen[n] = true; out[#out + 1] = n end end
  local i = 1
  while i <= #pieces do
    local p = pieces[i]
    if p then
      -- « 9 510 » : un morceau de 1 à 3 chiffres suivi d'un groupe de 3 chiffres
      local q = pieces[i + 1]
      if #p <= 3 and q and #q == 3 then add(tonumber(p .. q)); i = i + 1
      else add(tonumber(p)) end
    end
    i = i + 1
  end
  return out
end

-- Route de minage en place : lieux des arrêts + minerais à récolter (relu toutes les 2 s)
function SC.route()
  local now = love.timer.getTime()
  if SC.routeT and now - SC.routeT < 2 then return SC.routeInfo end
  SC.routeT = now
  local ok, r, selected = pcall(function() return require("src.screens.route").current() end)
  local info
  if ok and r and r.stops and #r.stops > 0 then
    info = { stops = {}, locs = {}, need = {}, key = "" }
    for i, st in ipairs(r.stops) do
      info.stops[i] = st.loc.name; info.locs[st.loc.name] = true
      info.key = info.key .. st.loc.name .. ";"
    end
    for _, m in ipairs(selected or {}) do info.need[m] = true; info.key = info.key .. m .. "," end
  end
  SC.routeInfo = info
  return info
end

-- lieu utilisé : "@route" = tous les arrêts de la route ; nil = tous les lieux ; sinon un lieu.
-- Sans choix enregistré, la route est prise d'office quand il y en a une.
function SC.loc_mode()
  local c = SC.cfg()
  if c.loc == nil and not c.locSet and SC.route() then return "@route" end
  if c.loc == "@route" and not SC.route() then return nil end
  return c.loc
end

-- Table des signatures du lieu choisi (ou de tous) et de la méthode -> { ore, name, sig, meth, kmin, kmax, w }
local function sig_table()
  local c = SC.cfg()
  local mode = SC.loc_mode()
  local rt = SC.route()
  local key = (mode or "*") .. "|" .. c.method .. "|" .. tostring(S.mining) .. "|" .. ((mode == "@route" and rt) and rt.key or "")
  if SC.tableKey == key then return SC.table end
  local list, idx = {}, {}
  for _, l in ipairs(S.mining and S.mining.locations or {}) do
    local use
    if mode == "@route" then use = rt and rt.locs[l.name] else use = (not mode) or mode == l.name end
    if use then
      for _, meth in ipairs({ "ship", "roc", "fps" }) do
        if c.method == "all" or c.method == meth then
          for _, d in ipairs(l.deposits and l.deposits[meth] or {}) do
            if d.sig and d.sig > 0 then
              local kmax = (meth == "ship") and math.max(d.sizeMax or 1, 1) or 1
              local k1 = (d.sizeMin and (d.clusterProb or 1) >= 1) and d.sizeMin or 1
              local id = meth .. "|" .. d.name .. "|" .. d.sig
              local e = idx[id]
              if not e then
                e = { ore = d.main, name = d.name, sig = d.sig, meth = meth, kmin = k1, kmax = kmax, w = 0 }
                idx[id] = e; list[#list + 1] = e
              else
                e.kmin = math.min(e.kmin, k1); e.kmax = math.max(e.kmax, kmax)
              end
              e.w = e.w + (d.share or 0) * ((l.groupShare and l.groupShare[meth]) or 1)
            end
          end
        end
      end
    end
  end
  SC.table, SC.tableKey = list, key
  return list
end
function SC.reset_table() SC.tableKey = nil end

-- « N » -> candidats { ore, name, k, meth, sig, w } (les plus probables d'abord)
-- Rien avec la méthode choisie : on essaie toutes les méthodes.
function SC.decode(n, anyMethod)
  local out = {}
  local c = SC.cfg()
  local saved = c.method
  if anyMethod then c.method = "all" end
  local tbl = sig_table()
  c.method = saved
  for _, e in ipairs(tbl) do
    for k = 1, math.max(e.kmax, 1) do
      if math.abs(k * e.sig - n) <= math.max(2, n * 0.002) then
        local rt = SC.route()
        out[#out + 1] = { ore = e.ore, name = e.name, k = k, meth = e.meth, sig = e.sig,
          w = e.w * ((k >= e.kmin) and 1 or 0.3), need = rt and rt.need[e.ore] or nil }
      end
    end
  end
  -- salvage : multiples de 2 000 (épave ou débris)
  if n % 2000 == 0 and n <= 40000 then out[#out + 1] = { salvage = true, k = math.floor(n / 2000), w = 0.001 } end
  table.sort(out, function(a, b) return a.w > b.w end)
  if #out == 0 and not anyMethod and c.method ~= "all" then return SC.decode(n, true) end
  return out
end

-- « 3 × Quantainium (C-type) »
function SC.describe(c, L)
  L = L or function(t) return t end
  if c.salvage then return L("Épave / débris (salvage)") end
  local nm = c.ore or c.name
  if c.name and c.name ~= c.ore then nm = nm .. " (" .. c.name .. ")" end
  return (c.k > 1 and (c.k .. " × ") or "") .. nm .. (c.need and ("  ★ " .. L("à miner")) or "")
end

function SC.overlay_text(L)
  L = L or function(t) return t end
  local r = SC.last
  if not r or #r.cands == 0 then return "" end
  local lines = { grp(r.n) .. "  →  " .. SC.describe(r.cands[1], L) }
  local c = SC.cfg()
  if c.opos == "follow" and r.x then table.insert(lines, 1, ("@%d %d"):format(r.x, r.y + r.h + 6)) end
  for i = 2, math.min(3, #r.cands) do lines[#lines + 1] = L("ou ") .. SC.describe(r.cands[i], L) end
  return table.concat(lines, "\n")
end

local function push_history(n, cands)
  local h = SC.history
  if h[1] and h[1].n == n then h[1].t = os.time(); return end
  table.insert(h, 1, { n = n, cands = cands, t = os.time() })
  while #h > 12 do table.remove(h) end
end

local function clean(st) return (st:gsub("^\239\187\191", ""):gsub("%s+$", "")) end

-- traite un texte lu (utilisé par la boucle et par les tests)
function SC.ingest(raw)
  raw = clean(raw or "")
  -- lignes « L x y l h texte » (position à l'écran) ou texte simple
  local items, texts = {}, {}
  for line in (raw .. "\n"):gmatch("(.-)\n") do
    local x, y, w, h, t = line:match("^L\t(%-?%d+)\t(%-?%d+)\t(%d+)\t(%d+)\t(.*)$")
    if x then items[#items + 1] = { x = tonumber(x), y = tonumber(y), w = tonumber(w), h = tonumber(h), t = t }; texts[#texts + 1] = t
    elseif line ~= "" then items[#items + 1] = { t = line }; texts[#texts + 1] = line end
  end
  SC.raw = table.concat(texts, "\n")
  -- toutes les signatures reconnues ; on retient celle la plus proche du centre de la zone (là où tu vises)
  local c = SC.cfg()
  local cx, cy = (c.x or 0) + (c.w or 0) / 2, (c.y or 0) + (c.h or 0) / 2
  SC.last, SC.hits = nil, {}
  local bestD
  for _, it in ipairs(items) do
    for _, n in ipairs(SC.numbers(it.t)) do
      local cands = SC.decode(n)
      local hit = { n = n, cands = cands, x = it.x, y = it.y, w = it.w, h = it.h }
      if #cands > 0 then
        SC.hits[#SC.hits + 1] = hit
        local d = it.x and ((it.x + it.w / 2 - cx) ^ 2 + (it.y + it.h / 2 - cy) ^ 2) or 0
        if not bestD or d < bestD then bestD, SC.last = d, hit end
      elseif not SC.last then SC.last = hit end
    end
  end
  local L = require("lib.i18n").L
  if SC.last and #SC.last.cands > 0 then
    push_history(SC.last.n, SC.last.cands)
    SC.lastHit = love.timer.getTime()
    write_overlay(SC.overlay_text(L))
  elseif not SC.lastHit or love.timer.getTime() - SC.lastHit > 8 then
    -- l'overlay garde le dernier résultat 8 s après que le nombre a disparu de l'écran
    write_overlay("")
  end
end

function SC.tick(dt)
  -- photo de l'écran en attente
  if SC.snapWait then
    SC.snapWait = SC.snapWait + dt
    local st = fetch.readfile(file("scan_statut.txt"))
    if st and st:find("ERREUR") then SC.status = clean(st); SC.snapWait = nil
    elseif st then
      SC.snapImg = SC.load_image(file("scan_ecran.png"))
      -- lignes : écran virtuel, écran principal, "SCREEN …" par moniteur, "GAME …" (fenêtre de Star Citizen)
      local b = (fetch.readfile(file("scan_ecran.txt")) or ""):gsub("\r", "")
      local plain, game = {}, nil
      SC.screens = {}
      for line in (b .. "\n"):gmatch("(.-)\n") do
        local tag, x, y, w, h = line:match("^(%a*)%s*(%-?%d+)%s+(%-?%d+)%s+(%d+)%s+(%d+)")
        if x then
          local r = { x = tonumber(x), y = tonumber(y), w = tonumber(w), h = tonumber(h) }
          if tag == "SCREEN" then SC.screens[#SC.screens + 1] = r
          elseif tag == "GAME" then game = r
          else plain[#plain + 1] = r end
        end
      end
      SC.snapBounds = plain[1]
      SC.game = game
      -- le jeu d'abord ; sinon l'écran choisi (plusieurs moniteurs) ; sinon l'écran principal
      local c0 = SC.cfg()
      local prim = game or (c0.screen and SC.screens[c0.screen]) or plain[2] or plain[1]
      SC.snapWait = nil
      if SC.presetCenter and prim then
        -- zone toute prête : le HUD affiche la signature au-dessus du réticule, centrée, au tiers de la hauteur.
        -- Taille relative à la hauteur de l'écran (même position en 16:9, 21:9, 1080p ou 4K).
        SC.presetCenter = nil
        local c = SC.cfg()
        c.w, c.h = math.floor(prim.h * 0.20), math.floor(prim.h * 0.145)
        c.x = prim.x + math.floor((prim.w - c.w) / 2)
        c.y = prim.y + math.floor(prim.h * 0.255)
        S.save_config()
        if SC.running then SC.write_zone() end
        SC.status = game and "Zone placée sur la fenêtre de Star Citizen. Clique « Démarrer la lecture en direct »."
          or "Star Citizen introuvable : zone placée sur l'écran choisi. Lance le jeu ou choisis l'écran, puis recommence."
      else
        SC.selecting = SC.snapImg ~= nil
        SC.status = SC.snapImg and "Dessine un rectangle autour du nombre de signature." or "Capture de l'écran illisible"
      end
    elseif SC.snapWait > SC.DELAY + 15 then SC.snapWait = nil; SC.status = "La capture de l'écran n'a pas répondu" end
  end
  if not SC.running then return end
  SC.hbT = (SC.hbT or 0) + dt
  if SC.hbT > 4 then SC.hbT = 0; heartbeat() end
  SC.readT = (SC.readT or 0) + dt
  if SC.readT < 0.2 then return end
  SC.readT = 0
  local st = fetch.readfile(file("scan_statut.txt"))
  if st and st:find("ERREUR") then SC.status = clean(st) end
  local txt = fetch.readfile(file("scan_live.txt"))
  if not txt then return end
  txt = txt:gsub("^\239\187\191", ""):gsub("\r", "")
  local stamp, ms, body = txt:match("^(%d+)%s+(%d+)\n?(.*)$")
  if not stamp or stamp == SC.stamp then return end
  SC.stamp, SC.ms = stamp, tonumber(ms)
  SC.viewImg = SC.load_image(file("scan_vue.png")) or SC.viewImg
  SC.ingest(body)
end

return SC
