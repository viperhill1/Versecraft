-- Écran Minerais : liste + fiche détaillée (lieux, raffineries)
local ui = require("lib.ui")
local W = require("src.widgets")
local S = require("src.store")
local L = require("lib.i18n").L
local T = ui.theme

local M = { q = "", sel = nil }

local RAR = { common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5 }
local RARFR = { common = "Commun", uncommon = "Peu commun", rare = "Rare", epic = "Épique", legendary = "Légendaire" }
M.RARFR = RARFR
M.TYPEFR = { belt = "Ceinture", moon = "Lune", planet = "Planète", cave = "Grotte", cluster = "Amas",
  lagrange = "Lagrange", special = "Spécial", event = "Événement" }

function M.select(name) M.sel = name end

function M.draw(x, y, w, h, app)
  local m = S.mining
  local lw = math.floor(w * 0.52)
  local cy = ui.panel(x, y, lw, h, "Minerais minables")
  M.q = ui.input("ore_q", x + 12, cy, lw - 24, 28, M.q, { placeholder = "Rechercher un minerai…" })
  local rows = {}
  for _, o in ipairs(m.ores) do if W.search_match(o.name, M.q) then rows[#rows + 1] = o end end
  local r = W.table("ores", x + 8, cy + 38, lw - 16, h - (cy - y) - 46, {
    { label = "Minerai", w = 0.34, text = function(o) return o.name end, sort = function(o) return o.name end },
    { label = "Rareté", w = 0.22, text = function(o) return RARFR[o.rarity] or "—", ui.rarity[o.rarity] or T.dim end,
      sort = function(o) return RAR[o.rarity] or 0 end, desc = true },
    { label = "Instabilité", w = 0.15, align = "right", text = function(o) return ui.fmt(o.instability, 0) end,
      sort = function(o) return o.instability end },
    { label = "Résistance", w = 0.15, align = "right", text = function(o) return ui.pct(o.resistance, 0) end,
      sort = function(o) return o.resistance end },
    { label = "Densité", w = 0.14, align = "right", text = function(o) return ui.fmt(o.density) end,
      sort = function(o) return o.density end },
  }, rows, { selected = function(o) return o.name == M.sel end })
  if r then M.sel = r.name end

  -- fiche
  local dx, dw = x + lw + 10, w - lw - 10
  local o = S.oreByName[M.sel or ""]
  cy = ui.panel(dx, y, dw, h, "Fiche")
  if not o then
    ui.text("Sélectionne un minerai pour voir où le trouver\net où le raffiner.", dx + 16, cy + 10, T.dim)
    return
  end
  ui.text(o.name, dx + 16, cy, ui.rarity[o.rarity] or T.text, "big")
  ui.text((RARFR[o.rarity] or o.rarity) .. "   ·   " .. (o.raw or ""), dx + 16, cy + 30, T.dim, "small")
  local ky = cy + 56
  local col2 = dx + dw / 2
  W.kv("Instabilité", ui.fmt(o.instability, 0), dx + 16, ky, dw / 2 - 20)
  W.kv("Résistance", ui.pct(o.resistance, 0), col2, ky, dw / 2 - 20)
  ky = ky + 22
  W.kv("Densité", ui.fmt(o.density), dx + 16, ky, dw / 2 - 20)
  W.kv("Fenêtre optimale", ui.pct(o.windowMid, 0) .. " ± " .. ui.pct(o.windowRand, 0), col2, ky, dw / 2 - 20)
  ky = ky + 22
  W.kv("Signature scan", ui.fmt(o.scan, 0), dx + 16, ky, dw / 2 - 20)
  W.kv("Mult. explosion", L("×") .. ui.fmt(o.explosion), col2, ky, dw / 2 - 20)
  ky = ky + 32

  local half = math.floor((h - (ky - y) - 12) / 2)
  ui.text("OÙ LE TROUVER", dx + 16, ky, T.accent, "small")
  -- chance réelle = probabilité dans la méthode × part de la méthode parmi les gisements du lieu
  local function real(l) return (l.chance or 0) * (l.groupShare or 1) end
  if o._sortedReal ~= o.locations then
    table.sort(o.locations, function(a2, b2) return real(a2) > real(b2) end)
    o._sortedReal = o.locations
  end
  -- roches qui contiennent ce minerai à ce lieu : { rock, share, minPct, maxPct, main }
  -- (ex. Beryl à Wala : roches de Beryl 18 % (6-88 %) + roches de Quantainium 2 % (5-10 %))
  M.locIdx = M.locIdx or {}
  if M.locIdxOf ~= S.mining then
    M.locIdx = {}
    for _, L2 in ipairs((S.mining or {}).locations or {}) do M.locIdx[L2.name] = L2 end
    M.locIdxOf = S.mining
  end
  local function rocks(l)
    if l._rocks then return l._rocks end
    local out = {}
    local L2 = M.locIdx[l.name]
    for _, d in ipairs(L2 and L2.deposits and L2.deposits[l.method] or {}) do
      for _, p in ipairs(d.parts or {}) do
        if p.ore == o.name then
          out[#out + 1] = { rock = d.name, share = (d.share or 0) * (p.prob or 1), minPct = p.minPct, maxPct = p.maxPct, main = d.main == o.name }
        end
      end
    end
    table.sort(out, function(a2, b2) if a2.main ~= b2.main then return a2.main end return a2.share > b2.share end)
    l._rocks = out
    return out
  end
  local maxReal = 0
  for _, l in ipairs(o.locations) do maxReal = math.max(maxReal, real(l)) end
  local clickedLoc = W.table("ore_loc", dx + 8, ky + 18, dw - 16, half - 22, {
    { label = "Lieu", w = 0.24, sort = function(l) return l.name end,
      draw = function(l, cx, cy2, cw, rh)
        ui.text(l.name, cx + 4, cy2 + 3, T.text, nil, cw - 8)
        local mt, mc = W.method(l.method)
        ui.text(l.system .. "  ·  ", cx + 4, cy2 + 22, T.dim, "small", cw - 8)
        ui.text(mt, cx + 4 + ui.fonts.small:getWidth(l.system .. "  ·  "), cy2 + 22, mc, "small", cw - 8)
      end },
    { label = "% méthode", w = 0.11, align = "right", sort = function(l) return l.groupShare or 0 end, desc = true,
      text = function(l) return l.groupShare and ui.pct(l.groupShare, 1) or "—", T.dim end },
    { label = "Roches qui le contiennent (part · teneur)", w = 0.43, sort = function(l) return l.chance end, desc = true,
      draw = function(l, cx, cy2, cw, rh)
        -- une ligne par roche : roche du minerai = couleur normale ; minerai secondaire dans une autre roche = orange
        for k, r in ipairs(rocks(l)) do
          if k > 2 then ui.text("+" .. (#rocks(l) - 2), cx + cw - 30, cy2 + 22, T.dim, "small", 26, "right"); break end
          local t = r.rock .. "  " .. ui.pct(r.share, 0) .. "  ·  " .. ui.fmt(r.minPct, 0) .. "-" .. ui.fmt(r.maxPct, 0) .. " %"
          ui.text(t, cx + 10, cy2 + 3 + (k - 1) * 19, r.main and T.text or T.warn, "small", cw - 40)
        end
      end },
    { label = "Chance réelle", w = 0.22, sort = real, desc = true,
      draw = function(l, cx, cy2, cw, rh)
        ui.bar(cx + 6, cy2 + 8, cw - 62, 8, maxReal > 0 and real(l) / maxReal or 0, ui.rarity[o.rarity])
        ui.text(ui.pct(real(l), 1), cx + cw - 54, cy2 + 3, T.text, "small", 52, "right")
      end },
  }, o.locations, { empty = "Aucun lieu connu", rowH = 42 })

  if clickedLoc and app then app.goto_loc(clickedLoc.name) end
  ui.text("orange = dans une autre roche · clic = guide du lieu", dx + 150, ky, T.dim, "small", dw - 166, "right")
  local ry = ky + half + 6
  ui.text("RAFFINERIES (BONUS DE RENDEMENT)", dx + 16, ry, T.accent, "small")
  W.table("ore_ref", dx + 8, ry + 18, dw - 16, h - (ry - y) - 26, {
    { label = "Raffinerie", w = 0.6, text = function(r2) return r2.name end, sort = function(r2) return r2.name end },
    { label = "Système", w = 0.2, text = function(r2) return r2.system end, sort = function(r2) return r2.system end },
    { label = "Bonus", w = 0.2, align = "right", sort = function(r2) return r2.bonus end, desc = true,
      text = function(r2)
        return (r2.bonus > 0 and "+" or "") .. r2.bonus .. " %",
          r2.bonus > 0 and T.ok or (r2.bonus < 0 and T.bad or T.dim)
      end },
  }, o.refineries, { empty = "Aucune donnée de raffinerie" })
end

return M
