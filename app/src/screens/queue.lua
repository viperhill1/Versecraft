-- Écran File de fabrication : liste de courses agrégée
local ui = require("lib.ui")
local W = require("src.widgets")
local S = require("src.store")
local Cr = require("src.screens.crafting")
local Ref = require("src.refining")
local L = require("lib.i18n").L
local T = ui.theme

local Q = {}

function Q.draw(x, y, w, h, app)
  local lw = math.floor(w * 0.42)
  local cy = ui.panel(x, y, lw, h, "File de fabrication")
  if #S.queue == 0 then
    ui.text("La file est vide.\nAjoute des plans depuis l'onglet Crafting\npour obtenir la liste de matériaux à miner.", x + 16, cy + 10, T.dim)
  end
  -- setups (groupes) : en-tête repliable, coche « actif » (route de minage et panier), fait, retirer
  Q.open = Q.open or {}
  -- les articles à acheter vont dans l'onglet Panier : la file ne montre que ce qui se fabrique
  local groups = {}
  for _, g in ipairs(S.queue_groups()) do if #g.craft > 0 then groups[#groups + 1] = g end end
  local removeE, removeG, doneG
  local multi = #groups > 1 or (groups[1] and groups[1].name ~= nil)
  ui.scroll_begin("queue", x + 8, cy, lw - 16, h - (cy - y) - 90)
  local yy = cy
  local function entry_row(e, i)
    local bp = S.bpByName[e.name]
    local off = e.off
    ui.rect(x + 8, yy, lw - 16, 50, i % 2 == 0 and T.panel2 or T.panel)
    if e.buy then
      ui.text((e.n > 1 and (e.n .. " × ") or "") .. e.name, x + 18, yy + 6, off and T.dim or T.text, "bold", lw - 190)
      ui.text("À acheter (panier)", x + 18, yy + 27, T.accent2, "small", lw - 190)
    else
      if ui.clicked(x + 8, yy, lw - 150, 50) then app.goto_bp(e.name) end
      local qtxt = ""
      if e.q and next(e.q) then
        local lo, hi
        for _, v in pairs(e.q) do lo = math.min(lo or v, v); hi = math.max(hi or v, v) end
        qtxt = "  ·  " .. L("Q ") .. lo .. (hi ~= lo and ("–" .. hi) or "")
      end
      ui.text(e.name .. qtxt, x + 18, yy + 6, (not bp) and T.bad or (off and T.dim or T.text), "bold", lw - 190)
      local st = bp and Cr.STATUS[S.status(bp, e.n, e.q)] or { "Plan introuvable", T.bad }
      ui.text((bp and Cr.catname(bp) .. "  ·  " or "") .. L(st[1]), x + 18, yy + 27, off and T.dim or st[2], "small", lw - 190)
    end
    local bx = x + lw - 150
    if ui.button("−", bx, yy + 12, 26, 26) then e.n = e.n - 1; if e.n <= 0 then removeE = e end; S.save_queue() end
    ui.text(e.n, bx + 26, yy + 15, T.text, "bold", 34, "center")
    if ui.button("+", bx + 60, yy + 12, 26, 26) then e.n = e.n + 1; S.save_queue() end
    if ui.button("✕", bx + 100, yy + 12, 30, 26, { color = T.bad }) then removeE = e end
    yy = yy + 52
  end
  for gi, g in ipairs(groups) do
    local key = g.name or ""
    local open = Q.open[key]
    if open == nil then open = not multi end
    if multi then
      -- en-tête du setup
      ui.rect(x + 8, yy, lw - 16, 40, T.sel, 4)
      if g.off then ui.rect(x + 8, yy, lw - 16, 40, { 0, 0, 0, 0.35 }, 4) end
      if ui.button(g.off and "☐" or "☑", x + 14, yy + 7, 28, 26, { font = "small", color = g.off and T.dim or T.ok }) then
        for _, e in ipairs(S.queue) do if e.grp == g.name then e.off = (not g.off) or nil end end
        S.save_queue()
      end
      local nPlans = 0
      for _, e in ipairs(g.craft) do nPlans = nPlans + e.n end
      local nBuy = 0
      for _, e in ipairs(g.buy) do nBuy = nBuy + e.n end
      local hov = ui.hover(x + 46, yy, lw - 230, 40)
      ui.text((open and "▾ " or "▸ ") .. (g.name or L("Divers")), x + 48, yy + 3, g.off and T.dim or (hov and T.accent or T.text), "bold", lw - 240)
      ui.text(nPlans .. L(" plan(s)") .. (nBuy > 0 and ("  ·  " .. nBuy .. L(" au panier")) or "") .. (g.off and ("  ·  " .. L("hors route")) or ""),
        x + 48, yy + 22, T.dim, "small", lw - 240)
      if ui.clicked(x + 46, yy, lw - 230, 40) then Q.open[key] = not open end
      local bx = x + lw - 180
      if ui.button("Fabriqué", bx, yy + 8, 86, 24, { font = "small", disabled = #g.craft == 0 or g.off }) then doneG = g end
      if ui.button("Retirer", bx + 92, yy + 8, 72, 24, { font = "small", color = T.bad }) then removeG = g end
      yy = yy + 44
    end
    if open then
      for i, e in ipairs(g.craft) do entry_row(e, i) end
      if multi then yy = yy + 6 end
    end
  end
  ui.scroll_end(yy - cy)
  if removeE then
    for i, e in ipairs(S.queue) do if e == removeE then table.remove(S.queue, i); break end end
    S.save_queue()
  end
  -- retirer / fabriqué : seulement les plans ; les articles à acheter restent dans le Panier
  local function drop_craft(g)
    for i = #S.queue, 1, -1 do if not S.queue[i].buy and S.queue[i].grp == g.name then table.remove(S.queue, i) end end
    S.save_queue()
  end
  if removeG then drop_craft(removeG) end
  if doneG then
    local ok, err = S.consume(doneG.craft)
    if ok then drop_craft(doneG); app.toast(L("Matériaux retirés : ") .. (doneG.name or L("Divers")))
    else app.toast(err) end
  end

  local active = S.craft_queue()
  local needs = S.needs(active)
  S.allocate(needs)
  local allOk = #needs > 0
  for _, n in ipairs(needs) do if n.missing > 0 then allOk = false end end
  local nBuyAll = 0
  for _, e in ipairs(S.queue) do if e.buy and not e.off then nBuyAll = nBuyAll + e.n end end
  if ui.button(L("Panier : ") .. nBuyAll .. L(" article(s) à acheter  →"), x + 12, y + h - 80, lw - 24, 30,
      { disabled = nBuyAll == 0, color = T.accent2 }) then
    app.tab = "basket"
  end
  if ui.button("Vider la file", x + 12, y + h - 42, 130, 30, { disabled = #S.queue == 0 }) then
    S.queue = {}; S.save_queue()
  end
  if ui.button("Tout fabriqué : retirer de l'inventaire", x + 150, y + h - 42, lw - 162, 30, { disabled = not allOk }) then
    local ok, e = S.consume(active)
    if ok then
      for i = #S.queue, 1, -1 do if not S.queue[i].buy and not S.queue[i].off then table.remove(S.queue, i) end end
      S.save_queue(); app.toast("Matériaux retirés, file vidée.")
    else app.toast(e) end
  end

  -- liste de courses
  local dx, dw = x + lw + 10, w - lw - 10
  cy = ui.panel(dx, y, dw, h, "Matériaux nécessaires")
  local totalTime = 0
  for _, e in ipairs(active) do local bp = S.bpByName[e.name]; if bp then totalTime = totalTime + bp.time * e.n end end
  ui.text(L("Temps total de fabrication : ") .. ui.time(totalTime) .. L("   ·   brut : ") .. Ref.method().name
    .. " " .. math.floor(Ref.yield() * 100 + 0.5) .. L(" % (Route de minage)"), dx + 16, cy, T.dim, "small", dw - 290)
  if ui.button("Planifier la route de minage  →", dx + dw - 262, y + 4, 248, 24, { color = T.accent, disabled = #needs == 0 }) then
    app.tab = "route"
  end
  local r = W.table("queue_needs", dx + 8, cy + 22, dw - 16, h - (cy - y) - 30, {
    { label = "Matériau", w = 0.24, text = function(n)
        local o = S.oreByName[n.mat]; return n.mat, o and ui.rarity[o.rarity]
      end, sort = function(n) return n.mat end },
    { label = "Qualité min.", w = 0.14, align = "right", text = function(n) return n.minQ > 1 and ("≥ " .. n.minQ) or "—" end,
      sort = function(n) return n.minQ end },
    { label = "Requis", w = 0.15, align = "right", text = function(n) return Cr.qty(n.kind, n.need) end, sort = function(n) return n.need end },
    { label = "Alloué", w = 0.15, align = "right", text = function(n) return Cr.qty(n.kind, n.have), T.dim end },
    { label = "Manque", w = 0.16, align = "right", sort = function(n) return n.missing end, desc = true,
      text = function(n)
        if n.missing <= 0 then return "OK", T.ok end
        return Cr.qty(n.kind, n.missing), T.bad
      end },
    { label = "À miner (brut)", w = 0.18, align = "right", sort = function(n) return n.missing end,
      text = function(n)
        if n.missing <= 0 then return "—", T.dim end
        if not Ref.refined(n.mat, n.kind) then return "non raffiné", T.dim end
        return L("env. ") .. Cr.qty("resource", Ref.raw_needed(n.mat, n.missing)), T.warn
      end },
  }, needs, { empty = "Rien à prévoir" })
  if r and S.oreByName[r.mat] then app.goto_ore(r.mat) end
end

return Q
