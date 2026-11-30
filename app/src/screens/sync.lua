-- Fenêtre « Synchroniser mes plans depuis le jeu » (lecture de Game.log)
local ui = require("lib.ui")
local S = require("src.store")
local G = require("src.gamelog")
local L = require("lib.i18n").L
local T = ui.theme
local lg = love.graphics

local Y = { open = false, path = nil, res = nil, msg = nil, new = 0 }

local function cfg()
  S.config.gamelog = S.config.gamelog or {}
  return S.config.gamelog
end

function Y.show()
  Y.open = true
  ui.state.focus = nil
  local c = cfg()
  if not Y.path then
    Y.path = c.path
    if not Y.path or Y.path == "" then
      Y.cands = G.detect_all()
      Y.path = Y.cands[1] and Y.cands[1].path or ""
    end
  end
end

local function summarize(res, label)
  local n, unk = 0, 0
  for _ in pairs(res.found) do n = n + 1 end
  for _ in pairs(res.unknown) do unk = unk + 1 end
  Y.res = res
  Y.label = label
  Y.new = G.apply(res)
  Y.msg = L("%s : %d fichier(s) lus, %d plan(s) reconnu(s), dont %d nouveau(x)%s."):format(
    label, res.files, n, Y.new, unk > 0 and (", " .. unk .. L(" nom(s) non reconnu(s)")) or "")
  local nbp = #(S.crafting and S.crafting.blueprints or {})
  if nbp == 0 then
    Y.msg = Y.msg .. " " .. L("Les données de crafting ne sont pas chargées : fais d'abord la mise à jour des données (bouton Mettre à jour), puis relis le log.")
  elseif (res.lines or 0) == 0 then
    Y.msg = Y.msg .. " " .. L("Aucune notification « Received Blueprint » dans ces fichiers (%d notifications lues). Le jeu écrit seulement les plans reçus pendant les sessions encore présentes dans Game.log et logbackups."):format(res.notes or 0)
  end
end

-- Texte de diagnostic à copier (pour m'envoyer ce que l'app a vu)
function Y.diagnostic()
  local r = Y.res or {}
  local n, unk = 0, {}
  for _ in pairs(r.found or {}) do n = n + 1 end
  for k in pairs(r.unknown or {}) do unk[#unk + 1] = k end
  table.sort(unk)
  local out = {
    "Versecraft " .. tostring(APP_VERSION) .. (PUBLIC_BUILD and " (publique)" or " (dev)") .. " - diagnostic import des plans",
    "Dossier : " .. tostring(Y.path),
    "Source : " .. tostring(Y.label),
    "Fichiers lus : " .. tostring(r.files) .. "  (logbackups : " .. tostring(r.backups or "?") .. ")",
    "Game.log : " .. table.concat(r.paths or {}, ", "),
    "Notifications : " .. tostring(r.notes) .. "  · lignes de plan : " .. tostring(r.lines) .. "  · reconnus : " .. n .. "  · non reconnus : " .. #unk,
    "Plans dans les données : " .. #(S.crafting and S.crafting.blueprints or {}) .. "  · langue app : " .. tostring(S.config.lang) .. " / noms : " .. tostring(S.config.names),
  }
  for _, e in ipairs(r.errors or {}) do out[#out + 1] = "Erreur : " .. e end
  if #unk > 0 then out[#out + 1] = "Non reconnus : " .. table.concat(unk, " | ", 1, math.min(#unk, 30)) end
  for _, l in ipairs(r.samples or {}) do out[#out + 1] = "Ligne : " .. l end
  return table.concat(out, "\n")
end

function Y.scan_live()
  local p = (Y.path or ""):gsub("\\", "/"):gsub("/+$", "")
  if p == "" then Y.msg = "Indique le dossier LIVE de Star Citizen."; return end
  cfg().path = p; S.save_config()
  if Y.job then return end
  Y.job = G.scan_start(p)
  Y.jobTitle = L("Scan de ") .. p
  Y.msg = nil
end

-- suivi de la lecture en arrière-plan (appelé à chaque image)
function Y.poll()
  local job = Y.job
  if not job then return end
  if G.scan_poll(job) then
    Y.job = nil
    local res = job.res
    if res.files == 0 then
      Y.msg = job.dir and (L("Aucun fichier lu : vérifie le chemin (") .. job.dir .. ").") or L("Aucun fichier lu.")
      Y.res = nil
      return
    end
    summarize(res, Y.jobTitle or "")
  end
end

-- Glisser-déposer (appelé par app.lua)
function Y.dropped_dir(path)
  path = path:gsub("\\", "/"):gsub("/+$", "")
  local res
  if path:lower():match("logbackups$") then
    if not Y.job then Y.job = G.scan_start(nil, G.list_logs(path)); Y.jobTitle = "Dossier logbackups" end
  else
    Y.path = path
    Y.scan_live()
  end
  Y.open = true
end

function Y.dropped_file(file)
  local res = G.new_result()
  if file:open("r") then
    local t = file:read()
    file:close()
    G.scan_text(t or "", res); res.files = 1
  end
  summarize(res, L("Fichier ") .. (file:getFilename():match("[^/\\]+$") or ""))
  Y.open = true
end

function Y.draw(W, H, app)
  local w, h = math.min(760, W - 80), math.min(600, H - 120)
  local x, y = math.floor((W - w) / 2), math.floor((H - h) / 2)
  ui.rect(0, 0, W, H, { 0, 0, 0, 0.6 })
  local cy = ui.panel(x, y, w, h, "Synchroniser mes plans depuis le jeu")
  local c = cfg()
  local yy = cy + 2
  yy = yy + ui.wrap(L("Star Citizen écrit chaque plan reçu dans Game.log (notification « Received Blueprint »). ")
    .. L("L'app lit seulement ce fichier texte et ses copies dans logbackups : le jeu n'est jamais modifié."),
    x + 18, yy, w - 36, T.dim) + 12

  ui.text("DOSSIER DU JEU (LIVE)", x + 18, yy, T.accent, "small"); yy = yy + 18
  Y.path = ui.input("sync_path", x + 18, yy, w - 36 - 120, 30, Y.path, { placeholder = "C:\\Program Files\\Roberts Space Industries\\StarCitizen\\LIVE" })
  if ui.button("Détecter", x + w - 132, yy, 114, 30) then
    Y.cands = G.detect_all()
    if #Y.cands > 0 then
      Y.path = Y.cands[1].path
      Y.msg = #Y.cands .. L(" installation(s) trouvée(s). Clique celle à utiliser.")
    else
      Y.msg = L("Pas trouvé automatiquement. Dans le RSI Launcher : Paramètres › Games, le chemin de la bibliothèque ")
        .. L("est indiqué (et cliquable). Colle ici le dossier …\\StarCitizen\\LIVE, ou glisse-le sur cette fenêtre.")
    end
  end
  yy = yy + 36
  for i, cd in ipairs(Y.cands or {}) do
    if i > 4 then break end
    local lab = cd.channel .. "  ·  " .. cd.path .. (cd.hasLog and "" or "  (pas encore de Game.log)") .. L("  ·  via ") .. cd.source
    if ui.button(lab, x + 18, yy, w - 36, 24, { font = "small", align = "left", active = Y.path == cd.path,
        color = cd.hasLog and T.text or T.dim }) then Y.path = cd.path end
    yy = yy + 28
  end
  yy = yy + 6
  if Y.job then
    ui.button(L("Lecture… ") .. Y.job.done .. " / " .. Y.job.n, x + 18, yy, 260, 34, { font = "bold", disabled = true })
  elseif ui.button("Lire Game.log + logbackups", x + 18, yy, 260, 34, { font = "bold", color = T.accent }) then Y.scan_live() end
  local starters = G.starters()
  if ui.button(L("Ajouter les plans de départ (") .. #starters .. ")", x + 290, yy, 250, 34) then
    for _, b in ipairs(starters) do S.owned[b.name] = true end
    S.save_owned()
    Y.msg = #starters .. L(" plans de départ marqués (P4-AR, S-38, chargeurs, Field Recon Suit).")
  end
  yy = yy + 46

  -- zone de dépôt
  ui.rect(x + 18, yy, w - 36, 56, { 1, 1, 1, 0.03 }, 4)
  ui.outline(x + 18, yy, w - 36, 56, T.line, 4)
  ui.text("…ou glisse ici Game.log, des fichiers .log ou le dossier logbackups (ou LIVE)", x + 18, yy + 19, T.dim, nil, w - 36, "center")
  yy = yy + 68

  -- surveillance
  local live = G.live ~= nil
  if ui.button(live and "● Surveillance active : nouveaux plans ajoutés automatiquement" or "○ Surveiller Game.log pendant que je joue",
      x + 18, yy, w - 36, 30, { active = live, color = live and T.ok or T.text }) then
    if live then G.watch_stop(); c.watch = false
    else
      local p = (Y.path or ""):gsub("\\", "/"):gsub("/+$", "")
      if G.watch_start(p) then c.watch = true; c.path = p; Y.msg = L("Surveillance de ") .. p .. L("/Game.log démarrée.")
      else Y.msg = "Game.log introuvable dans ce dossier." end
    end
    S.save_config()
  end
  yy = yy + 42

  if Y.msg then yy = yy + ui.wrap(Y.msg, x + 18, yy, w - 36, T.accent2) + 8 end
  local owned = 0
  for _ in pairs(S.owned) do owned = owned + 1 end
  ui.text(L("Plans possédés au total : %d"):format(owned), x + 18, yy, T.text, "bold"); yy = yy + 24
  if Y.res then
    local unk = {}
    local ign = S.config.glogIgnored or {}
    for n in pairs(Y.res.unknown) do
      if not ign[n] and not Y.handled(n) then unk[#unk + 1] = n end
    end
    table.sort(unk)
    if #unk > 0 then
      ui.text("Noms non reconnus : clique un nom pour le chercher et cocher les bons plans (il disparaît ensuite). ✕ = ignorer.",
        x + 18, yy, T.warn, "small", w - 36); yy = yy + 22
      local bx = x + 18
      for _, n in ipairs(unk) do
        local bw = ui.fonts.small:getWidth(n) + 22
        if bx + bw + 30 > x + w - 18 then bx = x + 18; yy = yy + 28 end
        if yy > y + h - 80 then break end
        if ui.button(n, bx, yy, bw, 24, { font = "small", color = T.warn }) then
          Y.open = false
          app.search_bp(n)
        end
        if ui.button("✕", bx + bw + 2, yy, 24, 24, { font = "small", color = T.dim }) then
          S.config.glogIgnored = S.config.glogIgnored or {}
          S.config.glogIgnored[n] = true
          S.save_config()
        end
        bx = bx + bw + 32
      end
    end
  end

  if ui.button("Comment faire ?", x + 18, y + h - 44, 150, 30, { color = T.accent2 }) then app.open_help(8) end
  if Y.res and ui.button("Copier le diagnostic", x + 178, y + h - 44, 190, 30) then
    love.system.setClipboardText(Y.diagnostic())
    Y.msg = L("Diagnostic copié : colle-le (Ctrl+V) dans un message à Viperhill.")
  end
  if ui.button("Fermer", x + w - 120, y + h - 44, 102, 30) then Y.open = false end
end

-- Un nom non reconnu est « réglé » dès qu'un plan possédé commence par ce nom
function Y.handled(n)
  local low = n:lower()
  for name in pairs(S.owned) do
    if type(name) == "string" and name:lower():sub(1, #low) == low then return true end
  end
  return false
end

return Y
