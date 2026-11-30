-- Écran Panier : ce qui ne se fabrique pas (pas de plan, ou « Acheter » choisi dans le configurateur).
-- À gauche les articles par setup, à droite où les acheter (boutiques UEX, itinéraire, total).
local ui = require("lib.ui")
local S = require("src.store")
local L = require("lib.i18n").L
local T = ui.theme

local B = { open = {} }

function B.draw(x, y, w, h, app)
  local Sh = require("src.screens.ships")
  local lw = math.floor(w * 0.40)
  local cy = ui.panel(x, y, lw, h, "Articles à acheter")
  local groups = {}
  for _, g in ipairs(S.queue_groups()) do if #g.buy > 0 then groups[#groups + 1] = g end end
  if #groups == 0 then
    ui.wrap("Le panier est vide.\n\nLes composants sans plan (ou mis sur « Acheter » dans le configurateur) arrivent ici quand tu envoies un vaisseau au crafting.",
      x + 16, cy + 10, lw - 32, T.dim)
  end
  local removeE, removeG
  ui.scroll_begin("basket", x + 8, cy, lw - 16, h - (cy - y) - 12)
  local yy = cy
  for _, g in ipairs(groups) do
    local key = g.name or ""
    local open = B.open[key] ~= false
    ui.rect(x + 8, yy, lw - 16, 40, T.sel, 4)
    if g.off then ui.rect(x + 8, yy, lw - 16, 40, { 0, 0, 0, 0.35 }, 4) end
    if ui.button(g.off and "☐" or "☑", x + 14, yy + 7, 28, 26, { font = "small", color = g.off and T.dim or T.ok }) then
      for _, e in ipairs(S.queue) do if e.grp == g.name then e.off = (not g.off) or nil end end
      S.save_queue()
    end
    local n = 0
    for _, e in ipairs(g.buy) do n = n + e.n end
    local hov = ui.hover(x + 46, yy, lw - 150, 40)
    ui.text((open and "▾ " or "▸ ") .. (g.name or L("Divers")), x + 48, yy + 3, g.off and T.dim or (hov and T.accent or T.text), "bold", lw - 160)
    ui.text(n .. L(" article(s)") .. (g.off and ("  ·  " .. L("hors panier")) or ""), x + 48, yy + 22, T.dim, "small", lw - 160)
    if ui.clicked(x + 46, yy, lw - 150, 40) then B.open[key] = not open end
    if ui.button("Acheté", x + lw - 96, yy + 8, 80, 24, { font = "small" }) then removeG = g end
    yy = yy + 44
    if open then
      for i, e in ipairs(g.buy) do
        ui.rect(x + 8, yy, lw - 16, 36, i % 2 == 0 and T.panel2 or T.panel)
        ui.text(e.name, x + 18, yy + 9, g.off and T.dim or T.text, nil, lw - 190)
        local bx = x + lw - 150
        if ui.button("−", bx, yy + 5, 26, 26) then e.n = e.n - 1; if e.n <= 0 then removeE = e end; S.save_queue() end
        ui.text(e.n, bx + 26, yy + 8, T.text, "bold", 34, "center")
        if ui.button("+", bx + 60, yy + 5, 26, 26) then e.n = e.n + 1; S.save_queue() end
        if ui.button("✕", bx + 100, yy + 5, 30, 26, { color = T.bad }) then removeE = e end
        yy = yy + 38
      end
      yy = yy + 6
    end
  end
  ui.scroll_end(yy - cy)
  if removeE then
    for i, e in ipairs(S.queue) do if e == removeE then table.remove(S.queue, i); break end end
    S.save_queue()
  end
  if removeG then
    -- « Acheté » : on retire les articles du setup (les plans à fabriquer restent dans la file de craft)
    for i = #S.queue, 1, -1 do if S.queue[i].buy and S.queue[i].grp == removeG.name then table.remove(S.queue, i) end end
    S.save_queue()
    app.toast(L("Acheté : ") .. (removeG.name or L("Divers")))
  end

  -- où acheter
  local dx, dw = x + lw + 10, w - lw - 10
  cy = ui.panel(dx, y, dw, h, "Où acheter")
  S.shipcfg = S.shipcfg or { ships = {} }
  S.shipcfg.qcartShop = S.shipcfg.qcartShop or {}
  local gr = S.shipcfg.cartGrouped
  ui.text("Choisis la boutique d'un groupe ou d'un article dans les menus (les prix les plus bas d'abord).", dx + 16, cy - 4, T.dim, "small", dw - 230)
  if ui.button(L("Vue : ") .. ui.tr(gr and "Groupé par setup" or "Tout ensemble"), dx + dw - 196, cy - 8, 180, 24,
      { font = "small", color = T.accent2, border = T.accent2 }) then
    S.shipcfg.cartGrouped = not gr; S.save_shipcfg()
  end
  if not S.shops then
    ui.wrap("Les prix des boutiques ne sont pas encore téléchargés. Fais « Mettre à jour » (Internet requis) : l'app récupère les prix de la communauté UEX.",
      dx + 16, cy + 24, dw - 32, T.warn)
    return
  end
  Sh.cart_body(Sh.queue_cart_sections(gr), S.shipcfg.qcartShop, dx, y, dw, h, cy, "basket_shops")
end

return B
