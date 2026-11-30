-- Écran Lieux : lieux de minage et leur composition
local ui = require("lib.ui")
local AH = require("src.aaronhalo")
local W = require("src.widgets")
local S = require("src.store")
local tl = require("lib.i18n").L
local T = ui.theme

local L = { q = "", sel = nil, system = "all" }

local TYPEFR = { belt = "Ceinture", moon = "Lune", planet = "Planète", cave = "Grotte", cluster = "Amas",
  lagrange = "Lagrange", special = "Spécial", event = "Événement" }

function L.draw(x, y, w, h, app)
  local m = S.mining
  local lw = math.floor(w * 0.32)
  local cy = ui.panel(x, y, lw, h, "Lieux de minage")
  local systems = { { "all", "Tous" } }
  local seen = {}
  for _, l in ipairs(m.locations) do
    if not seen[l.system] then seen[l.system] = true; systems[#systems + 1] = { l.system, l.system } end
  end
  L.system = ui.cycle(x + 12, cy, 170, 28, systems, L.system, "Système : ")
  L.q = ui.input("loc_q", x + 190, cy, lw - 202, 28, L.q, { placeholder = "Lieu ou minerai…" })
  local rows = {}
  for _, l in ipairs(m.locations) do
    if L.system == "all" or l.system == L.system then
      local hit = W.search_match(l.name, L.q)
      if not hit then for _, a in ipairs(l.ores) do if W.search_match(a.ore, L.q) then hit = true; break end end end
      if hit then rows[#rows + 1] = l end
    end
  end
  local r = W.table("locs", x + 8, cy + 38, lw - 16, h - (cy - y) - 46, {
    { label = "Lieu", w = 0.5, text = function(l) return l.name end, sort = function(l) return l.name end },
    { label = "Système", w = 0.2, text = function(l) return l.system end, sort = function(l) return l.system end },
    { label = "Type", w = 0.22, text = function(l) return TYPEFR[l.type] or l.type, T.dim end, sort = function(l) return l.type end },
    { label = "Min.", w = 0.1, align = "right", text = function(l) return #l.ores end, sort = function(l) return #l.ores end },
  }, rows, { selected = function(l) return l == L.sel end })
  if r then L.sel = r end

  local dx, dw = x + lw + 10, w - lw - 10
  if not L.sel and rows[1] then L.sel = rows[1] end
  L.draw_detail(dx, y, dw, h, app)
end

local METHOD_TITLE = { ship = "Minage en vaisseau", roc = "Minage en véhicule (ROC)", fps = "Minage à pied" }
local SIG_COLS = 6

local function fmtsig(n)
  if not n then return "" end
  return tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", "")
end

function L.draw_detail(dx, y, dw, h, app)
  local cy = ui.panel(dx, y, dw, h, "Guide du lieu")
  local l = L.sel
  if not l then ui.text("Sélectionne un lieu.", dx + 16, cy + 10, T.dim); return end
  ui.text(l.name, dx + 16, cy, T.text, "big", dw - 260)
  local f = ui.fonts.big
  local bx = dx + 24 + math.min(f:getWidth(l.name), dw - 260)
  ui.rect(bx, cy + 4, 70, 22, T.sel, 4)
  ui.text(l.system, bx, cy + 7, T.accent, "small", 70, "center")
  ui.text(TYPEFR[l.type] or l.type, bx + 80, cy + 7, T.dim, "small")
  local how = require("src.loc_howto").text(l.name)
  if how then
    local tw = ui.fonts.small:getWidth(ui.tr(TYPEFR[l.type] or l.type))
    ui.text(tl("Aller à : ") .. how, bx + 96 + tw, cy + 7, T.accent2, "small", dx + dw - (bx + 96 + tw) - 12)
  end
  ui.rect(dx + 12, cy + 34, dw - 24, 26, { T.accent2[1], T.accent2[2], T.accent2[3], 0.10 }, 4)
  ui.text("Note : une signature de 2 000 au scanner = salvage (épave ou débris), pas du minage. Non affichée ici.",
    dx + 22, cy + 39, T.accent2, "small", dw - 44)

  local top = cy + 70
  ui.scroll_begin("loc_guide", dx + 8, top, dw - 16, h - (top - y) - 8)
  local yy = top
  if AH.applies(l) then
    yy = yy + AH.draw("loc_ah", dx + 10, yy, dw - 36) + 14
  end
  -- colonnes
  local cName, cShare, cSig, cClu = dx + 18, dx + 18 + dw * 0.16, dx + 18 + dw * 0.275, dx + 18 + dw * 0.365
  local cMul = dx + 18 + dw * 0.47
  local mulW = math.floor((dw * 0.50) / SIG_COLS)
  local any = false
  for _, meth in ipairs({ "ship", "roc", "fps" }) do
    local list = l.deposits and l.deposits[meth]
    if list and #list > 0 then
      any = true
      local _, mc = W.method(meth)
      ui.rect(dx + 10, yy, dw - 36, 30, T.panel2, 4)
      ui.rect(dx + 10, yy, 4, 30, mc)
      ui.text(METHOD_TITLE[meth], dx + 22, yy + 7, mc, "bold")
      local gs = l.groupShare and l.groupShare[meth]
      if gs then
        ui.text(ui.pct(gs, 1), dx + dw - 330, yy + 6, mc, "bold", 90, "right")
        ui.text("des gisements du lieu", dx + dw - 236, yy + 9, T.dim, "small", 150)
      end
      ui.text(#list .. tl(" type") .. (#list > 1 and "s" or "") .. tl(" de roche"), dx + dw - 200 + (gs and 60 or 0), yy + 9, T.dim, "small", 124, "right")
      yy = yy + 34
      -- en-tête
      ui.text("Roche", cName, yy, T.dim, "small")
      ui.text("Part", cShare, yy, T.dim, "small")
      if gs then ui.text("réelle", cShare + dw * 0.05, yy, T.dim, "small") end
      ui.text("Signature", cSig, yy, T.dim, "small")
      ui.text("Amas", cClu, yy, T.dim, "small")
      if meth == "ship" then for k = 1, SIG_COLS do ui.text(tl("×") .. k, cMul + (k - 1) * mulW, yy, T.dim, "small", mulW - 6, "right") end end
      yy = yy + 18
      for i, d in ipairs(list) do
        local ore = S.oreByName[d.main]
        local rh = 44
        if i % 2 == 0 then ui.rect(dx + 10, yy, dw - 36, rh, { 1, 1, 1, 0.025 }) end
        if ui.row(dx + 10, yy, dw - 36, rh, false) and ore then app.goto_ore(d.main) end
        ui.text(d.name, cName, yy + 4, ore and ui.rarity[ore.rarity] or T.text, "bold", dw * 0.155)
        ui.text(ui.pct(d.share, 0), cShare, yy + 5, T.text, nil, dw * 0.05)
        -- chance réelle : part dans la méthode × part de la méthode au lieu
        if gs then ui.text(ui.pct(d.share * gs, 1), cShare + dw * 0.05, yy + 6, T.dim, "small", dw * 0.06) end
        if d.sig then
          local sw = 62
          ui.rect(cSig, yy + 3, sw, 20, { T.accent[1], T.accent[2], T.accent[3], 0.12 }, 4)
          ui.outline(cSig, yy + 3, sw, 20, T.accent, 3)
          ui.text(fmtsig(d.sig), cSig, yy + 6, T.accent, "small", sw, "center")
        end
        local cluTxt = "seul"
        if d.sizeMin then
          cluTxt = ui.pct(d.clusterProb or 1, 0) .. " · " .. d.sizeMin .. (d.sizeMax ~= d.sizeMin and ("-" .. d.sizeMax) or "")
        end
        ui.rect(cClu, yy + 3, 96, 20, T.panel, 4)
        ui.text(cluTxt, cClu, yy + 6, T.dim, "small", 96, "center")
        -- signatures cumulées selon le nombre de roches dans l'amas
        if d.sig and meth == "ship" then
          for k = 1, SIG_COLS do
            local possible
            if not d.sizeMin then possible = (k == 1)
            else possible = (k >= d.sizeMin and k <= d.sizeMax) or (k == 1 and (d.clusterProb or 1) < 1) end
            if possible then
              ui.text(fmtsig(d.sig * k), cMul + (k - 1) * mulW, yy + 5, (k == 1) and T.text or T.warn, nil, mulW - 6, "right")
            end
          end
        end
        -- contenu de la roche
        local parts = {}
        for _, p in ipairs(d.parts or {}) do
          parts[#parts + 1] = p.ore .. " " .. ui.fmt(p.minPct, 0) .. "-" .. ui.fmt(p.maxPct, 0) .. " %"
        end
        ui.text(table.concat(parts, "   ·   "), cName, yy + 25, T.dim, "small", dw - 60)
        yy = yy + rh
      end
      yy = yy + 12
    end
  end
  if not any then
    ui.text("Aucune donnée de gisement pour ce lieu (fais Mettre à jour pour les obtenir).", dx + 16, yy, T.dim)
    yy = yy + 24
  end
  yy = yy + 4
  ui.wrap(tl("% des gisements du lieu = chance qu'un gisement trouvé ici soit de ce type (vaisseau, ROC, à pied ; les plantes et épaves comptent aussi). ")
    .. tl("Réelle = part × % des gisements du lieu (chance qu'un gisement trouvé ici soit cette roche). ")
    .. tl("Part = proportion des roches de ce type parmi les gisements de cette méthode. Amas = chance qu'elles soient regroupées · nombre ")
    .. tl("de roches par amas. Les colonnes ×N donnent la signature affichée au scanner pour N roches groupées : ")
    .. tl("pratique pour reconnaître le minerai avant même d'approcher. Clique une roche pour sa fiche."),
    dx + 16, yy, dw - 48, T.dim, "small")
  ui.scroll_end(yy - top + 60)
end

return L
