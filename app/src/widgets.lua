-- Widgets composés : tableau triable avec défilement
local ui = require("lib.ui")
local T = ui.theme
local W = {}

local sorts = {}

W.METHOD = {
  ship = { "Vaisseau", { 0.35, 0.75, 0.98 }, 1 }, roc = { "ROC", { 0.95, 0.65, 0.30 }, 2 },
  fps = { "À pied", { 0.55, 0.88, 0.50 }, 3 },
}
function W.method(m)
  local x = W.METHOD[m or ""]
  if x then return x[1], x[2] end
  return "—", ui.theme.dim
end

-- cols: { {label=, w= (px ou fraction<=1), text=function(r) -> s, color, sort=function(r)->v, align=} }
-- opt: selected(r)->bool, rowH, empty
function W.table(id, x, y, w, h, cols, rows, opt)
  opt = opt or {}
  local rh = opt.rowH or 24
  local hh = 24
  -- largeurs
  local fixed, fracs = 0, 0
  for _, c in ipairs(cols) do if c.w > 1 then fixed = fixed + c.w else fracs = fracs + c.w end end
  local avail = math.max(0, w - fixed - 8)
  local xs, cx = {}, x + 4
  for i, c in ipairs(cols) do
    local cw = c.w > 1 and c.w or (avail * c.w / math.max(fracs, 1e-9))
    xs[i] = { cx, cw }
    cx = cx + cw
  end
  -- tri
  local s = sorts[id]
  if s and cols[s.col] and cols[s.col].sort then
    local key = cols[s.col].sort
    local sorted = {}
    for i, r in ipairs(rows) do sorted[i] = r end
    table.sort(sorted, function(a, b)
      local va, vb = key(a), key(b)
      if va == vb then return false end
      if va == nil then return false elseif vb == nil then return true end
      if s.desc then return va > vb else return va < vb end
    end)
    rows = sorted
  end
  -- en-tête
  ui.rect(x, y, w, hh, T.panel2)
  for i, c in ipairs(cols) do
    local cx2, cw = xs[i][1], xs[i][2]
    local lab = c.label
    if s and s.col == i then lab = lab .. (s.desc and " ▼" or " ▲") end
    ui.text(lab, cx2 + 4, y + 5, (s and s.col == i) and T.accent or T.dim, "small", cw - 8, c.align)
    if c.sort and ui.clicked(cx2, y, cw, hh) then
      if s and s.col == i then s.desc = not s.desc else sorts[id] = { col = i, desc = c.desc or false } end
      s = sorts[id]
    end
  end
  -- lignes
  local clickedRow
  ui.scroll_begin(id, x, y + hh, w, h - hh)
  local sy = ui.state.scroll[id].y
  local first = math.max(1, math.floor(sy / rh) + 1)
  local last = math.min(#rows, first + math.ceil((h - hh) / rh) + 1)
  for i = first, last do
    local r = rows[i]
    local ry = y + hh + (i - 1) * rh
    if i % 2 == 0 then ui.rect(x, ry, w, rh, { 1, 1, 1, 0.02 }) end
    if ui.row(x, ry, w, rh, opt.selected and opt.selected(r)) then clickedRow = r end
    for ci, c in ipairs(cols) do
      local cx2, cw = xs[ci][1], xs[ci][2]
      if c.draw then
        c.draw(r, cx2 + 4, ry, cw - 8, rh)
      else
        local txt, col = c.text(r)
        ui.text(txt, cx2 + 4, ry + math.floor((rh - 17) / 2), col, nil, cw - 8, c.align)
      end
    end
  end
  if #rows == 0 then ui.text(opt.empty or "Aucun résultat", x + 12, y + hh + 10, T.dim) end
  ui.scroll_end(#rows * rh + 4)
  return clickedRow, rows
end

-- Libellé + valeur sur une ligne
function W.kv(label, value, x, y, w, color)
  ui.text(label, x, y, T.dim, "small")
  ui.text(value, x + 140, y - 1, color or T.text, nil, w - 140)
  return y + 22
end

function W.search_match(name, q)
  if not q or q == "" then return true end
  q = q:lower()
  if name:lower():find(q, 1, true) then return true end
  local fr = require("lib.i18n").gn(name)          -- nom français du jeu (si ce réglage est choisi)
  return fr ~= name and fr:lower():find(q, 1, true) ~= nil
end

return W
