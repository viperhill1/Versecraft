-- Mesures de récupération (salvage) entrées par le joueur : RMC obtenu et temps par épave.
-- Le jeu ne donne pas le RMC par épave ni le temps de grattage : ce sont des mesures en jeu,
-- qu'on peut copier et coller pour les partager avec la communauté.
local ui = require("lib.ui")
local S = require("src.store")
local T = ui.theme
local W = require("src.widgets")
local Icons = require("src.icons")
local L = require("lib.i18n").L

local M = { form = {} }
local FILE = "mesures_salvage.lua"
local HEADER = "SCCompanion · salvage measurements v1"
local COLS = "wreck | RMC (SCU) | time | ship | scraper module | game version | date"

function M.list()
  if not M.data then
    local ok, t = pcall(S.loadfile, FILE)
    M.data = (ok and type(t) == "table") and t or {}
  end
  return M.data
end
local function save() S.savefile(FILE, M.list(), "Mesures de récupération (salvage)") end

-- "2:30", "1:02:30" ou un nombre de secondes
function M.parse_time(s)
  s = tostring(s or ""):gsub("%s", "")
  if s == "" then return nil end
  local h, m, sec = s:match("^(%d+):(%d+):(%d+)$")
  if h then return h * 3600 + m * 60 + sec end
  m, sec = s:match("^(%d+):(%d+)$")
  if m then return m * 60 + sec end
  local n = tonumber(s)
  return n and n > 0 and n or nil
end
local fmt_time
fmt_time = function(sec)
  sec = math.floor((sec or 0) + 0.5)
  local h, m, s = math.floor(sec / 3600), math.floor((sec % 3600) / 60), sec % 60
  if h > 0 then return ("%d:%02d:%02d"):format(h, m, s) end
  return ("%d:%02d"):format(m, s)
end
M.fmt_time = fmt_time

local function game_version()
  local v = (S.mining and S.mining.version) or ""
  return v:match("(%d+%.%d+%.%d+)") or "?"
end

local function key_of(e) return table.concat({ e.wreck, e.rmc, e.sec, e.ship, e.module or "", e.ver or "" }, "|"):lower() end

-- texte à partager (Discord, forum…) : une ligne par mesure, lisible et recollable
function M.export(rows)
  local out = { HEADER, COLS }
  for _, e in ipairs(rows) do
    out[#out + 1] = table.concat({ e.wreck, ui.fmt(e.rmc, 2), fmt_time(e.sec), e.ship or "?", e.module or "?", e.ver or "?", e.date or "?" }, " | ")
  end
  return table.concat(out, "\n")
end

-- colle des mesures partagées ; retourne (ajoutées, ignorées)
function M.import(text)
  local list = M.list()
  local seen = {}
  for _, e in ipairs(list) do seen[key_of(e)] = true end
  local added, skipped = 0, 0
  for line in tostring(text or ""):gmatch("[^\r\n]+") do
    local f = {}
    for part in (line .. "|"):gmatch("(.-)|") do f[#f + 1] = part:match("^%s*(.-)%s*$") end
    local rmc, sec = tonumber(((f[2] or ""):gsub(",", "."))), M.parse_time(f[3])
    if #f >= 3 and f[1] ~= "" and rmc and sec and rmc > 0 then
      local e = { wreck = f[1], rmc = rmc, sec = sec, ship = f[4] ~= "" and f[4] or nil, module = f[5] ~= "" and f[5] or nil,
        ver = f[6] ~= "" and f[6] or nil, date = f[7] ~= "" and f[7] or nil, shared = true }
      if seen[key_of(e)] then skipped = skipped + 1
      else list[#list + 1] = e; seen[key_of(e)] = true; added = added + 1 end
    end
  end
  if added > 0 then save() end
  return added, skipped
end

-- carte « Mesures de récupération » sous la fiche Récupération du configurateur
function M.card(ship, list, c, x, y, w, Sh)
  local heads = Sh.salvage_parts(list)
  if #heads == 0 then return y end
  local rows = M.list()
  local hh = 30 + 40 + 24 + 7 * 24 + 24 + 52
  local cy = y + 30
  ui.rect(x, y, w, hh, T.panel2, 6)
  ui.outline(x, y, w, hh, T.line, 6)
  Icons.draw("salvage", x + 16, y + 15, 7, T.accent)
  ui.text(ui.upper(L("Mesures de récupération")), x + 30, y + 7, T.accent, "small")
  ui.text("Le jeu ne donne pas le RMC par épave ni le temps : mesure-les en jeu et partage-les.", x + 260, y + 7, T.dim, "small", w - 272)
  -- formulaire : épave, RMC, temps (le vaisseau et le module actif sont pris de la configuration)
  local fm = M.form
  local act
  for _, h in ipairs(heads) do act = act or Sh.salv_active(h, c) end
  local modName = act and act.it and act.it.name or nil
  local bx = x + 12
  local function field(id, label, key, fw, ph)
    ui.text(label, bx, cy + 6, T.dim, "small")
    local tw = ui.fonts.small:getWidth(ui.tr(label)) + 6
    fm[key] = ui.input(id, bx + tw, cy, fw, 28, fm[key] or "", { placeholder = ph })
    bx = bx + tw + fw + 14
  end
  -- épave : choisie dans la liste des vaisseaux du jeu (+ noms déjà utilisés dans les mesures)
  ui.text("Épave", bx, cy + 6, T.dim, "small")
  bx = bx + ui.fonts.small:getWidth(ui.tr("Épave")) + 6
  local wopts, seen = { { "", L("Choisir le vaisseau…") } }, {}
  local names = {}
  for _, sp in ipairs((S.ships and S.ships.ships) or {}) do
    if sp.kind ~= "ground" and sp.name and not seen[sp.name] then seen[sp.name] = true; names[#names + 1] = sp.name end
  end
  for _, e in ipairs(rows) do if not seen[e.wreck] then seen[e.wreck] = true; names[#names + 1] = e.wreck end end
  table.sort(names, function(a, b) return a:lower() < b:lower() end)
  for _, nm in ipairs(names) do wopts[#wopts + 1] = { nm, nm } end
  local nv, ch = ui.dropdown("salv_wreck_dd", bx, cy, 220, 28, wopts, fm.wreck or "")
  if ch then fm.wreck = nv ~= "" and nv or nil end
  bx = bx + 234
  field("salv_rmc", "RMC (SCU)", "rmc", 60, "ex. 75")
  field("salv_time", "Temps", "time", 64, "ex. 2:30")
  local rmc, sec = tonumber(((fm.rmc or ""):gsub(",", "."))), M.parse_time(fm.time)
  local ok = (fm.wreck or "") ~= "" and rmc and rmc > 0 and sec
  if ui.button("Ajouter la mesure", bx, cy, 150, 28, { color = T.accent, disabled = not ok }) and ok then
    rows[#rows + 1] = { wreck = fm.wreck, rmc = rmc, sec = sec, ship = ship.name, module = modName, ver = game_version(), date = os.date("%Y-%m-%d") }
    save()
    fm.wreck, fm.rmc, fm.time = fm.wreck, "", ""
    M.msg = L("Mesure ajoutée.")
  end
  ui.text(L("Vaisseau : ") .. (ship.name or "?") .. L("  ·  module actif : ") .. (modName or "—"), x + 12, cy + 34, T.dim, "small", w - 24)
  -- liste des mesures
  local ty = cy + 56
  local r = W.table("salv_meas", x + 8, ty, w - 16, 7 * 24 + 24, {
    { label = "Épave", w = 0.17, text = function(e) return e.wreck end, sort = function(e) return e.wreck:lower() end },
    { label = "RMC", w = 60, align = "right", text = function(e) return ui.fmt(e.rmc, 2) end, sort = function(e) return e.rmc end },
    { label = "Temps", w = 64, align = "right", text = function(e) return fmt_time(e.sec) end, sort = function(e) return e.sec end },
    { label = "RMC / h", w = 76, align = "right", text = function(e) return ui.fmt(e.rmc / e.sec * 3600, 1), T.accent end,
      sort = function(e) return e.rmc / e.sec end, desc = true },
    { label = "Vaisseau", w = 0.2, text = function(e) return e.ship or "—", T.dim end, sort = function(e) return e.ship or "" end },
    { label = "Module", w = 0.2, text = function(e) return e.module or "—", T.dim end, sort = function(e) return e.module or "" end },
    { label = "Version", w = 70, text = function(e) return e.ver or "—", T.dim end, sort = function(e) return e.ver or "" end },
    { label = "Source", w = 70, text = function(e) return e.shared and L("partagée") or L("moi"), e.shared and T.accent2 or T.ok end,
      sort = function(e) return e.shared and 1 or 0 end },
  }, rows, { selected = function(e) return e == M.sel end })
  if r then M.sel = (M.sel == r) and nil or r end
  -- actions
  local by = y + hh - 38
  bx = x + 12
  if ui.button("Copier pour partager", bx, by, 180, 28, { color = T.accent2, disabled = #rows == 0 }) and #rows > 0 then
    love.system.setClipboardText(M.export(rows))
    M.msg = L("Copié : colle-le sur Discord ou le forum.")
  end
  bx = bx + 188
  if ui.button("Coller des mesures partagées", bx, by, 230, 28) then
    local a, sk = M.import(love.system.getClipboardText() or "")
    M.msg = a > 0 and (a .. L(" mesure(s) ajoutée(s)") .. (sk > 0 and (", " .. sk .. L(" déjà présente(s)")) or ""))
      or (sk > 0 and L("Ces mesures sont déjà dans ta liste.") or L("Aucune mesure trouvée dans le presse-papiers."))
  end
  bx = bx + 238
  if M.sel and ui.button("Supprimer la mesure choisie", bx, by, 220, 28, { color = T.warn }) then
    for i, e in ipairs(rows) do if e == M.sel then table.remove(rows, i); break end end
    M.sel = nil; save(); M.msg = L("Mesure supprimée.")
  end
  if M.msg then ui.text(M.msg, x + w - 12 - 340, by + 6, T.dim, "small", 340, "right") end
  return y + hh + 10
end

------------------------------------------------------------------------ calculateur d'opération
-- moyenne des mesures pour une épave : d'abord celles de ce vaisseau, sinon toutes
function M.average(wreck, shipName)
  local function avg(filter)
    local n, r, t = 0, 0, 0
    for _, e in ipairs(M.list()) do
      if e.wreck:lower() == wreck:lower() and filter(e) then n, r, t = n + 1, r + e.rmc, t + e.sec end
    end
    if n > 0 then return { n = n, rmc = r / n, sec = t / n } end
  end
  local a = avg(function(e) return e.ship == shipName end)
  if a then a.scope = "ship"; return a end
  a = avg(function() return true end)
  if a then a.scope = "all" end
  return a
end

-- meilleur prix de vente du RMC (UEX), avec le nom du terminal
function M.best_price()
  local sh = S.shops
  local l = sh and sh.commodities and sh.commodities.RMC
  if l and l[1] then
    local t = sh.terminals and sh.terminals[l[1].t]
    return l[1].p, t and t.name
  end
end

-- le calcul : solo (on retourne vendre quand le stockage est plein) ou avec un transporteur
function M.compute(k)
  local N = math.max(1, math.floor(k.n or 1))
  local total = N * k.rmc
  local scrape = N * k.sec + (N - 1) * k.between * 60
  local fills = math.max(1, math.ceil(total / math.max(0.1, k.cap) - 1e-9))
  local solo = { total = total, trips = fills,
    time = scrape + (fills - 1) * (2 * k.station + k.sell) * 60 + (k.station + k.sell) * 60, players = math.max(1, k.p1) }
  local hauls = math.max(1, math.ceil(total / math.max(0.1, k.hcap) - 1e-9))
  local team = { total = total, trips = hauls, transfers = fills,
    time = scrape + fills * k.transfer * 60 + (k.station + k.sell) * 60, players = math.max(1, k.p2) }
  for _, r in ipairs({ solo, team }) do
    r.rmcH = total / r.time * 3600
    r.gross = total * (k.price or 0)
    r.perH = r.gross / r.time * 3600
    r.perPlayer = r.perH / r.players
  end
  return solo, team
end

function M.calc_card(ship, list, c, x, y, w, Sh)
  local heads, storage = Sh.salvage_parts(list)
  if #heads == 0 then return y end
  S.config.salvCalc = S.config.salvCalc or {}
  local k = S.config.salvCalc
  local hh = 30 + 3 * 36 + 26 + 9 * 22 + 40
  ui.rect(x, y, w, hh, T.panel2, 6)
  ui.outline(x, y, w, hh, T.line, 6)
  Icons.draw("salvage", x + 16, y + 15, 7, T.accent)
  ui.text(ui.upper(L("Calculateur d'opération")), x + 30, y + 7, T.accent, "small")
  -- épave : choisie parmi les mesures
  local wl, seen = {}, {}
  for _, e in ipairs(M.list()) do
    if not seen[e.wreck:lower()] then seen[e.wreck:lower()] = true; wl[#wl + 1] = { e.wreck, e.wreck } end
  end
  table.sort(wl, function(a, b) return a[1]:lower() < b[1]:lower() end)
  table.insert(wl, 1, { "", L("Épave (selon tes mesures)…") })
  local cy = y + 34
  local nv, ch = ui.dropdown("salv_calc_wreck", x + 12, cy, 230, 28, wl, k.wreck or "")
  if ch then k.wreck = nv ~= "" and nv or nil; k.rmc, k.time = nil, nil; S.save_config() end
  local av = k.wreck and M.average(k.wreck, ship.name)
  local price, where = M.best_price()
  -- champs : une valeur vide prend la valeur par défaut (mesures, stockage du vaisseau, UEX)
  local function field(id, label, key, fx, fy, fw, def)
    ui.text(label, fx, fy + 6, T.dim, "small")
    local tw = ui.fonts.small:getWidth(ui.tr(label)) + 6
    local v = ui.input(id, fx + tw, fy, fw, 28, k[key] or "", { placeholder = def and tostring(def) or "—" })
    if v ~= (k[key] or "") then k[key] = v ~= "" and v or nil; S.save_config() end
    return fx + tw + fw + 16
  end
  local defRmc = av and ui.fmt(av.rmc, 1)
  local defTime = av and M.fmt_time(av.sec)
  local bx = x + 252
  bx = field("sc_n", "Nombre d'épaves", "n", bx, cy, 44, 5)
  bx = field("sc_rmc", "RMC / épave", "rmc", bx, cy, 60, defRmc)
  bx = field("sc_time", "Temps / épave", "time", bx, cy, 64, defTime)
  cy = cy + 36
  bx = x + 12
  bx = field("sc_between", "Entre épaves (min)", "between", bx, cy, 40, 3)
  bx = field("sc_station", "Station, aller (min)", "station", bx, cy, 40, 5)
  bx = field("sc_sell", "Vente (min)", "sell", bx, cy, 40, 2)
  bx = field("sc_cap", "Capacité avant retour (SCU)", "cap", bx, cy, 56, storage)
  cy = cy + 36
  bx = x + 12
  bx = field("sc_price", "Prix RMC (aUEC/SCU)", "price", bx, cy, 70, price)
  bx = field("sc_hcap", "Transporteur (SCU)", "hcap", bx, cy, 56, 576)
  bx = field("sc_transfer", "Transfert (min)", "transfer", bx, cy, 40, 2)
  bx = field("sc_p1", "Joueurs solo", "p1", bx, cy, 30, 1)
  bx = field("sc_p2", "Joueurs avec transp.", "p2", bx, cy, 30, 2)
  cy = cy + 36
  local src
  if av then
    src = L("Basé sur ") .. av.n .. L(av.scope == "ship" and " mesure(s) avec ce vaisseau" or " mesure(s), tous vaisseaux")
  else
    src = L("Choisis une épave mesurée, ou entre le RMC et le temps par épave.")
  end
  if price then src = src .. L("  ·  meilleur prix RMC (UEX) : ") .. ui.fmt(price, 0) .. (where and (" · " .. where) or "") end
  if not price and not k.price then src = src .. L("  ·  entre le prix du RMC (ou fais « Mettre à jour » pour le prix UEX)") end
  ui.text(src, x + 12, cy, T.dim, "small", w - 24)
  cy = cy + 24
  -- valeurs utilisées
  local function num(key, def) local v = tonumber(((k[key] or ""):gsub(",", "."))); return v or def end
  local rmc = num("rmc", av and av.rmc)
  local sec = (k.time and M.parse_time(k.time)) or (av and av.sec)
  if not rmc or not sec then
    ui.text("Il manque le RMC et le temps par épave.", x + 12, cy + 10, T.warn, "normal")
    return y + hh + 10
  end
  local solo, team = M.compute({ n = num("n", 5), rmc = rmc, sec = sec, between = num("between", 3), station = num("station", 5),
    sell = num("sell", 2), cap = num("cap", storage > 0 and storage or 1), price = num("price", price or 0),
    hcap = num("hcap", 576), transfer = num("transfer", 2), p1 = num("p1", 1), p2 = num("p2", 2) })
  local lw, cw2 = math.floor(w * 0.34), math.floor((w - 24 - w * 0.34) / 2)
  ui.text("SOLO", x + 12 + lw, cy, T.accent, "small", cw2 - 10, "right")
  ui.text(L("AVEC TRANSPORTEUR"), x + 12 + lw + cw2, cy, T.accent2, "small", cw2 - 10, "right")
  cy = cy + 22
  local best = team.perPlayer > solo.perPlayer and 2 or 1
  local rowsDef = {
    { "RMC total", function(r) return ui.fmt(r.total, 1) .. " SCU" end },
    { "Retours à la station", function(r) return tostring(r.trips) .. (r.transfers and (L(" (") .. r.transfers .. L(" transferts)")) or "") end },
    { "Temps total", function(r) return M.fmt_time(r.time) end },
    { "RMC / heure", function(r) return ui.fmt(r.rmcH, 1) .. " SCU" end },
    { "Revenu brut", function(r) return ui.fmt(r.gross, 0) .. " aUEC" end },
    { "aUEC / heure", function(r) return ui.fmt(r.perH, 0) end },
    { "Joueurs", function(r) return tostring(r.players) end },
    { "aUEC / heure par joueur", function(r) return ui.fmt(r.perPlayer, 0) end, true },
  }
  for i, rd in ipairs(rowsDef) do
    if i % 2 == 0 then ui.rect(x + 8, cy - 2, w - 16, 22, T.bg, 3) end
    ui.text(rd[1], x + 14, cy + 2, rd[3] and T.text or T.dim, rd[3] and "bold" or "small", lw - 8)
    for j, r in ipairs({ solo, team }) do
      local col = (rd[3] and j == best) and T.ok or T.text
      ui.text(rd[2](r), x + 12 + lw + (j - 1) * cw2, cy + 2, col, rd[3] and "bold" or "small", cw2 - 10, "right")
    end
    cy = cy + 22
  end
  ui.text("Estimation : grattage + déplacements entre épaves + retours à la station. Les attentes, combats et interruptions ne sont pas comptés.",
    x + 12, y + hh - 22, T.dim, "small", w - 24)
  return y + hh + 10
end

return M
