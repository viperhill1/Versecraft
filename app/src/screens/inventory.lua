-- Écran Inventaire : piles de matériaux (quantité + qualité)
local ui = require("lib.ui")
local S = require("src.store")
local Winfs = require("src.winfs")
local Cr = require("src.screens.crafting")
local W = require("src.widgets")
local T = ui.theme

local I = { mat = "", qty = "", q = "", filter = "", ocrDir = nil }
local OCR = require("src.ocr")
local Jobs = require("src.jobs")
local Ref = require("src.refining")
local L = require("lib.i18n").L

local function left_time(sec)
  if sec <= 0 then return nil end
  local d, h, m = math.floor(sec / 86400), math.floor(sec / 3600) % 24, math.floor(sec / 60) % 60
  if d > 0 then return L("%dj %dh"):format(d, h) end
  if h > 0 then return L("%dh %02dm"):format(h, m) end
  return L("%d min"):format(math.max(1, m))
end

-- Commandes de raffinage (lues sur les captures de l'écran REFINEMENT CENTER)
function I.draw_jobs(x, y, w, h, app)
  local cy = ui.panel(x, y, w, h, "Mes raffinages")
  ui.scroll_begin("jobs", x + 8, cy, w - 16, h - (cy - y) - 8)
  local yy = cy
  local collect, del, fixRow
  local cols = 3
  local cw = (w - 40) / cols
  for i, o in ipairs(Jobs.orders) do
    local nrows = math.ceil(#o.rows / cols)
    local bh = 34 + nrows * 20 + 6
    ui.rect(x + 10, yy, w - 20, bh, i % 2 == 0 and { 1, 1, 1, 0.025 } or { 1, 1, 1, 0.045 })
    local m = o.method and Ref.METHODS and (function()
      for _, mm in ipairs(Ref.METHODS) do if mm.id == o.method then return mm.name end end
    end)() or nil
    local head = (o.station or "?") .. L(" · commande ") .. tostring(o.n or "?") .. (m and (" · " .. m) or "")
      .. (o.measured and (L(" · rendement mesuré ") .. math.floor(o.measured * 100 + 0.5) .. " %") or "")
    ui.text(head, x + 18, yy + 7, T.text, "bold", w - 360)
    local unknownQ = false
    for _, r in ipairs(o.rows) do if not r.q then unknownQ = true end end
    local rem = Jobs.remaining(o)
    local lt = rem and left_time(rem)
    if lt then ui.text(L("prêt dans ") .. lt, x + w - 340, yy + 8, T.accent, "small", 120, "right")
    elseif rem then ui.text("✓ prêt", x + w - 340, yy + 8, T.ok, "small", 120, "right")
    else ui.text("durée inconnue", x + w - 340, yy + 8, T.dim, "small", 120, "right") end
    if ui.button("Récupéré → inventaire", x + w - 212, yy + 4, 160, 24, { font = "small", color = T.ok }) then collect = i end
    if ui.button("✕", x + w - 46, yy + 4, 28, 24, { color = T.bad }) then del = i end
    for k, r in ipairs(o.rows) do
      local cx = x + 18 + ((k - 1) % cols) * cw
      local ry = yy + 34 + math.floor((k - 1) / cols) * 20
      local ore = S.oreByName[r.mat]
      local c = r.yield or r.todo
      ui.text(r.mat, cx, ry, r.known and (ore and ui.rarity[ore.rarity] or T.text) or T.warn, "small", cw * 0.5)
      ui.text(L("Q%s  %s SCU"):format(tostring(r.q or "?"), c and ((r.est and not r.yield and L("env. ") or "") .. ui.fmt(c / 100, 2)) or "?"), cx + cw * 0.5, ry,
        r.q and T.dim or T.warn, "small", cw * 0.5 - 6)
      if not r.q and ui.clicked(cx, ry - 2, cw - 6, 20) then
        -- qualité illisible : la ligne passe dans le formulaire « Ajouter au stock » pour la compléter
        I.mat, I.qty, I.q = r.mat, c and tostring(c / 100) or "", ""
        fixRow = { o = o, k = k }
      end
    end
    yy = yy + bh + 6
  end
  -- préparations lues (écran SETUP WORK ORDER) mais pas encore lancées
  local launch, delS
  for _, si in ipairs(Jobs.pending_setups()) do
    local s = Jobs.setups[si]
    local nrows = math.ceil(#s.rows / cols)
    local bh = 58 + nrows * 20 + 6
    ui.rect(x + 10, yy, w - 20, bh, { 0.95, 0.65, 0.2, 0.06 })
    local m = s.method and Ref.METHODS and (function()
      for _, mm in ipairs(Ref.METHODS) do if mm.id == s.method then return mm.name end end
    end)() or nil
    ui.text(L("Préparation") .. " · " .. (s.station or "?") .. (m and (" · " .. m) or ""), x + 18, yy + 7, T.warn, "bold", w - 360)
    if ui.button("Lancée → commande", x + w - 212, yy + 4, 160, 24, { font = "small", color = T.accent }) then launch = si end
    if ui.button("✕", x + w - 46, yy + 4, 28, 24, { color = T.bad }) then delS = si end
    ui.text(L("Pas encore lancée. Après « Process » au jeu, clique « Lancée → commande », ou prends une capture de l'onglet des commandes (temps restant)."),
      x + 18, yy + 30, T.dim, "small", w - 40)
    for k, r in ipairs(s.rows) do
      local cx = x + 18 + ((k - 1) % cols) * cw
      local ry = yy + 56 + math.floor((k - 1) / cols) * 20
      local ore = S.oreByName[r.mat]
      local e = Jobs.estimate(s, r)
      ui.text(r.mat, cx, ry, r.known and (ore and ui.rarity[ore.rarity] or T.text) or T.warn, "small", cw * 0.42)
      ui.text(L("Q%s  brut %s → env. %s SCU"):format(tostring(r.q or "?"), r.rawc and ui.fmt(r.rawc / 100, 2) or "?",
        e and ui.fmt(e / 100, 2) or "?"), cx + cw * 0.42, ry, T.dim, "small", cw * 0.58 - 6)
    end
    yy = yy + bh + 6
  end
  ui.scroll_end(yy - cy)
  if launch then
    Jobs.launch_setup(launch)
    app.toast(L("Commande créée avec les quantités estimées. Une capture de l'onglet des commandes donnera les vraies valeurs."))
  end
  if delS then Jobs.remove_setup(delS) end
  if collect then
    local n, unk = Jobs.collect(collect)
    app.toast(n .. L(" matériau(x) raffiné(s) ajouté(s) à l'inventaire")
      .. (unk > 0 and (" — " .. unk .. L(" qualité(s) illisible(s) mise(s) à 0 : corrige-les dans la liste")) or ""))
  end
  if del then Jobs.remove(del) end
  if fixRow then
    table.remove(fixRow.o.rows, fixRow.k)
    Jobs.save()
    app.toast("Complète la qualité à gauche puis « Ajouter » (la ligne a été retirée de la commande)")
  end
end

local function suggestions(text)
  local out = {}
  if text == "" then return out end
  for _, m in ipairs(S.materials) do
    if W.search_match(m.name, text) and m.name ~= text then out[#out + 1] = m.name end
    if #out >= 8 then break end
  end
  return out
end

-- Import par captures d'écran -------------------------------------------
function I.start_ocr(mode)
  local d = (I.ocrDir or ""):gsub('^%s*"?', ""):gsub('"?%s*$', "")
  I.ocrDir = d
  if d == "" then OCR.status = "ERREUR : choisis d'abord le dossier des captures (bouton « Parcourir… »)."; return end
  if Winfs.available and not Winfs.isdir(d) then OCR.status = L("ERREUR : ce dossier n'existe pas : ") .. d; return end
  if mode == "once" and Winfs.available then
    local n = 0
    for _, f in ipairs(Winfs.list(d) or {}) do
      local e = f:lower():match("%.(%w+)$")
      if e == "jpg" or e == "jpeg" or e == "png" or e == "bmp" then n = n + 1 end
    end
    if n == 0 then OCR.status = "ERREUR : aucune image (.jpg, .png) dans " .. d; return end
  end
  OCR.start(d, mode)
end

-- Dossier glissé sur la fenêtre pendant que l'onglet Inventaire est ouvert
function I.dropped_dir(path)
  I.ocrDir = path; OCR.status = L("Dossier choisi : ") .. path
end

function I.draw_ocr(x, y, fw, h, app)
  ui.rect(x + 10, y, fw - 20, 1, T.line)
  local yy = y + 10
  ui.text("IMPORT PAR CAPTURES D'ÉCRAN", x + 16, yy, T.accent, "small")
  if ui.button("Comment faire ?", x + fw - 132, yy - 4, 116, 22, { font = "small", color = T.accent2 }) then app.open_help(5) end
  yy = yy + 22
  yy = yy + ui.wrap(L("Dans le gestionnaire de fret, survole une caisse (infobulle visible) et prends une capture ")
    .. L("avec la touche du jeu. L'app lit le nom, la qualité et la quantité."), x + 16, yy, fw - 32, T.dim, "small") + 6
  I.ocrDir = I.ocrDir or OCR.dir_default()
  I.ocrDir = ui.input("ocr_dir", x + 16, yy, fw - 32 - 176, 26, I.ocrDir, { placeholder = "Dossier des captures…" })
  if ui.button("Parcourir…", x + fw - 186, yy, 86, 26, { font = "small", color = T.accent }) then
    local d = Winfs.pick_folder("Choisis le dossier où sont tes captures d'écran (ex. StarCitizen\\LIVE\\screenshots)")
    if d then I.ocrDir = d; OCR.status = L("Dossier choisi : ") .. d end
  end
  if ui.button("Détecter", x + fw - 96, yy, 80, 26, { font = "small" }) then
    local d = OCR.detect_dir()
    if d then I.ocrDir = d; OCR.status = L("Dossier trouvé : ") .. d
    else OCR.status = "Pas trouvé : clique « Parcourir… », glisse le dossier dans la fenêtre, ou colle son chemin (Ctrl+V)." end
  end
  yy = yy + 32
  local bw = math.floor((fw - 40) / 2)
  if OCR.running then
    if ui.button("● Surveillance active — arrêter", x + 16, yy, fw - 32, 28, { active = true, color = T.ok, font = "small" }) then OCR.stop() end
  else
    if ui.button("Surveiller mes captures", x + 16, yy, bw, 28, { color = T.accent, font = "small" }) then I.start_ocr("watch") end
    if ui.button(OCR.busy and "Lecture en cours…" or "Lire les anciennes", x + 24 + bw, yy, bw, 28,
        { font = "small", disabled = OCR.busy }) then I.start_ocr("once") end
  end
  yy = yy + 34
  S.config.ocr = S.config.ocr or {}
  local rec = S.config.ocr.recycle ~= false
  if ui.button((rec and "☑ " or "☐ ") .. L("Capture ajoutée = envoyée à la Corbeille"), x + 16, yy, fw - 32, 22,
      { font = "small", align = "left", color = rec and T.accent2 or T.dim, bg = T.panel }) then
    S.config.ocr.recycle = not rec; S.save_config()
  end
  yy = yy + 28
  if OCR.status then yy = yy + ui.wrap(OCR.status, x + 16, yy, fw - 32, OCR.status:find("^ERREUR") and T.bad or T.accent2, "small") + 4 end

  -- lignes à valider
  if #OCR.pending > 0 then
    ui.text(#OCR.pending .. L(" caisse(s) lue(s) à valider"), x + 16, yy + 2, T.text, "bold")
    if ui.button("Ajouter les sûres", x + fw - 146, yy, 130, 24, { font = "small", color = T.ok }) then
      local keep, n = {}, 0
      for _, r in ipairs(OCR.pending) do
        if r.ok then S.add_stack(r.mat, r.qty, r.q); OCR.discard(r); n = n + 1 else keep[#keep + 1] = r end
      end
      OCR.pending = keep
      app.toast(n .. L(" caisse(s) ajoutée(s)") .. (#keep > 0 and (" — " .. #keep .. L(" à vérifier (en orange)")) or ""))
    end
    yy = yy + 30
    local rm, add
    ui.scroll_begin("ocr_pending", x + 10, yy, fw - 20, math.max(40, h - (yy - y) - 40))
    local ry = yy
    for i, r in ipairs(OCR.pending) do
      ui.rect(x + 12, ry, fw - 24, 40, i % 2 == 0 and T.panel2 or { 1, 1, 1, 0.03 }, 2)
      local ore = S.oreByName[r.mat]
      if not r.none and ui.clicked(x + 12, ry, fw - 150, 40) then
        I.mat, I.qty, I.q = r.mat, r.qty and tostring(r.qty) or "", r.q and tostring(r.q) or ""
        I.fromCap = r          -- la capture ira à la Corbeille quand la correction sera ajoutée
        rm = i
      end
      ui.text(r.mat, x + 18, ry + 2, r.known and (ore and ui.rarity[ore.rarity] or T.text) or T.warn, "bold", fw - 160)
      local qs = (r.qty and ui.fmt(r.qty, 3) or "?") .. (r.qtyGuess and " SCU ?  ·  " or " SCU  ·  ")
        .. (r.q and (L("Q") .. r.q .. (r.qGuess and " ?" or "")) or "Q ?")
      if r.none then
        local hh, mm, ss = (r.file or ""):match("_(%d%d)%-(%d%d)%-(%d%d)")
        qs = L("capture de ") .. (hh and (hh .. "h" .. mm .. ":" .. ss) or (r.file or "?")) .. L(" — clique « Voir »")
      end
      ui.text(qs, x + 18, ry + 21, r.ok and T.text or T.warn, "small", fw - 160)
      if r.path and ui.button("Voir", x + fw - 126, ry + 8, 42, 24, { font = "small", color = T.accent2 }) then
        love.system.openURL("file:///" .. r.path:gsub("\\", "/"):gsub(" ", "%%20"))
      end
      if ui.button("✓", x + fw - 80, ry + 8, 28, 24, { color = T.ok, disabled = r.none or not (r.qty and r.q and r.known) }) then add = i end
      if ui.button("✕", x + fw - 48, ry + 8, 28, 24, { color = T.bad }) then rm = i end
      ry = ry + 42
    end
    ui.scroll_end(ry - yy)
    if add then
      local r = table.remove(OCR.pending, add)
      S.add_stack(r.mat, r.qty, r.q)
      OCR.discard(r)
      app.toast(L("Ajouté : ") .. ui.fmt(r.qty, 3) .. L(" SCU de ") .. r.mat .. L(" (Q") .. r.q .. ")")
    elseif rm then table.remove(OCR.pending, rm) end
    ui.text("Orange = mal lu : « Voir » ouvre la capture, clic sur le nom = corriger. « SCU ? » = taille de la caisse.", x + 16, y + h - 32, T.dim, "small", fw - 32)
  end
end

function I.draw(x, y, w, h, app)
  local fw = 360
  local sugOpen = ui.state.focus == "inv_mat"
  local cy = ui.panel(x, y, fw, h, "Ajouter au stock")
  ui.text("Matériau", x + 16, cy, T.dim, "small")
  local submitted
  I.mat, submitted = ui.input("inv_mat", x + 16, cy + 16, fw - 32, 28, I.mat, { placeholder = "ex. Titanium, Quantainium…" })
  ui.text("Quantité (SCU, ou unités pour un objet)", x + 16, cy + 54, T.dim, "small")
  I.qty = ui.input("inv_qty", x + 16, cy + 70, fw - 32, 28, I.qty, { filter = "number", placeholder = "ex. 12.5" })
  ui.text("Qualité (0 – 1000)", x + 16, cy + 108, T.dim, "small")
  local sub2
  I.q, sub2 = ui.input("inv_q", x + 16, cy + 124, fw - 32, 28, I.q, { filter = "number", placeholder = "ex. 700" })
  local known = S.matKind[I.mat] ~= nil
  local qty = tonumber(I.qty)
  local can = I.mat ~= "" and qty and qty > 0
  if not known and I.mat ~= "" and not sugOpen then ui.text("Matériau inconnu des données (sera quand même ajouté)", x + 16, cy + 158, T.warn, "small", fw - 32) end
  if ui.button("Ajouter", x + 16, cy + 178, fw - 32, 32, { disabled = not can, color = T.accent }) or (sub2 and can) then
    S.add_stack(I.mat, qty, tonumber(I.q) or 0)
    if I.fromCap then OCR.discard(I.fromCap); I.fromCap = nil end
    app.toast(L("Ajouté : ") .. Cr.qty(S.matKind[I.mat], qty) .. L(" de ") .. I.mat)
    I.qty, I.q = "", ""
  end
  ui.text("Astuce : le fichier data/inventaire.lua peut aussi être modifié à la main.", x + 16, cy + 220, T.dim, "small", fw - 32)
  I.draw_ocr(x, cy + 248, fw, h - (cy + 248 - y), app)
  -- suggestions (dessinées par-dessus)
  if sugOpen or submitted then
    local sug = suggestions(I.mat)
    if submitted and sug[1] then I.mat = sug[1] end
    for i, s in ipairs(sug) do
      local sy = cy + 44 + (i - 1) * 26
      ui.rect(x + 16, sy, fw - 32, 26, T.panel2)
      local hov = ui.hover(x + 16, sy, fw - 32, 26)
      if hov then ui.rect(x + 16, sy, fw - 32, 26, T.hover) end
      if hov and ui.state.pressed then I.mat = s; ui.state.focus = "inv_qty"; ui.state.focusTouched = true end
      ui.text(s, x + 24, sy + 4, T.text)
    end
  end

  -- liste : deux vues (inventaire / raffinages) pour que les commandes restent visibles
  local dx, dw = x + fw + 10, w - fw - 10
  if OCR.jobsNew then I.view = "jobs"; OCR.jobsNew = false end
  I.view = I.view or "inv"
  local nInv, nJobs = #S.inv, #Jobs.orders + #Jobs.pending_setups()
  local tw = math.floor((dw - 6) / 2)
  if ui.button(L("Mon inventaire") .. " (" .. nInv .. ")", dx, y, tw, 30, { active = I.view == "inv", font = "bold" }) then I.view = "inv" end
  local ready = 0
  for _, o in ipairs(Jobs.orders) do local r = Jobs.remaining(o); if r and r <= 0 then ready = ready + 1 end end
  if ui.button(L("Mes raffinages") .. " (" .. nJobs .. ")" .. (ready > 0 and ("  ·  ✓ " .. ready .. L(" prêt(s)")) or ""),
      dx + tw + 6, y, dw - tw - 6, 30, { active = I.view == "jobs", font = "bold", color = ready > 0 and T.ok or nil }) then I.view = "jobs" end
  y, h = y + 38, h - 38
  if I.view == "jobs" then
    I.draw_jobs(dx, y, dw, h, app)
    if nJobs == 0 then
      ui.wrap(L("Aucune commande de raffinage. Prends une capture de l'écran REFINEMENT CENTER (onglet des commandes) ")
        .. L("pendant que la surveillance des captures est active : la commande apparaît ici."), dx + 18, y + 40, dw - 36, T.dim)
    end
    return
  end
  cy = ui.panel(dx, y, dw, h, "Mon inventaire")
  I.filter = ui.input("inv_f", dx + 12, cy, dw - 24, 28, I.filter, { placeholder = "Filtrer…" })
  local hy = cy + 38
  ui.rect(dx + 8, hy, dw - 16, 24, T.panel2)
  local cols = { { "Matériau", 0 }, { "Quantité", 0.42 }, { "Qualité", 0.62 } }
  for _, c in ipairs(cols) do ui.text(c[1], dx + 14 + (dw - 16) * c[2], hy + 5, T.dim, "small") end
  local remove
  ui.scroll_begin("inv_list", dx + 8, hy + 24, dw - 16, h - (hy - y) - 32)
  local yy = hy + 24
  local total = 0
  for i, s in ipairs(S.inv) do
    if W.search_match(s.mat, I.filter) then
      local rw = dw - 16
      if i % 2 == 0 then ui.rect(dx + 8, yy, rw, 30, { 1, 1, 1, 0.02 }) end
      local ore = S.oreByName[s.mat]
      if ui.clicked(dx + 8, yy, rw * 0.4, 30) and ore then app.goto_ore(s.mat) end
      ui.text(s.mat, dx + 14, yy + 6, ore and ui.rarity[ore.rarity] or T.text, nil, rw * 0.4)
      local kind = S.matKind[s.mat]
      local step = 1
      local qx = dx + 8 + rw * 0.42
      if ui.button("−", qx, yy + 3, 24, 24) then s.qty = math.max(0, s.qty - step); S.save_inv() end
      ui.text(Cr.qty(kind, s.qty), qx + 26, yy + 6, T.text, nil, rw * 0.2 - 54, "center")
      if ui.button("+", qx + rw * 0.2 - 26, yy + 3, 24, 24) then s.qty = s.qty + step; S.save_inv() end
      local qq = dx + 8 + rw * 0.62
      ui.bar(qq, yy + 12, rw * 0.22, 6, s.q / 1000, s.q >= 900 and T.accent2 or T.accent)
      ui.text(s.q, qq + rw * 0.22 + 8, yy + 6, T.text, nil, 50)
      if ui.button("✕", dx + 8 + rw - 36, yy + 3, 28, 24, { color = T.bad }) then remove = i end
      if kind ~= "item" then total = total + s.qty end
      yy = yy + 30
    end
  end
  if #S.inv == 0 then ui.text("Inventaire vide.", dx + 16, yy + 8, T.dim); yy = yy + 30 end
  ui.scroll_end(yy - (hy + 24) + 4)
  if remove then table.remove(S.inv, remove); S.save_inv() end
  ui.text(L("Total : %s SCU"):format(ui.fmt(total, 2)), dx + dw - 200, y + 9, T.dim, "small", 186, "right")
end

return I
