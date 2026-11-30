-- Écran Route de minage : minerais manquants de la file -> nombre minimal de lieux à visiter
local ui = require("lib.ui")
local W = require("src.widgets")
local S = require("src.store")
local Route = require("src.route")
local Cr = require("src.screens.crafting")
local AH = require("src.aaronhalo")
local Ref = require("src.refining")
local L = require("lib.i18n").L
local T = ui.theme
local lg = love.graphics

local RS = { add = "", cacheKey = nil, result = nil, calRaw = "", calOut = "" }

local THR = { { 0, "aucun" }, { 0.01, "1 %" }, { 0.05, "5 %" }, { 0.10, "10 %" }, { 0.20, "20 %" }, { 0.35, "35 %" } }
local TYPEFR = { belt = "Ceinture", moon = "Lune", planet = "Planète", cave = "Grotte", cluster = "Amas",
  lagrange = "Lagrange", special = "Spécial", event = "Événement" }

local function cfg()
  local c = S.config.route
  if not c then
    c = { excluded = {}, extra = {}, methods = { ship = true, roc = true, fps = true }, systems = {}, thr = 0.01 }
    S.config.route = c
  end
  c.excluded = c.excluded or {}; c.extra = c.extra or {}; c.methods = c.methods or {}; c.systems = c.systems or {}
  c.prefer = c.prefer or {}
  return c
end

local function systems()
  local list, seen = {}, {}
  for _, l in ipairs(S.mining.locations) do
    if not seen[l.system] then seen[l.system] = true; list[#list + 1] = l.system end
  end
  table.sort(list, function(a, b) return (Route.SYSTEM_ORDER[a] or 9) < (Route.SYSTEM_ORDER[b] or 9) end)
  return list
end

-- Minerais manquants de la file de craft
local function queue_ores()
  local needs = S.needs(S.craft_queue())
  S.allocate(needs)
  local ores, other = {}, {}
  local byOre = {}
  for _, n in ipairs(needs) do
    if n.missing > 0 then
      if S.oreByName[n.mat] then
        local e = byOre[n.mat]
        if not e then e = { mat = n.mat, kind = n.kind, missing = 0, minQ = 0 }; byOre[n.mat] = e; ores[#ores + 1] = e end
        e.missing = e.missing + n.missing
        e.minQ = math.max(e.minQ, n.minQ)
      else
        other[#other + 1] = n
      end
    end
  end
  return ores, other
end

-- Choix du lieu pour un minerai : « auto » ou un lieu précis (imposé à la route)
local function loc_chooser(c, mat, x, y, w)
  local ore = S.oreByName[mat]
  if not ore then return false end
  local opts, seen = { { "", "Lieu : auto (le plus efficace)" } }, {}
  for _, l in ipairs(ore.locations or {}) do
    if not seen[l.name] and (c.systems[l.system] ~= false) and c.methods[l.method or ""] then
      seen[l.name] = true
      opts[#opts + 1] = { l.name, "★ " .. l.name .. " (" .. l.system .. ", " .. ui.pct(l.chance, 0) .. ")" }
    end
  end
  local cur = c.prefer[mat] or ""
  local found = false
  for _, o in ipairs(opts) do if o[1] == cur then found = true end end
  if not found then opts[#opts + 1] = { cur, "★ " .. cur .. L(" (hors filtres)") } end
  local nv, ch = ui.dropdown("loc_" .. mat, x, y, w, 22, opts, cur)
  if ch then c.prefer[mat] = (nv ~= "" and nv or nil) end
  return ch
end

local function chip(label, x, y, w, on, color)
  return ui.button((on and "● " or "○ ") .. ui.tr(label), x, y, w, 28, { active = on, color = on and (color or T.accent) or T.dim })
end

function RS.draw(x, y, w, h, app)
  local c = cfg()
  local lw = math.floor(w * 0.30)
  local cy = ui.panel(x, y, lw, h, "Minerais à récolter")
  local qOres, qOther = queue_ores()
  local selected = {}
  local changed = false

  ui.scroll_begin("route_left", x + 8, cy, lw - 16, h - (cy - y) - 8)
  local yy = cy
  ui.text("DEPUIS LA FILE DE CRAFT", x + 12, yy, T.dim, "small"); yy = yy + 18
  if #qOres == 0 then
    ui.text("Rien ne manque dans la file (ou file vide).", x + 14, yy, T.dim); yy = yy + 24
  end
  for _, e in ipairs(qOres) do
    local on = not c.excluded[e.mat]
    local ore = S.oreByName[e.mat]
    if ui.row(x + 8, yy, lw - 16, 26, false) then c.excluded[e.mat] = on or nil; changed = true; on = not on end
    ui.text(on and "☑" or "☐", x + 14, yy + 4, on and T.accent or T.dim)
    ui.text(e.mat, x + 36, yy + 4, on and (ore and ui.rarity[ore.rarity] or T.text) or T.dim, nil, lw * 0.32 - 4)
    local miss = L("manque ") .. Cr.qty(e.kind, e.missing) .. (e.minQ > 1 and (L("  ·  Q ≥ ") .. e.minQ) or "")
    ui.text(miss, x + 36 + lw * 0.32, yy + 5, T.dim, "small", lw * 0.68 - 50)
    if on and Ref.refined(e.mat, e.kind) then
      ui.text(L("miner env. ") .. Cr.qty("resource", Ref.raw_needed(e.mat, e.missing)) .. L(" brut"), x + 36 + (lw - 60) * 0.62 + 6, yy + 30,
        T.warn, "small", (lw - 60) * 0.38 + 10)
    end
    if on then
      selected[#selected + 1] = e.mat
      if loc_chooser(c, e.mat, x + 36, yy + 26, Ref.refined(e.mat, e.kind) and (lw - 60) * 0.62 or lw - 60) then changed = true end
      yy = yy + 26
    end
    yy = yy + 26
  end
  if #qOther > 0 then
    local t = {}
    for _, n in ipairs(qOther) do t[#t + 1] = n.mat end
    ui.text(L("Non minable (objets) : ") .. table.concat(t, ", "), x + 14, yy + 2, T.dim, "small", lw - 40)
    yy = yy + 22
  end

  yy = yy + 8
  ui.text("AJOUTÉS À LA MAIN", x + 12, yy, T.dim, "small"); yy = yy + 18
  local sub
  RS.add, sub = ui.input("route_add", x + 12, yy, lw - 32, 28, RS.add, { placeholder = "Ajouter un minerai…" })
  local addY = yy
  yy = yy + 34
  local rm
  for i, mat in ipairs(c.extra) do
    local ore = S.oreByName[mat]
    ui.text("☑", x + 14, yy + 4, T.accent)
    ui.text(mat, x + 36, yy + 4, ore and ui.rarity[ore.rarity] or T.text)
    if ui.button("✕", x + lw - 56, yy + 1, 28, 24, { color = T.bad }) then rm = i end
    selected[#selected + 1] = mat
    if loc_chooser(c, mat, x + 36, yy + 26, lw - 60) then changed = true end
    yy = yy + 52
  end
  if rm then table.remove(c.extra, rm); changed = true end

  yy = yy + 10
  ui.text("MÉTHODES", x + 12, yy, T.dim, "small"); yy = yy + 18
  local bw = math.floor((lw - 40) / 3)
  for i, k in ipairs({ "ship", "roc", "fps" }) do
    local lab, col = W.method(k)
    if chip(lab, x + 12 + (i - 1) * (bw + 4), yy, bw, c.methods[k], col) then c.methods[k] = not c.methods[k] or nil; changed = true end
  end
  yy = yy + 38
  ui.text("SYSTÈMES", x + 12, yy, T.dim, "small"); yy = yy + 18
  local sl = systems()
  local sw = math.floor((lw - 40) / math.max(1, #sl))
  for i, sname in ipairs(sl) do
    if c.systems[sname] == nil then c.systems[sname] = true end
    if chip(sname, x + 12 + (i - 1) * (sw + 4), yy, sw, c.systems[sname]) then c.systems[sname] = not c.systems[sname]; changed = true end
  end
  yy = yy + 38
  ui.text("PART MINIMALE DES ROCHES QUI CONTIENNENT LE MINERAI", x + 12, yy, T.dim, "small"); yy = yy + 18
  local nt, ch = ui.cycle(x + 12, yy, 160, 28, THR, c.thr, "Seuil : ")
  if ch then c.thr = nt; changed = true end
  ui.text("ignore les lieux où le minerai est trop rare", x + 182, yy + 7, T.dim, "small", lw - 210)
  yy = yy + 40

  -- raffinage : perte estimée
  ui.text("RAFFINAGE (PERTE ESTIMÉE)", x + 12, yy, T.dim, "small"); yy = yy + 18
  local rc = Ref.cfg()
  local nm, chm = ui.dropdown("ref_method", x + 12, yy, lw - 32, 24, Ref.method_options(), rc.method)
  if chm then rc.method = nm; changed = true end
  yy = yy + 30
  local ns, chs = ui.dropdown("ref_station", x + 12, yy, lw - 32, 24, Ref.station_options(), rc.station)
  if chs then rc.station = ns; changed = true end
  yy = yy + 30
  local nmg, chmg = ui.dropdown("ref_margin", x + 12, yy, lw - 32, 24, Ref.MARGINS, rc.margin)
  if chmg then rc.margin = nmg; changed = true end
  yy = yy + 30
  yy = yy + ui.wrap((L("Rendement utilisé : %d %% du brut + bonus de la raffinerie, puis la marge, arrondi vers le haut. ")
    .. L("Calibre avec un vrai raffinage pour plus de précision.")):format(math.floor(Ref.yield() * 100 + 0.5)), x + 12, yy, lw - 32, T.dim, "small") + 6
  ui.text("Mon raffinage :", x + 12, yy + 5, T.text, "small")
  RS.calRaw = ui.input("cal_raw", x + 108, yy, 70, 24, RS.calRaw, { filter = "number", placeholder = "brut" })
  ui.text("→", x + 182, yy + 3, T.dim)
  RS.calOut = ui.input("cal_out", x + 198, yy, 70, 24, RS.calOut, { filter = "number", placeholder = "obtenu" })
  if ui.button("Calibrer", x + 274, yy, lw - 294, 24, { font = "small", disabled = not (tonumber(RS.calRaw) and tonumber(RS.calOut)) }) then
    local ok, yv = Ref.calibrate(tonumber(RS.calRaw), tonumber(RS.calOut))
    if ok then app.toast(L("Rendement %s calibré : %d %%"):format(Ref.method().name, math.floor(yv * 100 + 0.5))); RS.calRaw, RS.calOut = "", "" end
    changed = true
  end
  yy = yy + 30
  if rc.yields[rc.method] then
    if ui.button("Revenir au rendement par défaut", x + 12, yy, lw - 32, 22, { font = "small" }) then Ref.reset_yield(); changed = true end
    yy = yy + 28
  end
  ui.scroll_end(yy - cy)

  -- suggestions d'ajout (par-dessus)
  if ui.state.focus == "route_add" or sub then
    local n = 0
    for _, o in ipairs(S.mining.ores) do
      if RS.add ~= "" and W.search_match(o.name, RS.add) then
        n = n + 1
        local sy = addY + 30 + (n - 1) * 26
        local hov = ui.hover(x + 12, sy, lw - 32, 26)
        ui.rect(x + 12, sy, lw - 32, 26, hov and T.hover or T.panel2)
        ui.text(o.name, x + 20, sy + 4, ui.rarity[o.rarity] or T.text)
        if (hov and ui.state.pressed) or (sub and n == 1) then
          local dup = false
          for _, m in ipairs(c.extra) do if m == o.name then dup = true end end
          if not dup then c.extra[#c.extra + 1] = o.name; changed = true end
          RS.add = ""; ui.state.focusTouched = true
          break
        end
        if n >= 6 then break end
      end
    end
  end
  if changed then S.save_config() end

  RS.plan(selected)

  RS.draw_result(x + lw + 10, y, w - lw - 10, h, app)
end

function RS.fmtsig(n)
  return (tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", ""))
end

function RS.badge(sig, x, y)
  ui.rect(x, y, 56, 20, { T.accent[1], T.accent[2], T.accent[3], 0.12 }, 4)
  ui.outline(x, y, 56, 20, T.accent, 3)
  ui.text(RS.fmtsig(sig), x, y + 3, T.accent, "small", 56, "center")
end

-- Roche à scanner pour trouver ce minerai à ce lieu (celle où il est principal d'abord)
function RS.rock_for(L, oreName, method)
  local list = L.deposits and L.deposits[method or ""]
  if not list then return nil end
  local best, bestScore
  for _, d in ipairs(list) do
    for _, p in ipairs(d.parts or {}) do
      if p.ore == oreName then
        local sc = (d.main == oreName and 10 or 0) + (d.share or 0)
        if not bestScore or sc > bestScore then best, bestScore = d, sc end
      end
    end
  end
  return best
end

function RS.row_h(L, o)
  local d = RS.rock_for(L, o.ore, o.method)
  if d and d.main ~= o.ore then return 40 end
  return 28
end

function RS.draw_result(dx, y, dw, h, app)
  local r = RS.result
  local cy = ui.panel(dx, y, dw, h, "Route théorique")
  if not r or RS.nOres == 0 then
    ui.wrap(L("Ajoute des plans dans la File de craft (ou des minerais à la main) : la route indiquera le plus petit ")
      .. L("nombre de lieux où l'on trouve tous les minerais qui te manquent."), dx + 16, cy + 6, dw - 32, T.dim)
    return
  end
  local covered = RS.nOres - #r.uncovered
  ui.text(L("%d arrêt%s pour %d minerai%s"):format(#r.stops, #r.stops > 1 and "s" or "", covered, covered > 1 and "s" or ""),
    dx + 16, cy, T.text, "big")
  ui.text(r.exact and "Solution minimale (recherche exhaustive)" or "Solution approchée (trop de combinaisons)",
    dx + 16, cy + 30, T.dim, "small")
  local yy0 = cy + 52
  if r.preferMissing and #r.preferMissing > 0 then
    ui.text(L("Lieu imposé ignoré (exclu par les filtres) : ") .. table.concat(r.preferMissing, ", "), dx + 16, yy0, T.warn, "small", dw - 32)
    yy0 = yy0 + 20
  end
  if #r.uncovered > 0 then
    ui.rect(dx + 12, yy0, dw - 24, 30, { T.bad[1], T.bad[2], T.bad[3], 0.14 }, 6)
    ui.text(L("Introuvable avec ces filtres : ") .. table.concat(r.uncovered, ", "), dx + 22, yy0 + 7, T.bad, nil, dw - 44)
    yy0 = yy0 + 38
  end

  ui.scroll_begin("route_stops", dx + 8, yy0, dw - 16, h - (yy0 - y) - 8)
  local yy = yy0
  local prevSys
  for i, st in ipairs(r.stops) do
    local loc = st.loc
    if loc.system ~= prevSys then
      if prevSys then
        ui.text(L("→ saut vers ") .. loc.system, dx + 40, yy + 2, T.accent2, "small"); yy = yy + 22
      end
      prevSys = loc.system
    end
    local ch = 70 + (#st.also > 0 and 20 or 0)
    for _, o in ipairs(st.ores) do ch = ch + RS.row_h(loc, o) end
    local ahH = AH.applies(loc) and (AH.height() + 12) or 0
    ch = ch + ahH
    ui.rect(dx + 12, yy, dw - 32, ch, T.panel2, 8)
    -- numéro
    ui.color(T.accent); lg.circle("fill", dx + 36, yy + 24, 14)
    ui.text(i, dx + 22, yy + 15, T.bg, "bold", 28, "center")
    if i < #r.stops then ui.rect(dx + 35, yy + ch, 2, 10, T.line) end
    local tw = ui.fonts.bold:getWidth(loc.name)
    local hovT = ui.hover(dx + 60, yy + 6, tw + 120, 20)
    ui.text(loc.name, dx + 62, yy + 8, hovT and T.accent or T.text, "bold", dw - 120)
    ui.text("voir le guide ›", dx + 70 + tw, yy + 10, hovT and T.accent or T.dim, "small")
    if ui.clicked(dx + 60, yy + 6, tw + 120, 20) then app.goto_loc(loc.name) end
    local how = require("src.loc_howto").text(loc.name)
    ui.text(loc.system .. "  ·  " .. ui.tr(TYPEFR[loc.type] or loc.type) .. (how and ("  ·  " .. how) or ""), dx + 62, yy + 27,
      how and T.accent2 or T.dim, "small")
    -- tableau façon guide de ressources : nom · signature · amas · ×1..×6 · méthode · part
    local cx = dx + 62
    local cName, cSig, cClu = cx, cx + dw * 0.14, cx + dw * 0.14 + 66
    local cMul = cClu + 104
    local cMeth = dx + dw - 150
    local mulW = math.floor((cMeth - cMul - 8) / 6)
    local hy = yy + 46
    for k = 1, 6 do ui.text(L("×") .. k, cMul + (k - 1) * mulW, hy, T.dim, "small", mulW - 8, "right") end
    ui.text("Méthode", cMeth, hy, T.dim, "small")
    ui.text("Part", cMeth + 66, hy, T.dim, "small", 54, "right")
    local oy = hy + 18
    for i, o in ipairs(st.ores) do
      local ore = S.oreByName[o.ore]
      local ml, mc = W.method(o.method)
      local rh = RS.row_h(loc, o)
      if i % 2 == 1 then ui.rect(dx + 52, oy - 4, dw - 76, rh, { 1, 1, 1, 0.03 }, 3) end
      ui.text((o.pinned and "★ " or "") .. o.ore, cName, oy, ore and ui.rarity[ore.rarity] or T.text, "bold", dw * 0.14 - 6)
      local d = RS.rock_for(loc, o.ore, o.method)
      if d and d.main ~= o.ore then
        ui.text(L("dans les roches de ") .. d.main, cName, oy + 18, T.dim, "small", dw * 0.19 + 170)
      end
      if d and d.sig then
        RS.badge(d.sig, cSig, oy - 1)
        if o.method == "ship" and d.sizeMin then
          local chip = ui.pct(d.clusterProb or 1, 0) .. " · " .. d.sizeMin .. ((d.sizeMax or d.sizeMin) ~= d.sizeMin and ("-" .. d.sizeMax) or "")
          ui.rect(cClu, oy - 1, 96, 20, T.panel, 4)
          ui.text(chip, cClu, oy + 2, T.dim, "small", 96, "center")
          for k = 1, 6 do
            local possible = (k >= d.sizeMin and k <= (d.sizeMax or d.sizeMin)) or (k == 1 and (d.clusterProb or 1) < 1)
            if possible then
              ui.text(RS.fmtsig(d.sig * k), cMul + (k - 1) * mulW, oy + 1, k == 1 and T.text or T.warn, nil, mulW - 8, "right")
            end
          end
        end
      end
      ui.text(ml, cMeth, oy + 1, mc, "small", 64)
      ui.text(ui.pct(o.chance, 0), cMeth + 66, oy, ore and ui.rarity[ore.rarity] or T.text, "bold", 54, "right")
      oy = oy + rh
    end
    if #st.also > 0 then
      ui.text(L("aussi présent : ") .. table.concat(st.also, ", "), dx + 62, oy, T.dim, "small", dw - 110)
      oy = oy + 20
    end
    if ahH > 0 then AH.draw("route_ah", dx + 52, oy + 4, dw - 76) end
    yy = yy + ch + 10
  end
  yy = yy + 6
  ui.wrap(L("Ordre suggéré par système puis type de lieu (les données ne donnent pas les distances). ")
    .. L("Le % = part des roches de ce lieu (et de cette méthode) qui contiennent le minerai : voir l'onglet Lieux pour les signatures à repérer au scanner."),
    dx + 16, yy, dw - 48, T.dim, "small")
  ui.scroll_end(yy - yy0 + 60)
end

-- calcul de la route (mis en cache) ; selected = minerais cochés
function RS.plan(selected)
  local c = cfg()
  local sl = systems()
  local key = table.concat(selected, ",") .. "|" .. tostring(c.thr)
  for _, k in ipairs({ "ship", "roc", "fps" }) do key = key .. (c.methods[k] and k or "") end
  for _, sname in ipairs(sl) do
    if c.systems[sname] == nil then c.systems[sname] = true end
    key = key .. (c.systems[sname] and sname or "")
  end
  for _, mat in ipairs(selected) do key = key .. "|" .. (c.prefer[mat] or "") end
  if key ~= RS.cacheKey or RS.src ~= S.mining then
    RS.cacheKey, RS.src = key, S.mining
    RS.result = Route.plan(S.mining, { ores = selected, methods = c.methods, systems = c.systems, thr = c.thr, prefer = c.prefer })
    RS.nOres = #selected
  end
  return RS.result
end

-- route actuelle sans passer par l'onglet (pour le scanner) : mêmes minerais que l'onglet Route
function RS.current()
  if not S.mining then return nil end
  local c = cfg()
  local qOres = queue_ores()
  local selected = {}
  for _, e in ipairs(qOres) do if not c.excluded[e.mat] then selected[#selected + 1] = e.mat end end
  for _, mat in ipairs(c.extra) do selected[#selected + 1] = mat end
  if #selected == 0 then return nil, {} end
  return RS.plan(selected), selected
end

return RS
