-- Écran Scanner : lecture en direct de la signature affichée par le scanner du jeu
local ui = require("lib.ui")
local S = require("src.store")
local SC = require("src.scanlive")
local tl = require("lib.i18n").L
local T = ui.theme
local lg = love.graphics

local P = {}

local METHODS = { { "ship", "Vaisseau" }, { "roc", "ROC" }, { "fps", "À pied" }, { "all", "Toutes" } }
local INV = { { 2, "HUD de Star Citizen (conseillé)" }, { 1, "Texte clair sur fond sombre" }, { 0, "Texte foncé sur fond clair" } }
local TH = { { 0.4, "Contraste : bas" }, { 0.5, "Contraste : moyen" }, { 0.6, "Contraste : haut" }, { 0.75, "Contraste : très haut" } }
local MS = { { 500, "Lecture : 2 fois / s" }, { 1000, "Lecture : 1 fois / s" }, { 2000, "Lecture : toutes les 2 s" } }
local OPOS = { { "follow", "À côté du nombre" }, { "below", "Sous la zone" }, { "right", "À droite de la zone" }, { "above", "Au-dessus de la zone" } }
local FS = { { 14, "Texte : petit" }, { 18, "Texte : moyen" }, { 24, "Texte : grand" }, { 30, "Texte : très grand" } }

local function changed() S.save_config(); SC.reset_table(); if SC.running then SC.write_zone() end end

local function settings(x, y, w, h, app)
  local c = SC.cfg()
  local cy = ui.panel(x, y, w, h, "Scanner de signatures")
  local bx, bw = x + 14, w - 28
  ui.wrap(tl("L'app lit en direct le nombre affiché par le scanner du jeu et te dit ce que c'est : « 7 080 → 2 × Beryl ». ")
    .. tl("Seulement les pixels de l'écran : rien n'est envoyé au jeu."), bx, cy, bw, T.dim, "small")
  cy = cy + 58

  ui.text("1. Zone à lire", bx, cy, T.accent, "bold"); cy = cy + 24
  local wait = SC.snapWait and math.max(0, math.ceil(SC.DELAY - SC.snapWait))
  local lbl = wait and (wait > 0 and tl("Retourne dans le jeu : capture dans %d s…"):format(wait) or tl("Capture…"))
    or tl("Capturer l'écran et dessiner la zone")
  local hw0 = math.floor((bw - 6) / 2)
  if ui.button("Zone du scanner (conseillé)", bx, cy, hw0, 30, { color = T.ok, font = "small" }) and not SC.snapWait then SC.preset_center() end
  if ui.button(SC.presetCenter and tl("Capture…") or (wait and lbl or tl("Dessiner la zone…")), bx + hw0 + 6, cy, bw - hw0 - 6, 30,
      { color = wait and T.ok or T.accent, font = "small" }) and not SC.snapWait then SC.snap() end
  cy = cy + 34
  -- plusieurs écrans : celui du jeu (trouvé tout seul si Star Citizen tourne) ou un écran choisi
  if SC.screens and #SC.screens > 1 then
    local so = {}
    for i, r in ipairs(SC.screens) do so[#so + 1] = { i, tl("Écran ") .. i .. "  (" .. r.w .. " × " .. r.h .. ")" } end
    local nv, chs = ui.cycle(bx, cy, bw, 26, so, c.screen or 1, "Si le jeu n'est pas trouvé : ")
    if chs then c.screen = nv; S.save_config() end
    cy = cy + 30
  end
  ui.wrap(tl("La signature s'affiche toujours au même endroit, au-dessus du réticule : le bouton conseillé prend cette zone. Sinon, dessine la tienne (ouvre le scanner dans le jeu : la photo est prise 5 s après le clic)."),
    bx, cy, bw, T.dim, "small")
  cy = cy + 56
  ui.text(c.w and (tl("Zone : ") .. c.x .. ", " .. c.y .. "  ·  " .. c.w .. " × " .. c.h .. " px") or tl("Aucune zone choisie"),
    bx, cy, c.w and T.text or T.warn, "small", bw)
  cy = cy + 28

  ui.text("2. Où tu mines", bx, cy, T.accent, "bold"); cy = cy + 24
  local rt = SC.route()
  local opts = {}
  if rt then
    opts[#opts + 1] = { "@route", tl("Route de minage : ") .. #rt.stops .. tl(" arrêt(s)") }
    for i, nm in ipairs(rt.stops) do opts[#opts + 1] = { nm, tl("Route · ") .. i .. ". " .. nm } end
  end
  opts[#opts + 1] = { "*", "Tous les lieux" }
  for _, l in ipairs(S.mining and S.mining.locations or {}) do opts[#opts + 1] = { l.name, l.name .. "  (" .. l.system .. ")" } end
  local nv, ch = ui.dropdown("scan_loc", bx, cy, bw, 28, opts, SC.loc_mode() or "*")
  if ch then c.loc = (nv ~= "*") and nv or nil; c.locSet = true; changed() end
  cy = cy + 30
  if SC.loc_mode() == "@route" and rt then
    ui.wrap(table.concat(rt.stops, " · "), bx, cy, bw, T.accent2, "small"); cy = cy + 18
  elseif not rt then
    ui.text("Astuce : avec une route de minage, l'app prend ses lieux toute seule.", bx, cy, T.dim, "small", bw); cy = cy + 18
  end
  cy = cy + 8
  local m, ch2 = ui.cycle(bx, cy, bw, 28, METHODS, c.method, "Méthode : ")
  if ch2 then c.method = m; changed() end
  cy = cy + 40

  ui.text("3. Lecture", bx, cy, T.accent, "bold"); cy = cy + 24
  local v
  v, ch = ui.cycle(bx, cy, bw, 28, INV, c.inv); if ch then c.inv = v; changed() end
  cy = cy + 32
  local hw = math.floor((bw - 6) / 2)
  v, ch = ui.cycle(bx, cy, hw, 28, TH, c.th); if ch then c.th = v; changed() end
  v, ch = ui.cycle(bx + hw + 6, cy, bw - hw - 6, 28, MS, c.ms); if ch then c.ms = v; changed() end
  cy = cy + 40

  ui.text("4. Affichage", bx, cy, T.accent, "bold"); cy = cy + 24
  if ui.button((c.overlay and "☑ " or "☐ ") .. tl("Overlay au-dessus du jeu"), bx, cy, bw, 28, { align = "left", active = c.overlay }) then
    c.overlay = not c.overlay; changed()
  end
  cy = cy + 32
  if c.overlay then
    v, ch = ui.cycle(bx, cy, hw, 28, OPOS, c.opos); if ch then c.opos = v; changed() end
    v, ch = ui.cycle(bx + hw + 6, cy, bw - hw - 6, 28, FS, c.fs); if ch then c.fs = v; changed() end
    cy = cy + 32
  end
  ui.text("Le résultat s'affiche aussi toujours ici, à droite.", bx, cy, T.dim, "small", bw)
  cy = cy + 30

  if SC.running then
    if ui.button("■  Arrêter la lecture", bx, cy, bw, 38, { color = T.bad, font = "bold" }) then SC.stop() end
  else
    if ui.button("▶  Démarrer la lecture en direct", bx, cy, bw, 38, { color = T.ok, font = "bold" }) then SC.start() end
  end
  cy = cy + 46
  if SC.status then ui.wrap(tl(SC.status), bx, cy, bw, SC.status:find("ERREUR") and T.bad or T.accent2, "small"); cy = cy + 36 end
  ui.wrap(tl("Le jeu doit être en mode « Fenêtré sans bordure » (Borderless) : en plein écran, Windows ne laisse ni lire l'écran ni afficher l'overlay."),
    bx, y + h - 52, bw, T.dim, "small")
end

-- Choix de la zone : on dessine un rectangle sur la photo de l'écran
local function selector(x, y, w, h)
  local cy = ui.panel(x, y, w, h, "Dessine un rectangle autour du nombre de signature")
  local img, b = SC.snapImg, SC.snapBounds
  local iw, ih = img:getDimensions()
  local aw, ah = w - 24, h - (cy - y) - 52
  local s = math.min(aw / iw, ah / ih)
  local ox, oy = x + 12 + math.floor((aw - iw * s) / 2), cy
  ui.color({ 1, 1, 1, 1 })
  lg.draw(img, ox, oy, 0, s, s)
  local st = ui.state
  local inside = ui.hover(ox, oy, iw * s, ih * s)
  if st.pressed and inside then P.drag = { st.mx, st.my, st.mx, st.my } end
  if P.drag and st.down then P.drag[3], P.drag[4] = st.mx, st.my end
  local d = P.drag
  if d then
    local x1, y1 = math.min(d[1], d[3]), math.min(d[2], d[4])
    local x2, y2 = math.max(d[1], d[3]), math.max(d[2], d[4])
    ui.rect(x1, y1, x2 - x1, y2 - y1, { 1, 0.6, 0.15, 0.18 })
    ui.outline(x1, y1, x2 - x1, y2 - y1, T.accent, 0, 1)
    if st.released then
      P.drag = nil
      if x2 - x1 > 4 and y2 - y1 > 4 then
        local c = SC.cfg()
        c.x = math.floor((x1 - ox) / s + (b and b.x or 0))
        c.y = math.floor((y1 - oy) / s + (b and b.y or 0))
        c.w = math.max(8, math.floor((x2 - x1) / s))
        c.h = math.max(8, math.floor((y2 - y1) / s))
        S.save_config()
        if SC.running then SC.write_zone() end
        SC.selecting = false
        SC.status = "Zone enregistrée. Clique « Démarrer la lecture en direct »."
      end
    end
  end
  -- zone actuelle
  local c = SC.cfg()
  if c.w and not d then
    local zx, zy = ox + (c.x - (b and b.x or 0)) * s, oy + (c.y - (b and b.y or 0)) * s
    ui.outline(zx, zy, c.w * s, c.h * s, T.ok, 0, 1)
  end
  ui.text("Astuce : ouvre le scanner dans le jeu avant de capturer, pour voir où le nombre s'affiche. Garde une marge autour du nombre.",
    x + 14, y + h - 40, T.dim, "small", w - 200)
  if ui.button("Annuler", x + w - 130, y + h - 44, 116, 30) then SC.selecting = false end
end

local function result(x, y, w, h, app)
  local cy = ui.panel(x, y, w, h, "Résultat en direct")
  local bx, bw = x + 16, w - 32
  local r = SC.last
  if not SC.running and not r then
    ui.wrap(tl("1. Clique « Capturer l'écran et dessiner la zone » pendant que le scanner du jeu affiche une signature, puis entoure le nombre. ")
      .. tl("2. Choisis le lieu où tu mines. 3. Clique « Démarrer la lecture en direct » et retourne dans le jeu."), bx, cy + 10, bw, T.text)
  end
  if r then
    ui.text(SC.grp(r.n), bx, cy + 4, T.accent, "huge")
    local yy = cy + 64
    if #r.cands == 0 then
      ui.text("Aucune roche connue avec cette signature ici. Vérifie le lieu et la méthode.", bx, yy, T.warn, nil, bw)
      yy = yy + 30
    end
    for i, cd in ipairs(r.cands) do
      if i > 5 then break end
      local ore = (not cd.salvage) and S.oreByName and S.oreByName[cd.ore]
      local col = ore and ui.rarity[ore.rarity] or T.text
      ui.text((i == 1 and "" or tl("ou ")) .. SC.describe(cd, tl), bx, yy, col, i == 1 and "big" or "medium", bw - 200)
      if not cd.salvage then
        ui.text(SC.grp(cd.sig) .. (cd.k > 1 and (" × " .. cd.k) or ""), bx + bw - 190, yy + (i == 1 and 6 or 2), T.dim, "small", 190, "right")
      end
      yy = yy + (i == 1 and 38 or 28)
    end
  end
  -- ce que l'OCR voit
  local py = y + h - 170
  ui.text("Ce que l'app voit", bx, py, T.dim, "small")
  if SC.viewImg then
    local iw, ih = SC.viewImg:getDimensions()
    local s = math.min((bw * 0.5) / iw, 110 / ih)
    ui.color({ 1, 1, 1, 1 }); lg.draw(SC.viewImg, bx, py + 20, 0, s, s)
    ui.outline(bx, py + 20, iw * s, ih * s, T.line or T.dim, 0, 1)
  end
  local tx = bx + bw * 0.55
  ui.text(tl("Texte lu : ") .. (SC.raw ~= "" and SC.raw:gsub("\n", " / ") or "—"), tx, py, T.text, "small", bw * 0.45)
  if SC.ms then ui.text(tl("Lecture en ") .. SC.ms .. " ms", tx, py + 20, T.dim, "small", bw * 0.45) end
  -- historique
  local hy = py + 46
  for i, hh in ipairs(SC.history) do
    if hy > y + h - 16 or i > 5 then break end
    ui.text(os.date("%H:%M:%S", hh.t) .. "  " .. SC.grp(hh.n) .. "  →  " .. SC.describe(hh.cands[1], tl), tx, hy, T.dim, "small", bw * 0.45)
    hy = hy + 18
  end
end

function P.draw(x, y, w, h, app)
  local lw = math.min(400, math.floor(w * 0.34))
  settings(x, y, lw, h, app)
  if SC.selecting and SC.snapImg then selector(x + lw + 10, y, w - lw - 10, h)
  else result(x + lw + 10, y, w - lw - 10, h, app) end
end

return P
