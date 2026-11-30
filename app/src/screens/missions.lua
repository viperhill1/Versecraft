-- Écran Missions : navigateur des contrats du jeu, par donneur de contrat, avec les rangs requis
-- et les séries (une mission en débloque une autre). Données : missions.lua (fichiers du jeu).
local ui = require("lib.ui")
local W = require("src.widgets")
local S = require("src.store")
local L = require("lib.i18n").L
local T = ui.theme

local M = { q = "", sys = "all", only = "all", sel = nil, open = nil, jump = nil }

-- Guildes du jeu (dossiers des générateurs de contrats)
local GUILDS = {
  mercenary_guild = "Guilde des mercenaires",
  thecouncil_guild = "Le Conseil",
  interstellartransport_guild = "Guilde du transport",
  unitedresourceworkers_guild = "Guilde des ressources",
  academyofsciences_guild = "Académie des sciences",
  imperialsportsfederation_guild = "Fédération des sports",
  yearspecificcontent = "Événements",
  missionproviders = "Donneurs indépendants",
  thebackpocket = "The Back Pocket",
  tutorial = "Tutoriel",
  autres = "Autres",
}
local GUILD_ORDER = { "mercenary_guild", "thecouncil_guild", "interstellartransport_guild", "unitedresourceworkers_guild",
  "academyofsciences_guild", "imperialsportsfederation_guild", "missionproviders", "thebackpocket", "yearspecificcontent",
  "autres", "tutorial" }

local NOBODY = "Sans donneur"

-- Index (refait quand les missions changent) ---------------------------------
local IX = {}
local function index()
  local D = S.missions
  if IX.src == D and IX.bp == S.crafting then return IX end
  IX = { src = D, bp = S.crafting, by = {}, list = {}, giveBy = {}, needBy = {}, ok = {} }
  for mi, m in ipairs(D and D.missions or {}) do
    -- missions internes (nom technique, ex. « MW_CH3 ») : ignorées
    if m.title:find("^[%w_%-]+$") and m.title:find("_") then goto continue end
    local who = (m.contractor and not m.contractor:find("^~")) and m.contractor or NOBODY
    local c = IX.by[who]
    if not c then
      c = { name = who, guild = m.guild or "autres", missions = {}, plans = 0, scope = nil }
      IX.by[who] = c
      IX.list[#IX.list + 1] = c
    end
    c.missions[#c.missions + 1] = mi
    if #S.mission_rewards(mi) > 0 then c.plans = c.plans + 1 end
    if m.scope and not c.scope then c.scope = m.scope end
    for _, g in ipairs(m.gives or {}) do
      IX.giveBy[g.tag] = IX.giveBy[g.tag] or {}
      table.insert(IX.giveBy[g.tag], mi)
    end
    for _, t in ipairs(m.needs and m.needs.tags or {}) do
      IX.needBy[t] = IX.needBy[t] or {}
      table.insert(IX.needBy[t], mi)
    end
    IX.ok[mi] = who
    ::continue::
  end
  table.sort(IX.list, function(a, b) return a.name < b.name end)
  return IX
end

-- Missions qui débloquent / qui sont débloquées par une mission
local function unlocked_by(m)
  local out, seen = {}, {}
  for _, t in ipairs(m.needs and m.needs.tags or {}) do
    for _, mi in ipairs(IX.giveBy[t] or {}) do if not seen[mi] then seen[mi] = true; out[#out + 1] = mi end end
  end
  return out
end
local function unlocks(m, self)
  local out, seen = {}, { [self] = true }
  for _, g in ipairs(m.gives or {}) do
    for _, mi in ipairs(IX.needBy[g.tag] or {}) do if not seen[mi] then seen[mi] = true; out[#out + 1] = mi end end
  end
  return out
end

-- Filtres --------------------------------------------------------------------
local function has_system(m)
  if M.sys == "all" then return true end
  if #(m.systems or {}) == 0 then return true end
  for _, s in ipairs(m.systems) do if s == M.sys then return true end end
  return false
end

local function matches(mi, m)
  if not IX.ok[mi] then return false end
  if not has_system(m) then return false end
  if M.only == "plans" and #S.mission_rewards(mi) == 0 then return false end
  if M.only == "items" and not m.items then return false end
  if M.only == "series" and not (m.needs or m.gives) then return false end
  if M.only == "legal" and m.illegal then return false end
  if M.only == "illegal" and not m.illegal then return false end
  if M.q ~= "" then
    if W.search_match(m.title, M.q) or W.search_match(m.contractor or "", M.q) or W.search_match(m.type or "", M.q) then return true end
    for _, r in ipairs(S.mission_rewards(mi)) do if W.search_match(r.bp.name, M.q) then return true end end
    for _, it in ipairs(m.items or {}) do if W.search_match(it.name, M.q) then return true end end
    return false
  end
  return true
end

-- Liste des donneurs (gauche) -------------------------------------------------
function M.draw(x, y, w, h, app)
  if not (S.missions and S.missions.missions) then
    local cy = ui.panel(x, y, w, h, "Missions")
    ui.text("Fais « Mettre à jour » pour lire les missions du jeu.", x + 16, cy + 10, T.dim)
    return
  end
  local ix = index()
  if M.jump then
    -- lien d'une série : ouvre le donneur de la mission visée et la déplie
    local m = S.missions.missions[M.jump]
    if m then M.sel = m.contractor or NOBODY; M.open = M.jump; M.q = ""; ui.scroll_reset("mis_list") end
    M.jump = nil
  end
  local lw = math.floor(math.min(380, w * 0.3))
  local cy = ui.panel(x, y, lw, h, "Donneurs de contrats")
  local q = ui.input("mis_q", x + 12, cy, lw - 24, 28, M.q, { placeholder = "Mission, donneur, plan, objet…" })
  if q ~= M.q then M.q = q; ui.scroll_reset("mis_list") end
  cy = cy + 36
  local systems = { { "all", "Tous les systèmes" }, { "Stanton", "Stanton" }, { "Pyro", "Pyro" }, { "Nyx", "Nyx" } }
  local v = ui.dropdown("mis_sys", x + 12, cy, math.floor((lw - 30) / 2), 28, systems, M.sys)
  if v ~= M.sys then M.sys = v end
  local onlys = { { "all", "Toutes" }, { "plans", "Donnent des plans" }, { "items", "Donnent des objets" },
    { "series", "En série" }, { "legal", "Légales" }, { "illegal", "Illégales" } }
  local o = ui.dropdown("mis_only", x + 18 + math.floor((lw - 30) / 2), cy, math.floor((lw - 30) / 2), 28, onlys, M.only)
  if o ~= M.only then M.only = o end
  cy = cy + 38

  -- donneurs groupés par guilde, avec le nombre de missions qui passent les filtres
  local groups, total = {}, 0
  for _, c in ipairs(ix.list) do
    local n = 0
    for _, mi in ipairs(c.missions) do if matches(mi, S.missions.missions[mi]) then n = n + 1 end end
    if n > 0 then
      groups[c.guild] = groups[c.guild] or {}
      table.insert(groups[c.guild], { c = c, n = n })
      total = total + n
    end
  end
  local lh = h - (cy - y) - 8
  ui.scroll_begin("mis_givers", x + 8, cy, lw - 16, lh)
  local yy = cy
  if ui.row(x + 8, yy, lw - 16, 28, M.sel == nil) then M.sel = nil; M.open = nil; ui.scroll_reset("mis_list") end
  ui.text("Toutes les missions", x + 18, yy + 6, M.sel == nil and T.accent or T.text, "bold", lw - 110)
  ui.text(tostring(total), x + lw - 80, yy + 6, T.dim, "small", 56, "right")
  yy = yy + 32
  local order = {}
  for _, g in ipairs(GUILD_ORDER) do order[#order + 1] = g end
  for g in pairs(groups) do if not GUILDS[g] then order[#order + 1] = g end end
  for _, g in ipairs(order) do
    local lst = groups[g]
    if lst then
      ui.text(ui.upper(L(GUILDS[g] or g)), x + 16, yy + 6, T.accent, "small")
      yy = yy + 24
      for _, e in ipairs(lst) do
        local sel = M.sel == e.c.name
        if ui.row(x + 8, yy, lw - 16, 26, sel) then M.sel = e.c.name; M.open = nil; ui.scroll_reset("mis_list") end
        ui.text(e.c.name == NOBODY and L(NOBODY) or e.c.name, x + 24, yy + 5, sel and T.accent or T.text, nil, lw - 124)
        if e.c.plans > 0 then ui.text("★", x + lw - 88, yy + 5, T.warn, "small") end
        ui.text(tostring(e.n), x + lw - 80, yy + 5, T.dim, "small", 56, "right")
        yy = yy + 27
      end
      yy = yy + 6
    end
  end
  ui.scroll_end(yy - cy + 4)

  M.draw_list(x + lw + 10, y, w - lw - 10, h, app)
end

-- Échelle de rangs d'une carrière --------------------------------------------
local function rank_ladder(scopeKey, x, y, w)
  local sc = S.missions.scopes and S.missions.scopes[scopeKey]
  if not sc or #(sc.ranks or {}) == 0 or #sc.ranks > 12 then return y end
  ui.text(L("Rangs : ") .. L(sc.name or ""), x, y, T.dim, "small")
  y = y + 18
  local ranks = {}
  for _, r in ipairs(sc.ranks) do if (r.minRep or 0) >= 0 then ranks[#ranks + 1] = r end end
  local cx = x
  for i, r in ipairs(ranks) do
    local lab = L(r.name) .. "  " .. ui.fmt(r.minRep or 0, 0)
    local tw = ui.fonts.small:getWidth(ui.tr(lab)) + 16
    if cx + tw > x + w then cx = x; y = y + 28 end
    ui.rect(cx, y, tw, 22, T.panel2, 4)
    ui.outline(cx, y, tw, 22, T.line, 4)
    ui.text(lab, cx + 8, y + 4, T.text, "small")
    cx = cx + tw + (i < #ranks and 14 or 0)
    if i < #ranks then ui.text("›", cx - 11, y + 3, T.dim, "small") end
  end
  return y + 32
end

-- Texte d'un lien de série
local function series_text(prefix, list, count)
  local m1 = S.missions.missions[list[1]]
  local s
  if count and count >= 100 then
    -- objectif d'événement (des milliers de missions faites par tous les joueurs)
    s = prefix .. L("objectif de l'événement (%s missions) : "):format(ui.fmt(count, 0)) .. "« " .. (m1 and m1.title or "?") .. " »"
  else
    s = prefix .. ((count and count > 1) and (count .. " × ") or "") .. "« " .. (m1 and m1.title or "?") .. " »"
  end
  if #list > 1 then s = s .. L(" (+%d autres)"):format(#list - 1) end
  return s
end

-- Groupes de la liste : sans condition, par rang, puis en série
local function sections(mis)
  local free, ranked, chained = {}, {}, {}
  for _, mi in ipairs(mis) do
    local m = S.missions.missions[mi]
    if m.minRank then
      local k = m.minRank
      ranked[k] = ranked[k] or { rep = m.minRep or 0, list = {} }
      table.insert(ranked[k].list, mi)
    elseif m.needs then chained[#chained + 1] = mi
    else free[#free + 1] = mi end
  end
  local out = {}
  if #free > 0 then out[#out + 1] = { title = L("Disponibles sans condition"), list = free } end
  local rk = {}
  for k, v in pairs(ranked) do rk[#rk + 1] = { k = k, v = v } end
  table.sort(rk, function(a, b) return a.v.rep < b.v.rep end)
  for _, r in ipairs(rk) do out[#out + 1] = { title = L("Rang requis : ") .. L(r.k), list = r.v.list } end
  if #chained > 0 then out[#out + 1] = { title = L("Débloquées par d'autres missions (séries)"), list = chained } end
  return out
end

-- Carte d'une mission ---------------------------------------------------------
local function card_lines(mi, m)
  local lines = {}
  local ub = unlocked_by(m)
  if #ub > 0 then lines[#lines + 1] = { "after", ub } end
  local ul = unlocks(m, mi)
  if #ul > 0 then lines[#lines + 1] = { "next", ul } end
  return lines
end

local function detail_rows(mi, m)
  local rows = {}
  local function add(k, v) if v and v ~= "" then rows[#rows + 1] = { k, v } end end
  if m.faction and m.faction ~= m.contractor then add(L("Faction"), m.faction) end
  local pl = {}
  for _, p in ipairs(m.places or {}) do if not p:find("^@") then pl[#pl + 1] = p end end
  add(L("Lieux"), #pl > 0 and table.concat(pl, ", ") or nil)
  if m.minRank then add(L("Rang minimum"), L(m.minRank) .. ((m.minRep or 0) > 0 and (" (" .. ui.fmt(m.minRep, 0) .. " rep)") or "")) end
  if m.maxRank and (m.maxRep or 0) > (m.minRep or 0) then add(L("Plus offerte à partir de"), L(m.maxRank)) end
  local reps = {}
  for _, r in ipairs(m.reps or {}) do reps[#reps + 1] = "+" .. ui.fmt(r.amount, 0) .. (r.faction and (" " .. r.faction) or "") end
  add(L("Réputation gagnée"), #reps > 0 and table.concat(reps, ", ") or nil)
  if m.reward then add(L("Récompense fixe"), ui.fmt(m.reward, 0) .. " aUEC") end
  if m.buyIn then add(L("Mise de départ"), ui.fmt(m.buyIn, 0) .. " aUEC") end
  local its = {}
  for _, it in ipairs(m.items or {}) do its[#its + 1] = (it.amount > 1 and (it.amount .. " × ") or "") .. it.name end
  add(L("Objets donnés"), #its > 0 and table.concat(its, ", ") or nil)
  if m.needs then add(L("Débloquée après"), L("%d mission(s) de la série"):format(m.needs.count or 1)) end
  if m.excludes then add(L("Plus offerte après"), L("%d mission(s) d'une autre série"):format(m.excludes.count or 1)) end
  local flags = {}
  if m.shared then flags[#flags + 1] = L("partageable") end
  if m.once then flags[#flags + 1] = L("une seule fois") end
  if (m.maxPlayers or 1) > 1 then flags[#flags + 1] = L("jusqu'à %d joueurs"):format(m.maxPlayers) end
  if m.event then flags[#flags + 1] = L("événement") end
  if m.illegal then flags[#flags + 1] = L("illégale") end
  add(L("À savoir"), #flags > 0 and table.concat(flags, " · ") or nil)
  return rows
end

local CARD = 54

local function card_height(mi, m, w)
  local h = CARD + 20 * #card_lines(mi, m)
  if M.open == mi then
    h = h + 12 + 22 * #detail_rows(mi, m)
    local rw = S.mission_rewards(mi)
    if #rw > 0 then h = h + 26 + 20 * math.min(#rw, 40) end
  end
  return h
end

local function draw_card(mi, m, x, y, w, i)
  local open = M.open == mi
  local hh = card_height(mi, m, w) - 6
  ui.rect(x, y, w, hh, open and { 0.12, 0.15, 0.21 } or (i % 2 == 0 and T.panel2 or { 0.09, 0.12, 0.17 }), 6)
  if open then ui.outline(x, y, w, hh, T.accent, 6, 1) end
  if ui.clicked(x, y, w, CARD - 6) then M.open = (not open) and mi or nil end
  -- ligne 1 : titre, plans, réputation
  local rw = S.mission_rewards(mi)
  local right = {}
  if #rw > 0 then
    local own = 0
    for _, r in ipairs(rw) do if S.is_owned(r.bp) then own = own + 1 end end
    right[#right + 1] = { L("★ %d plans"):format(#rw) .. (own > 0 and (" (" .. own .. " ✓)") or ""), T.warn }
  end
  if m.reps and m.reps[1] then right[#right + 1] = { "+" .. ui.fmt(m.reps[1].amount, 0) .. " rep", T.ok } end
  local rx = x + w - 12
  for k = #right, 1, -1 do
    local tw = ui.fonts.small:getWidth(ui.tr(right[k][1]))
    rx = rx - tw
    ui.text(right[k][1], rx, y + 8, right[k][2], "small")
    rx = rx - 14
  end
  ui.text((open and "▾ " or "▸ ") .. m.title, x + 12, y + 6, T.text, "bold", rx - x - 20)
  -- ligne 2 : donneur (en vue « toutes »), type, systèmes, badges
  local l2 = {}
  if M.sel == nil and m.contractor then l2[#l2 + 1] = m.contractor end
  if m.type then l2[#l2 + 1] = L(m.type) end
  if #(m.systems or {}) > 0 then l2[#l2 + 1] = table.concat(m.systems, ", ") end
  if m.minRank and M.sel == nil then l2[#l2 + 1] = L("rang ") .. L(m.minRank) end
  if m.once then l2[#l2 + 1] = L("une seule fois") end
  if m.shared then l2[#l2 + 1] = L("partageable") end
  if m.event then l2[#l2 + 1] = L("événement") end
  if m.illegal then l2[#l2 + 1] = L("illégale") end
  ui.text(table.concat(l2, "  ·  "), x + 12, y + 28, m.illegal and T.bad or T.dim, "small", w - 24)
  local yy = y + CARD - 4
  -- séries : cliquer ouvre l'autre mission
  for _, ln in ipairs(card_lines(mi, m)) do
    local txt = ln[1] == "after" and series_text(L("↳ Après : "), ln[2], m.needs and m.needs.count)
      or series_text(L("→ Débloque : "), ln[2])
    local tw = math.min(ui.fonts.small:getWidth(ui.tr(txt)), w - 36)
    local hov = ui.hover(x + 22, yy - 2, tw + 4, 18)
    ui.text(txt, x + 24, yy, hov and T.accent or T.accent2, "small", w - 36)
    if ui.clicked(x + 22, yy - 2, tw + 4, 18) then M.jump = ln[2][1] end
    yy = yy + 20
  end
  if open then
    yy = yy + 4
    ui.rect(x + 12, yy, w - 24, 1, { 1, 1, 1, 0.1 })
    yy = yy + 8
    for _, r in ipairs(detail_rows(mi, m)) do
      W.kv(r[1], r[2], x + 16, yy, w - 32)
      yy = yy + 22
    end
    if #rw > 0 then
      ui.text(L("PLANS QUE CETTE MISSION PEUT DONNER (%d)"):format(#rw), x + 16, yy + 6, T.accent, "small")
      yy = yy + 26
      for k = 1, math.min(#rw, 40) do
        local r = rw[k]
        local own = S.is_owned(r.bp)
        local p = (r.chance or 1) * (r.pick or 1)
        ui.text((own and "✓ " or "• ") .. r.bp.name, x + 24, yy, own and T.ok or T.text, "small", w - 140)
        ui.text(p >= 0.99 and L("garanti") or ui.pct(p, 1), x + w - 112, yy, T.dim, "small", 96, "right")
        yy = yy + 20
      end
    end
  end
end

-- Liste des missions (droite) --------------------------------------------------
function M.draw_list(x, y, w, h, app)
  local c = M.sel and IX.by[M.sel]
  local title = c and (c.name == NOBODY and L(NOBODY) or c.name) or L("Toutes les missions")
  local cy = ui.panel(x, y, w, h, "Missions")
  ui.text(title, x + 16, cy, T.text, "big", w - 32)
  cy = cy + 34
  if c then
    ui.text(L(GUILDS[c.guild] or c.guild), x + 16, cy, T.dim, "small")
    cy = cy + 22
    if c.scope then cy = rank_ladder(c.scope, x + 16, cy, w - 32) end
  else
    ui.text("Choisis un donneur à gauche pour voir ses rangs et ses séries, ou cherche une mission.", x + 16, cy, T.dim, "small", w - 32)
    cy = cy + 26
  end
  local mis = {}
  for _, mi in ipairs(c and c.missions or {}) do
    if matches(mi, S.missions.missions[mi]) then mis[#mis + 1] = mi end
  end
  if not c then
    for mi, m in ipairs(S.missions.missions) do if matches(mi, m) then mis[#mis + 1] = mi end end
    table.sort(mis, function(a, b)
      local ma, mb = S.missions.missions[a], S.missions.missions[b]
      if (ma.contractor or "") ~= (mb.contractor or "") then return (ma.contractor or "") < (mb.contractor or "") end
      return ma.title < mb.title
    end)
  end
  if #mis == 0 then
    ui.text("Aucune mission ne correspond aux filtres.", x + 16, cy + 8, T.dim)
    return
  end
  local secs = c and sections(mis) or { { title = L("%d missions"):format(#mis), list = mis } }
  local lh = h - (cy - y) - 8
  -- seules les cartes visibles sont dessinées (la liste « toutes » est longue)
  local sy = ui.scroll_begin("mis_list", x + 8, cy, w - 16, lh) or 0
  local yy = cy
  local cw = w - 32
  for _, sec in ipairs(secs) do
    ui.text(ui.upper(sec.title) .. "  (" .. #sec.list .. ")", x + 16, yy + 4, T.accent, "small")
    yy = yy + 24
    for i, mi in ipairs(sec.list) do
      local m = S.missions.missions[mi]
      local ch = card_height(mi, m, cw)
      if yy + ch >= cy + sy - 40 and yy <= cy + sy + lh + 40 then
        draw_card(mi, m, x + 12, yy, cw, i)
      end
      yy = yy + ch
    end
    yy = yy + 8
  end
  ui.scroll_end(yy - cy + 4)
end

return M
