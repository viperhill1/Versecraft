-- Écran Crafting : navigation par icônes (domaine > catégorie > classe > grade) + fiche du plan
local ui = require("lib.ui")
local W = require("src.widgets")
local S = require("src.store")
local Icons = require("src.icons")
local X = require("src.taxonomy")
local L = require("lib.i18n").L
local T = ui.theme
local lg = love.graphics

local C = { q = "", only = "all", sel = nil, n = 1, node = nil, view = "mats" }

local STATUS = { ok = { "Prêt", T.ok }, partial = { "Partiel", T.warn }, none = { "Manque", T.bad } }
C.STATUS = STATUS

function C.qty(kind, q)
  if kind == "item" then return L("×") .. ui.fmt(q, 0) end
  if q > 0 and q < 1 then return ui.fmt(q * 100, 1) .. L(" cSCU") end
  return ui.fmt(q, 2) .. L(" SCU")
end

-- Nom de catégorie lisible (utilisé par la file de craft)
function C.catname(bp)
  if bp.path then
    local parts = {}
    for i = 2, #bp.path do parts[#parts + 1] = L(bp.path[i].label) end
    if #parts > 0 then return table.concat(parts, " · ") end
    return L(bp.path[1].label)
  end
  return bp.gear .. " / " .. bp.type
end

local function grade_letter(g) return g and X.GRADE[g] or nil end
local function class_info(b) return X.CLASS[b.class or ""] end

function C.select(name)
  C.sel = name; C.n = 1
  local bp = S.bpByName[name]
  -- se placer dans la branche du plan
  if bp and bp.path and S.tree then
    C.node = S.tree.map[bp.path[1].id] or S.tree
    C.f = C.f or {}
    -- garder les filtres seulement s'ils incluent ce plan
    for lv, lab in pairs(C.f) do
      if not (bp.path[lv] and bp.path[lv].label == lab) then C.f = {}; break end
    end
  end
end

function C.back()
  if C.q ~= "" then C.q = ""; return end
  C.f = {}; C.fx = {}
  if C.node and C.node.parent then C.node = C.node.parent end
end

local function pass_filter(b)
  if C.only == "all" then return true end
  if C.only == "owned" then return S.is_owned(b) end
  if C.only == "tofind" then return S.bp_source_state(b) == "mission" end
  local st = S.status_cached(b)
  return st == "ok" or (C.only == "partial" and st == "partial")
end

local function counts(node)
  local ok, part, total = 0, 0, 0
  for _, b in ipairs(node.all) do
    if pass_filter(b) then
      total = total + 1
      local st = S.status_cached(b)
      if st == "ok" then ok = ok + 1 elseif st == "partial" then part = part + 1 end
    end
  end
  return total, ok, part
end

-- couleur d'un nœud : celle de sa classe (ou d'une classe parente)
local function node_color(n)
  local cur = n
  while cur do
    if Icons.COLORS[cur.icon or ""] then return Icons.COLORS[cur.icon] end
    cur = cur.parent
  end
  return T.accent
end

-- Fil d'Ariane ---------------------------------------------------------
local function breadcrumb(x, y, w)
  local chain = {}
  local n = C.node
  while n do table.insert(chain, 1, n); n = n.parent end
  local cx = x
  if ui.button("◀", cx, y, 32, 28, { disabled = not ((C.node and C.node.parent) or C.q ~= "") }) then C.back() end
  cx = cx + 40
  for i, nd in ipairs(chain) do
    local last = i == #chain
    lg.setFont(ui.fonts[last and "bold" or "normal"])
    local tw = lg.getFont():getWidth(nd.label) + 16
    lg.setFont(ui.fonts.normal)
    if cx + tw > x + w then break end
    if last then
      ui.text(nd.label, cx + 8, y + 5, T.text, "bold")
    elseif ui.button(nd.label, cx, y, tw, 28, { bg = T.panel }) then
      C.node = nd; C.q = ""; C.f = {}; C.fx = {}
    end
    cx = cx + tw
    if not last then ui.text("›", cx + 2, y + 5, T.dim); cx = cx + 16 end
  end
end

-- Tuiles -----------------------------------------------------------------
local TW, TH, GAP = 172, 158, 12

local function tile(nd, x, y)
  local total, ok, part = counts(nd)
  local hov = ui.hover(x, y, TW, TH)
  local col = node_color(nd)
  local dim = total == 0
  ui.rect(x, y, TW, TH, hov and T.hover or T.panel2, 8)
  ui.color(hov and col or T.line); lg.setLineWidth(hov and 2 or 1)
  lg.polygon("line", x + 12.5, y + 0.5, x + TW - 0.5, y + 0.5, x + TW - 0.5, y + TH - 12.5, x + TW - 12.5, y + TH - 0.5, x + 0.5, y + TH - 0.5, x + 0.5, y + 12.5)
  lg.setLineWidth(1)
  local icol = dim and T.dim or col
  -- halo
  ui.color(icol, 0.10); lg.circle("fill", x + TW / 2, y + 54, 40)
  if nd.big then
    lg.setFont(ui.fonts.huge)
    ui.color(icol)
    lg.printf(nd.big, x, y + 54 - ui.fonts.huge:getHeight() / 2, TW, "center")
    lg.setFont(ui.fonts.normal)
  else
    Icons.draw(nd.icon, x + TW / 2, y + 54, 30, icol, ui.fonts.big)
  end
  ui.text(nd.label, x + 6, y + 104, dim and T.dim or T.text, "bold", TW - 12, "center")
  ui.text(total .. L(" plan") .. (total > 1 and "s" or ""), x + 6, y + 124, T.dim, "small", TW - 12, "center")
  -- barre prêt/partiel
  if total > 0 then
    local bx, bw = x + 14, TW - 28
    ui.rect(bx, y + TH - 12, bw, 4, T.bg, 2)
    local wok, wpart = bw * ok / total, bw * part / total
    if wok > 0 then ui.rect(bx, y + TH - 12, wok, 4, T.ok, 2) end
    if wpart > 0 then ui.rect(bx + wok, y + TH - 12, wpart, 4, T.warn, 2) end
  end
  if ui.clicked(x, y, TW, TH) and not dim then
    C.node = nd
    ui.scroll_reset("craft_grid"); ui.scroll_reset("bps")
  end
end

local function grid(x, y, w, h, nodes)
  local cols = math.max(1, math.floor((w - 8 + GAP) / (TW + GAP)))
  local ox = x + math.floor((w - (cols * (TW + GAP) - GAP)) / 2)
  ui.scroll_begin("craft_grid", x, y, w, h)
  for i, nd in ipairs(nodes) do
    local c, r = (i - 1) % cols, math.floor((i - 1) / cols)
    tile(nd, ox + c * (TW + GAP), y + 4 + r * (TH + GAP))
  end
  local rows = math.ceil(#nodes / cols)
  ui.scroll_end(rows * (TH + GAP) + 8)
end

-- Liste de plans ---------------------------------------------------------
-- Légende sous la liste : symboles des colonnes BP et Stock
local function legend(x, y, w)
  local f = ui.fonts.small
  local cx = x + 6
  local function item(sym, col, label, dot)
    if dot then ui.color(col); lg.circle("fill", cx + 4, y + 8, 4); cx = cx + 12
    else ui.text(sym, cx, y, col, "bold"); cx = cx + ui.fonts.bold:getWidth(sym) + 5 end
    local t = L(label)
    ui.text(t, cx, y + 1, T.dim, "small"); cx = cx + f:getWidth(t) + 14
  end
  ui.text(L("BP :"), cx, y + 1, T.text, "small"); cx = cx + f:getWidth(L("BP :")) + 6
  item("✓", T.ok, "possédé"); item("M", T.warn, "obtenable par mission"); item("·", T.dim, "aucune source connue")
  cx = cx + 6
  ui.text(L("Stock :"), cx, y + 1, T.text, "small"); cx = cx + f:getWidth(L("Stock :")) + 6
  item(nil, T.ok, "prêt", true); item(nil, T.warn, "partiel", true); item(nil, T.bad, "manque", true)
end

local function bp_list(x, y, w, h, rows)
  h = h - 24
  legend(x, y + h + 6, w)
  local r = W.table("bps", x, y, w, h, {
    { label = "Plan", w = 0.44, text = function(b) return b.name end, sort = function(b) return b.name end },
    { label = "Taille", w = 52, align = "center", text = function(b) return (b.size and b.gear == "vehiclegear") and (L("S") .. b.size) or "—", T.dim end,
      sort = function(b) return b.size or -1 end },
    { label = "Grade", w = 56, align = "center", text = function(b) return (b.class and grade_letter(b.grade)) or "—" end,
      sort = function(b) return b.grade or 9 end },
    { label = "Classe", w = 0.2, text = function(b)
        local c = class_info(b)
        if not c then return "—", T.dim end
        return c[1], Icons.COLORS[c[2]]
      end, sort = function(b) local c = class_info(b); return c and c[3] or 9 end },
    { label = "Temps", w = 64, align = "right", text = function(b) return ui.time(b.time, true) end, sort = function(b) return b.time end },
    { label = "BP", w = 40, align = "center", text = function(b)
        local st = S.bp_source_state(b)
        if st == "owned" then return "✓", T.ok elseif st == "mission" then return "M", T.warn end
        return "·", T.dim
      end, sort = function(b) local st = S.bp_source_state(b); return st == "owned" and 2 or (st == "mission" and 1 or 0) end, desc = true },
    { label = "Stock", w = 50, draw = function(b, cx, cy2, cw)
        local st = STATUS[S.status_cached(b)]
        ui.color(st[2]); lg.circle("fill", cx + cw / 2, cy2 + 12, 4)
      end, sort = function(b) local s = S.status_cached(b); return s == "ok" and 2 or (s == "partial" and 1 or 0) end, desc = true },
  }, rows, { selected = function(b) return b.name == C.sel end })
  if r then C.sel = r.name; C.n = 1 end
end


-- Filtres (après le choix Vaisseau / FPS) ------------------------------------
-- chaque niveau du classement devient une rangée de boutons ; un niveau dépend des choix au-dessus
local LEVEL_NAME = { ["size:"] = "Taille", ["grade:"] = "Grade", ["class:"] = "Classe", ["w:"] = "Poids", ["kind:"] = "Type" }
local function level_name(lv, sample)
  if lv == 2 then return "Catégorie" end
  local id = sample and sample.id or ""
  for pre, nm in pairs(LEVEL_NAME) do if id:sub(1, #pre) == pre then return nm end end
  return lv == 3 and "Type" or "Pièce"
end

local function match_f(b, upto)
  for lv, lab in pairs(C.f) do
    if lv <= upto and not (b.path[lv] and b.path[lv].label == lab) then return false end
  end
  return true
end

local match_x
-- valeurs possibles d'un niveau (selon les filtres au-dessus), avec le nombre de plans
local function level_values(dom, lv)
  local vals, by = {}, {}
  for _, b in ipairs(dom.all) do
    local nd = b.path[lv]
    if nd and match_f(b, lv - 1) and pass_filter(b) and (lv <= 2 or match_x(b)) then
      local v = by[nd.label]
      if not v then v = { label = nd.label, order = nd.order or 99, n = 0, node = nd }; by[nd.label] = v; vals[#vals + 1] = v end
      v.n = v.n + 1
    end
  end
  table.sort(vals, function(a, b2)
    if a.order ~= b2.order then return a.order < b2.order end
    return a.label < b2.label
  end)
  return vals
end

-- filtres en plus pour les armes de vaisseau : type de dégâts, classe (technologie) et forme,
-- tirés des stats du composant lu dans les fichiers du jeu (data/vaisseaux.lua)
-- mêmes catégories que la liste de choix du configurateur (Vaisseaux) : type et famille
local guidCls
local function weapon_info(b)
  if b._wi ~= nil then return b._wi or nil end
  local items = S.ships and S.ships.items
  if not items then return nil end
  if not guidCls or guidCls.src ~= items then
    guidCls = { src = items, map = {} }
    for cls, it in pairs(items) do
      if type(it) == "table" and it.guid then guidCls.map[it.guid] = cls; it._cls = it._cls or cls end
    end
  end
  local cls = b.entity and guidCls.map[b.entity]
  local it = cls and items[cls]
  if not it then b._wi = false; return nil end
  local Sh = require("src.screens.ships")
  local wt, wf = Sh.weapon_kind(it)
  local wi = { type = wt and Sh.WTYPE_FR[wt], fam = wf and Sh.WFAM_FR[wf] }
  b._wi = wi
  return wi
end
local XF = { { "type", "Type", { "Balistique", "Laser", "Distorsion" } },
  { "fam", "Famille", { "Répéteur", "Canon", "Scattergun", "Gatling", "Rayon", "Roquettes" } } }
local function weapons_mode(dom) return dom and dom.id == "ship" and C.f and C.f[2] == "Armes" end
match_x = function(b, except)
  if not C.fx or not next(C.fx) then return true end
  local wi = weapon_info(b) or {}
  for k, v in pairs(C.fx) do
    if k ~= except and wi[k] ~= v then return false end
  end
  return true
end

-- dessine les rangées de filtres ; retourne le y sous les filtres
local function filters(dom, x, y, w)
  C.f = C.f or {}
  local f = ui.fonts.small
  local lw = 78
  for lv = 2, 4 do
    if lv > 2 and not C.f[lv - 1] and not (lv == 4 and C.f[2]) then break end
    local vals = level_values(dom, lv)
    if #vals <= 1 and not C.f[lv] then
      if lv == 2 then break end
    else
      ui.text(ui.upper(L(level_name(lv, vals[1] and vals[1].node))), x, y + 6, T.dim, "small", lw - 6)
      local cx, cy = x + lw, y
      local function chip(label, active, n)
        local txt = ui.tr(label) .. (n and ("  " .. n) or "")
        local cw = f:getWidth(txt) + 20
        if cx + cw > x + w then cx = x + lw; cy = cy + 30 end
        local hit = ui.button(txt, cx, cy, cw, 26, { font = "small", active = active, color = active and T.accent or T.text })
        cx = cx + cw + 6
        return hit
      end
      if chip("Tout", not C.f[lv]) then
        for k = lv, 4 do C.f[k] = nil end
        if lv == 2 then C.fx = {} end
      end
      for _, v in ipairs(vals) do
        if chip(v.label, C.f[lv] == v.label, v.n) then
          if C.f[lv] == v.label then for k = lv, 4 do C.f[k] = nil end
          else C.f[lv] = v.label; for k = lv + 1, 4 do C.f[k] = nil end end
          if lv == 2 then C.fx = {} end
        end
      end
      y = cy + 32
    end
  end
  -- armes de vaisseau : dégâts, classe, forme (seulement quand la catégorie Armes est choisie)
  C.fx = C.fx or {}
  if weapons_mode(dom) then
    for _, xf in ipairs(XF) do
      local key = xf[1]
      local by, vals = {}, {}
      for _, b in ipairs(dom.all) do
        if match_f(b, 4) and pass_filter(b) and match_x(b, key) then
          local v = (weapon_info(b) or {})[key]
          if v then
            if not by[v] then by[v] = { label = v, n = 0 }; vals[#vals + 1] = by[v] end
            by[v].n = by[v].n + 1
          end
        end
      end
      local ord = {}
      for n, v in ipairs(xf[3]) do ord[v] = n end
      table.sort(vals, function(a, b2) return (ord[a.label] or 99) < (ord[b2.label] or 99) end)
      if #vals > 0 then
        ui.text(ui.upper(L(xf[2])), x, y + 6, T.dim, "small", lw - 6)
        local cx, cy = x + lw, y
        local function chip(label, active, n)
          local txt = ui.tr(label) .. (n and ("  " .. n) or "")
          local cw = f:getWidth(txt) + 20
          if cx + cw > x + w then cx = x + lw; cy = cy + 30 end
          local hit = ui.button(txt, cx, cy, cw, 26, { font = "small", active = active, color = active and T.accent or T.text })
          cx = cx + cw + 6
          return hit
        end
        if chip("Tout", not C.fx[key]) then C.fx[key] = nil end
        for _, v in ipairs(vals) do
          if chip(v.label, C.fx[key] == v.label, v.n) then C.fx[key] = (C.fx[key] ~= v.label) and v.label or nil end
        end
        y = cy + 32
      end
    end
  elseif next(C.fx) then
    C.fx = {}
  end
  return y
end

-- Fiche du plan ----------------------------------------------------------
local function detail(dx, y, dw, h, app)
  local cy = ui.panel(dx, y, dw, h, "Plan")
  local bp = S.bpByName[C.sel or ""]
  if not bp then
    Icons.draw("module", dx + dw / 2, cy + 120, 40, T.line)
    ui.text("Choisis une catégorie à gauche, puis un plan\npour voir les matériaux, ton stock et l'effet de la qualité.",
      dx + 16, cy + 190, T.dim, nil, dw - 32, "center")
    return
  end
  local col = T.text
  local ci = class_info(bp)
  if ci then col = Icons.COLORS[ci[2]] end
  -- en-tête avec icône
  local leaf = bp.path and bp.path[#bp.path]
  local ic = bp.path and bp.path[2] and bp.path[2].icon or (bp.path and bp.path[1].icon) or "unknown"
  ui.rect(dx + 14, cy, 56, 56, T.panel2, 8)
  Icons.draw(ic, dx + 42, cy + 28, 20, col)
  local tgW = 200
  ui.text(bp.name, dx + 82, cy + 2, T.text, "big", dw - 98 - tgW - 8)
  local owned = S.is_owned(bp)
  if ui.button(owned and "✓ J'ai ce plan" or "☐ Je n'ai pas ce plan", dx + dw - tgW - 14, cy + 2, tgW, 30,
      { active = owned, color = owned and T.ok or T.dim, border = owned and T.ok or nil, font = "bold" }) then
    S.set_owned(bp, not owned)
    app.toast(not owned and (L("Plan marqué comme possédé : ") .. bp.name) or (L("Plan retiré de tes plans : ") .. bp.name))
  end
  local meta = {}
  if bp.size and bp.gear == "vehiclegear" then meta[#meta + 1] = L("Taille ") .. bp.size end
  if grade_letter(bp.grade) and ci then meta[#meta + 1] = L("Grade ") .. grade_letter(bp.grade) end
  if ci then meta[#meta + 1] = ci[1] end
  if bp.manufacturer then meta[#meta + 1] = bp.manufacturer end
  meta[#meta + 1] = ui.time(bp.time)
  ui.text(table.concat(meta, "  ·  "), dx + 82, cy + 36, ci and col or T.dim, "small", dw - 98)

  local qy = cy + 70
  ui.text("Quantité", dx + 16, qy + 6, T.dim, "small")
  if ui.button("−", dx + 80, qy, 28, 26) then C.n = math.max(1, C.n - 1) end
  ui.text(C.n, dx + 108, qy + 4, T.text, "medium", 40, "center")
  if ui.button("+", dx + 148, qy, 28, 26) then C.n = C.n + 1 end
  -- qualités visées dans le simulateur (emplacement -> qualité) : envoyées avec le plan dans la file
  local simq
  for i, v in pairs(C.qmode == "sim" and C.sim[bp.name] or {}) do
    if type(i) == "number" and (bp.slots[i]) then simq = simq or {}; simq[i] = v end
  end
  local status, needs = S.status(bp, C.n, simq)
  local stl = STATUS[status]
  ui.text(stl[1], dx + 190, qy + 4, stl[2], "medium")
  local bw2 = math.floor((dw - 40) / 2)
  if ui.button("Ajouter à la file", dx + 16, qy + 34, bw2, 28) then app.queue_add(bp.name, C.n, simq) end
  if ui.button("Fabriqué : retirer du stock", dx + 24 + bw2, qy + 34, bw2, 28, { disabled = status ~= "ok" }) then
    local ok, e = S.consume({ { bp = bp, n = C.n, q = simq } })
    app.toast(ok and (L("Matériaux retirés de l'inventaire pour ") .. C.n .. L(" × ") .. bp.name) or e)
  end

  -- onglets de la fiche
  local srcs = S.sources(bp)
  local tabY = qy + 72
  local tw2 = math.floor((dw - 40) / 2)
  if ui.button("Matériaux et qualité", dx + 16, tabY, tw2, 28, { active = C.view ~= "missions" }) then C.view = "mats" end
  local mlabel = owned and ("Obtenir le plan — déjà possédé") or
    (#srcs > 0 and (L("Obtenir le plan — ") .. #srcs .. L(" mission") .. (#srcs > 1 and "s" or "")) or "Obtenir le plan — aucune mission")
  if ui.button(mlabel, dx + 24 + tw2, tabY, tw2, 28,
      { active = C.view == "missions", color = owned and T.ok or (#srcs > 0 and T.warn or T.dim) }) then C.view = "missions" end
  if C.view == "missions" then
    C.draw_missions(bp, srcs, owned, dx, tabY + 40, dw, h - (tabY + 40 - y), app)
    return
  end

  local ty = tabY + 40
  ui.text("MATÉRIAUX", dx + 16, ty, T.accent, "small")
  local slotRows, needByKey = {}, {}
  for _, n in ipairs(needs) do needByKey[n.mat .. "|" .. n.minQ] = n end
  for _, s in ipairs(bp.slots) do
    local o = s.opts[1] or { mat = "?", qty = 0, minQ = 0, kind = "resource" }
    slotRows[#slotRows + 1] = { slot = s, o = o, need = needByKey[o.mat .. "|" .. o.minQ] }
  end
  local tableH = math.min(24 * #slotRows + 28, math.floor((h - (ty - y)) * 0.5))
  local rr = W.table("bp_slots", dx + 8, ty + 18, dw - 16, tableH, {
    { label = "Emplacement", w = 0.22, text = function(e) return e.slot.name, T.dim end },
    { label = "Matériau", w = 0.24, text = function(e)
        local ore = S.oreByName[e.o.mat]
        return e.o.mat, ore and ui.rarity[ore.rarity]
      end },
    { label = "Requis", w = 0.16, align = "right", text = function(e) return C.qty(e.o.kind, e.o.qty * C.n) end },
    { label = "Qual. min.", w = 0.16, align = "right", text = function(e) return e.o.minQ > 1 and ("≥ " .. e.o.minQ) or "—" end },
    { label = "En stock", w = 0.22, align = "right", text = function(e)
        local hv = S.have(e.o.mat, e.o.minQ)
        local miss = e.need and e.need.missing or 0
        return C.qty(e.o.kind, hv), miss > 0 and (hv > 0 and T.warn or T.bad) or T.ok
      end },
  }, slotRows)
  if rr and S.oreByName[rr.o.mat] then app.goto_ore(rr.o.mat) end

  local my = ty + 18 + tableH + 12
  C.draw_quality(bp, dx, my, dw, h - (my - y), app)
end

-- Qualité : simulateur ou inventaire ---------------------------------------
C.qmode = "sim"   -- "sim" ou "inv"
C.sim = {}        -- qualités simulées par plan : C.sim[nom][index d'emplacement]

local function effects_of(slot)
  local groups, order = {}, {}
  for _, m in ipairs(slot.mods or {}) do
    local key = m.key or m.label
    local g = groups[key]
    if not g then g = { key = key, label = m.label, mods = {} }; groups[key] = g; order[#order + 1] = g end
    g.mods[#g.mods + 1] = m
  end
  for _, g in ipairs(order) do g.additive = S.effect_additive(g.mods) end
  return order
end

local function bands_for(g)
  -- couleurs des segments : rouge = malus, gris = neutre, vert = bonus
  local out = {}
  for _, m in ipairs(g.mods) do
    local mid = (m.m0 + m.m1) / 2
    local neutral = g.additive and 0 or 1
    local col = mid > neutral + 1e-6 and { T.ok[1], T.ok[2], T.ok[3], 0.55 }
      or (mid < neutral - 1e-6 and { T.bad[1], T.bad[2], T.bad[3], 0.55 } or { 1, 1, 1, 0.18 })
    out[#out + 1] = { m.q0, math.min(1000, m.q1 + 1), col }
  end
  return out
end

function C.draw_quality(bp, dx, my, dw, avail, app)
  local my0 = my
  local sim = C.qmode == "sim"
  ui.text("QUALITÉ DES MATÉRIAUX", dx + 16, my + 4, T.accent, "small")
  if ui.button("Simulateur", dx + dw - 252, my, 116, 24, { active = sim, font = "small" }) then C.qmode = "sim" end
  if ui.button("Mon inventaire", dx + dw - 132, my, 116, 24, { active = not sim, font = "small" }) then C.qmode = "inv" end
  my = my + 30
  local q = C.sim[bp.name]
  if not q then q = {}; C.sim[bp.name] = q end
  local any = false
  for _, s in ipairs(bp.slots) do if #(s.mods or {}) > 0 then any = true end end
  if not any then ui.text("Aucun effet de qualité pour ce plan.", dx + 16, my + 4, T.dim); return end

  -- préréglages + curseur global (simulateur)
  if sim then
    local pres = { { "MIN", function(s2) return math.max(0, (s2.opts[1] or {}).minQ or 0) end },
      { "500", function() return 500 end }, { "700", function() return 700 end },
      { "900", function() return 900 end }, { "MAX", function() return 1000 end } }
    for k, pr in ipairs(pres) do
      if ui.button(pr[1], dx + 16 + (k - 1) * 66, my, 60, 26, { font = "small" }) then
        for i, s2 in ipairs(bp.slots) do q[i] = pr[2](s2) end
        q.all = nil
      end
    end
    ui.text("MIN = qualité minimale de la recette", dx + 16 + 5 * 66 + 8, my + 5, T.dim, "small", dw - 5 * 66 - 40)
    my = my + 34
    local allq = q.all or 500
    ui.text("Toutes", dx + 16, my + 1, T.dim, "small")
    local nv, ch = ui.slider("q_all", dx + 16 + dw * 0.30, my, dw * 0.42, allq, 0, 1000, { step = 5 })
    local tv, tch = ui.qinput("q_all_in", dx + 24 + dw * 0.72, my - 3, 72, 24, nv, { prefix = L("Q ") })
    if tch then nv, ch = tv, true end
    if ch then q.all = nv; for i = 1, #bp.slots do q[i] = nv end end
    my = my + 30
  end

  ui.scroll_begin("bp_quality", dx + 8, my, dw - 16, avail - (my - my0) - 10)
  local yy = my
  local totals, torder = {}, {}
  for i, s in ipairs(bp.slots) do
    local effs = effects_of(s)
    if #effs > 0 then
      local o = s.opts[1] or { mat = "?", minQ = 0 }
      local qi
      if sim then
        qi = q[i] or q.all or 500
      else
        qi = S.best_quality(o.mat)
      end
      ui.rect(dx + 10, yy, dw - 36, 24 + #effs * 20, { 1, 1, 1, 0.025 }, 3)
      ui.text(s.name, dx + 16, yy + 3, T.text, "bold", dw * 0.28 - 8)
      local sx, sw = dx + 16 + dw * 0.30, dw * 0.42
      local marks = {}
      if (o.minQ or 0) > 1 then marks[1] = { pos = o.minQ, color = T.warn } end
      if sim then
        local nv, ch = ui.slider("q_" .. i, sx, yy + 3, sw, qi, 0, 1000, { bands = bands_for(effs[1]), marks = marks, step = 5 })
        if ch then q[i] = nv; qi = nv end
        local tv, tch = ui.qinput("q_in_" .. i, dx + 24 + dw * 0.72, yy, 72, 24, qi,
          { prefix = L("Q "), color = (o.minQ or 0) > qi and T.bad or T.text })
        if tch then q[i] = tv; qi = tv end
      else
        if qi then
          ui.slider("qi_" .. i, sx, yy + 3, sw, qi, 0, 1000, { bands = bands_for(effs[1]), marks = marks })
          ui.text(L("Q ") .. qi .. L(" (stock)"), dx + 30 + dw * 0.72, yy + 3, T.accent2, "bold", 120)
        else
          ui.text("pas en stock — passe en mode Simulateur", sx, yy + 4, T.dim, "small", sw + 120)
        end
      end
      local ey = yy + 24
      for _, g in ipairs(effs) do
        local lo, hi = S.effect_value(g.mods, 0), S.effect_value(g.mods, 1000)
        -- nom du matériau cliquable -> fiche dans Minerais
        local ore = S.oreByName[o.mat]
        local mw = ui.fonts.small:getWidth(o.mat)
        local hovM = ore and ui.hover(dx + 22, ey - 2, mw + 4, 18)
        ui.text(o.mat, dx + 24, ey, hovM and T.accent or (ore and ui.rarity[ore.rarity] or T.dim), "small")
        if hovM then ui.rect(dx + 24, ey + 15, mw, 1, T.accent) end
        if ore and app and ui.clicked(dx + 22, ey - 2, mw + 4, 18) then app.goto_ore(o.mat) end
        local txt = "  ·  " .. g.label .. "  ·  " .. S.effect_fmt(lo, g.additive) .. L(" à ") .. S.effect_fmt(hi, g.additive)
        ui.text(txt, dx + 24 + mw, ey, T.dim, "small", dw * 0.6 - mw)
        if qi then
          local v = S.effect_value(g.mods, qi)
          local neutral = g.additive and 0 or 1
          local col = v > neutral + 1e-6 and T.ok or (v < neutral - 1e-6 and T.bad or T.text)
          ui.text(S.effect_fmt(v, g.additive), dx + 30 + dw * 0.72, ey - 1, col, "bold", 80)
          local t = totals[g.key]
          if not t then t = { label = g.label, additive = g.additive, v = g.additive and 0 or 1 }; totals[g.key] = t; torder[#torder + 1] = t end
          if g.additive then t.v = t.v + v else t.v = t.v * v end
        end
        ey = ey + 20
      end
      yy = ey + 8
    end
  end
  -- résultat global sur l'objet
  if #torder > 0 then
    yy = yy + 4
    ui.text(sim and "RÉSULTAT SIMULÉ SUR L'OBJET" or "RÉSULTAT AVEC TON STOCK", dx + 16, yy, T.accent, "small")
    yy = yy + 20
    for _, t in ipairs(torder) do
      local neutral = t.additive and 0 or 1
      local col = t.v > neutral + 1e-6 and T.ok or (t.v < neutral - 1e-6 and T.bad or T.text)
      ui.text(t.label, dx + 24, yy, T.text, nil, dw * 0.5)
      ui.text(S.effect_fmt(t.v, t.additive) .. (t.additive and " (total)" or ""), dx + 30 + dw * 0.72 - 40, yy, col, "bold", 140)
      yy = yy + 22
    end
  end
  ui.scroll_end(yy - my + 8)
end

-- Missions qui donnent le plan -------------------------------------------
local TYPEFR = {
  Mercenary = "Mercenaire", ["Bounty Hunter"] = "Chasseur de primes", Salvage = "Récupération",
  Collection = "Collecte", Delivery = "Livraison", Hauling = "Transport", ["Hauling - Interstellar"] = "Transport interstellaire",
  Refueling = "Ravitaillement", Courier = "Coursier", Investigation = "Enquête", ["Hand Mining"] = "Minage à pied",
  ["Ship Mining"] = "Minage en vaisseau", Priority = "Prioritaire",
}

local function money(n)
  if type(n) ~= "number" or n <= 0 then return nil end
  local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", "")
  return s .. L(" aUEC")
end

function C.draw_missions(bp, srcs, owned, dx, y, dw, h, app)
  local top = y
  if owned then
    ui.rect(dx + 12, y, dw - 24, 34, { T.ok[1], T.ok[2], T.ok[3], 0.12 }, 6)
    ui.text("✓ Tu possèdes ce plan : tu peux le fabriquer dès que tu as les matériaux.", dx + 24, y + 9, T.ok, nil, dw - 48)
    y = y + 44
  end
  if #srcs == 0 then
    ui.wrap(L("Aucune mission de la base SCMDB ne donne ce plan. C'est probablement un plan de départ ")
      .. L("(déjà débloqué) ou il s'obtient autrement (événement, achat…). Si tu l'as en jeu, marque-le ")
      .. L("avec le bouton « J'ai ce plan » en haut."), dx + 24, y + 6, dw - 48, T.dim)
    return
  end
  ui.text(L("MISSIONS QUI PEUVENT DONNER CE PLAN (%d)"):format(#srcs), dx + 16, y, T.accent, "small")
  ui.text("Clique une mission pour voir le détail", dx + dw - 316, y, T.dim, "small", 300, "right")
  y = y + 20
  if C.mOpenBp ~= bp.name then C.mOpen, C.mOpenBp = nil, bp.name end
  local ch = 76
  ui.scroll_begin("bp_missions", dx + 8, y, dw - 16, h - (y - top) - 8)
  local yy = y
  for i, e in ipairs(srcs) do
    local m = e.mission
    local cx, cw = dx + 12, dw - 32
    local open = C.mOpen == e.mi
    local dh = open and C.detail_height(e, cw) or 0
    ui.rect(cx, yy, cw, ch - 6 + dh, open and { 0.12, 0.15, 0.21 } or (i % 2 == 0 and T.panel2 or { 0.09, 0.12, 0.17 }), 6)
    if open then ui.outline(cx, yy, cw, ch - 6 + dh, T.accent, 6, 1) end
    if ui.clicked(cx, yy, cw, ch - 6) then C.mOpen = (not open) and e.mi or nil end
    -- probabilité
    local p = (e.chance or 1) * (e.pick or 1)
    local pcol = p >= 0.99 and T.ok or (p >= 0.3 and T.warn or T.accent2)
    ui.text((open and "▾ " or "▸ ") .. m.title, cx + 12, yy + 6, T.text, "bold", cw - 150)
    ui.text(p >= 0.99 and "Garanti" or ui.pct(p, 0), cx + cw - 132, yy + 6, pcol, "bold", 120, "right")
    local l2 = {}
    if m.contractor then l2[#l2 + 1] = m.contractor end
    if m.type then l2[#l2 + 1] = L(TYPEFR[m.type] or m.type) end
    if #m.systems > 0 then l2[#l2 + 1] = table.concat(m.systems, ", ") end
    if m.illegal then l2[#l2 + 1] = L("Illégal") end
    ui.text(table.concat(l2, "  ·  "), cx + 12, yy + 27, T.dim, "small", cw - 24)
    local l3 = {}
    if m.minRank then l3[#l3 + 1] = L("Rang min. : ") .. m.minRank end
    local r = money(m.reward)
    if r then l3[#l3 + 1] = r end
    if e.pool and e.pool > 1 then l3[#l3 + 1] = L("1 plan tiré parmi ") .. e.pool end
    if e.chance and e.chance < 1 then l3[#l3 + 1] = ui.pct(e.chance, 0) .. L(" de chance de plan") end
    if e.trigger == "accept" then l3[#l3 + 1] = "donné à l'acceptation" end
    if m.once then l3[#l3 + 1] = "unique" end
    local pl = {}
    for _, p in ipairs(m.places) do if not p:find("^@") then pl[#pl + 1] = p end end
    if #pl > 0 then l3[#l3 + 1] = table.concat(pl, ", ") end
    ui.text(table.concat(l3, "  ·  "), cx + 12, yy + 46, m.illegal and T.bad or T.text, "small", cw - 24)
    if open then C.draw_detail(e, bp, cx, yy + ch - 6, cw, app) end
    yy = yy + ch + dh
  end
  ui.scroll_end(yy - y + 4)
end

-- Détail d'une mission (déplié sous sa carte) --------------------------------
local function detail_rows(e)
  local m = e.mission
  local rows = {}
  local function add(k, v) if v and v ~= "" then rows[#rows + 1] = { k, v } end end
  add("Donneur", m.contractor)
  if m.faction and m.faction ~= m.contractor then add("Faction (réputation)", m.faction) end
  add("Type", m.type and (L(TYPEFR[m.type] or m.type)))
  add("Systèmes", #m.systems > 0 and table.concat(m.systems, ", ") or nil)
  local pl = {}
  for _, p in ipairs(m.places) do if not p:find("^@") then pl[#pl + 1] = p end end
  add("Lieux", #pl > 0 and table.concat(pl, ", ") or nil)
  if m.minRank then add("Rang minimum", L(m.minRank) .. (m.minRep and m.minRep > 0 and (" (" .. money(m.minRep):gsub(" aUEC", "") .. " rep)") or "")) end
  add("Récompense", money(m.reward))
  add("Mise de départ", money(m.buyIn))
  add("Quand le plan est donné", e.trigger == "accept" and L("à l'acceptation du contrat") or L("à la réussite du contrat"))
  add("Chance d'obtenir un plan", ui.pct(e.chance or 1, 0))
  local flags = {}
  if m.shared then flags[#flags + 1] = L("partageable en groupe") end
  if m.once then flags[#flags + 1] = L("une seule fois") end
  if m.illegal then flags[#flags + 1] = L("illégal") end
  add("À savoir", #flags > 0 and table.concat(flags, " · ") or nil)
  return rows
end

-- Plans de la mission : ceux du même tirage que le plan affiché, puis les autres tirages
local function reward_groups(e)
  local all = S.mission_rewards(e.mi)
  if not e.pn then return all, {}, false end
  local same, other, seen = {}, {}, {}
  for _, t in ipairs(all) do
    if t.pn == e.pn then same[#same + 1] = t
    elseif not seen[t.bp.name] then seen[t.bp.name] = true; other[#other + 1] = t end
  end
  local inSame = {}
  for _, t in ipairs(same) do inSame[t.bp.name] = true end
  local o2 = {}
  for _, t in ipairs(other) do if not inSame[t.bp.name] then o2[#o2 + 1] = t end end
  return same, o2, true
end

function C.detail_height(e, cw)
  local rows = detail_rows(e)
  local same, other, exact = reward_groups(e)
  local n = #same + ((exact and C.mAll) and #other or 0)
  local _, tl = ui.fonts.normal:getWrap(e.mission.title, cw - 32)
  return 14 + 22 * #tl + 10 + 22 * #rows + 34 + 20 * n + (exact and #other > 0 and 34 or 0) + 40
end

function C.draw_detail(e, bp, x, y, w, app)
  local m = e.mission
  local yy = y + 8
  ui.rect(x + 12, yy, w - 24, 1, { 1, 1, 1, 0.1 })
  yy = yy + 8
  -- titre complet (coupé sur la carte)
  local _, tl = ui.fonts.normal:getWrap(m.title, w - 32)
  ui.wrap(m.title, x + 16, yy, w - 32, T.text, "normal")
  yy = yy + 22 * #tl + 10
  for _, r in ipairs(detail_rows(e)) do
    ui.text(r[1], x + 16, yy, T.dim, "small", 190)
    ui.text(r[2], x + 210, yy, T.text, "small", w - 226)
    yy = yy + 22
  end
  -- plans du même tirage que ce plan (puis, sur demande, ceux des autres tirages de la mission)
  local same, other, exact = reward_groups(e)
  local own = 0
  for _, t in ipairs(same) do if S.is_owned(t.bp) then own = own + 1 end end
  yy = yy + 8
  ui.text(exact and L("MÊME TIRAGE QUE CE PLAN (%d)"):format(#same) or L("PLANS QUE CETTE MISSION PEUT DONNER (%d)"):format(#same),
    x + 16, yy, T.accent, "small")
  ui.text(L("tu en as %d / %d"):format(own, #same), x + w - 216, yy, own == #same and T.ok or T.dim, "small", 200, "right")
  yy = yy + 24
  local function line(t)
    local owned = S.is_owned(t.bp)
    local cur = t.bp == bp
    local p = (t.chance or 1) * (t.pick or 1)
    if ui.hover(x + 12, yy - 2, w - 24, 20) then ui.rect(x + 12, yy - 2, w - 24, 20, { 1, 1, 1, 0.05 }, 3) end
    ui.text(owned and "✓" or "·", x + 18, yy, owned and T.ok or T.dim, "bold")
    ui.text(t.bp.name, x + 38, yy, cur and T.accent or (owned and T.ok or T.text), cur and "bold" or "small", w - 160)
    ui.text(p >= 0.99 and "Garanti" or ui.pct(p, 0), x + w - 120, yy, T.dim, "small", 100, "right")
    if not cur and ui.clicked(x + 12, yy - 2, w - 24, 20) then C.select(t.bp.name); C.view = "missions" end
    yy = yy + 20
  end
  for _, t in ipairs(same) do line(t) end
  if exact and #other > 0 then
    yy = yy + 6
    if ui.button((C.mAll and "▾ " or "▸ ") .. L("Autres tirages de cette mission : %d plans"):format(#other), x + 12, yy, w - 24, 26,
        { align = "left", font = "small" }) then C.mAll = not C.mAll end
    yy = yy + 28
    if C.mAll then for _, t in ipairs(other) do line(t) end end
  end
  if not exact then
    ui.text("Clique « UPDATE » pour voir exactement quels plans sortent du même tirage.", x + 16, yy + 4, T.warn, "small", w - 32)
    yy = yy + 20
  end
  ui.text("Clique un plan pour l'ouvrir.", x + 16, yy + 4, T.dim, "small")
end

-- Écran ------------------------------------------------------------------
function C.draw(x, y, w, h, app)
  local root = S.tree
  local cur = C.node or root
  C.node = cur
  -- vérifier que le nœud appartient encore à l'arbre courant
  local top = cur
  while top.parent do top = top.parent end
  if top ~= root then cur = root; C.node = root end

  local lw = math.floor(w * 0.56)
  local cy = ui.panel(x, y, lw, h, "Fabrication")
  breadcrumb(x + 12, cy - 2, lw - 24 - 190)
  local sy = cy + 34
  local fw = lw - 24 - 230
  if ui.button("⟳ Synchroniser mes plans", x + lw - 12 - 180, cy - 2, 180, 28, { color = T.accent2 }) then app.open_sync() end
  local qw = C.q ~= "" and fw - 34 or fw
  C.q = ui.input("bp_q", x + 12, sy, qw, 28, C.q,
    { placeholder = cur == root and "Rechercher un plan ou un matériau…" or (L("Rechercher dans « ") .. ui.tr(cur.label) .. L(" »…")) })
  if C.q ~= "" and ui.button("✕", x + 12 + qw + 4, sy, 30, 28, { color = T.warn }) then C.q = ""; ui.state.focus = nil end
  local nonly = ui.dropdown("bp_only", x + 18 + fw, sy, 224, 28,
    { { "all", "Afficher : tous" }, { "ok", "Afficher : prêts" }, { "partial", "Afficher : prêts ou partiels" },
      { "owned", "Afficher : plans possédés" }, { "tofind", "Afficher : plans à obtenir" } }, C.only)
  C.only = nonly

  local ly = sy + 38
  -- dans un domaine (Vaisseau, FPS…) : filtres + liste, au lieu des sous-tuiles
  cur = C.node or root          -- le fil d'Ariane ou ◀ a pu changer de niveau pendant ce dessin
  local dom = cur ~= root and cur or nil
  if dom then
    while dom.parent and dom.parent ~= root do dom = dom.parent end
    C.node, cur = dom, dom
    ly = filters(dom, x + 12, ly, lw - 24) + 2
  end
  local lh = h - (ly - y) - 8
  if dom or C.q ~= "" or #cur.children == 0 then
    local rows = {}
    local src = (dom or C.q ~= "") and cur.all or cur.bps
    for _, b in ipairs(src) do
      local hit = W.search_match(b.name, C.q)
      if not hit then
        for _, s in ipairs(b.slots) do
          for _, o in ipairs(s.opts) do if W.search_match(o.mat, C.q) then hit = true end end
        end
      end
      if hit and pass_filter(b) and (not dom or (match_f(b, 4) and match_x(b))) then rows[#rows + 1] = b end
    end
    ui.text(#rows .. L(" plan(s)"), x + 14, ly, T.dim, "small")
    bp_list(x + 8, ly + 18, lw - 16, lh - 18, rows)
  else
    grid(x + 8, ly, lw - 16, lh, cur.children)
  end

  detail(x + lw + 10, y, w - lw - 10, h, app)
end

return C
