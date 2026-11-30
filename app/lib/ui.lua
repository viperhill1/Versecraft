-- Mini-bibliothèque d'interface en mode immédiat pour LÖVE
local utf8 = require("utf8")
local lg = love.graphics

local ui = {}

ui.theme = {
  -- « Industriel ambre » : graphite chaud + ambre, accent sarcelle
  bg = { 0.045, 0.047, 0.052 }, panel = { 0.078, 0.080, 0.088 }, panel2 = { 0.110, 0.112, 0.122 },
  line = { 0.25, 0.23, 0.20 }, text = { 0.93, 0.91, 0.87 }, dim = { 0.60, 0.58, 0.54 },
  accent = { 1.00, 0.63, 0.16 }, accent2 = { 0.30, 0.86, 0.78 },
  ok = { 0.42, 0.88, 0.42 }, warn = { 1.00, 0.84, 0.36 }, bad = { 1.00, 0.36, 0.30 },
  hover = { 0.16, 0.145, 0.125 }, sel = { 0.30, 0.19, 0.06 },
}
local T = ui.theme

ui.rarity = {
  common = { 0.78, 0.78, 0.76 }, uncommon = { 0.42, 0.88, 0.50 }, rare = { 0.36, 0.66, 1.00 },
  epic = { 0.78, 0.50, 1.00 }, legendary = { 1.00, 0.76, 0.28 },
}

local st = {
  mx = 0, my = 0, down = false, pressed = false, released = false, wheel = 0,
  focus = nil, active = nil, text = {}, keys = {}, offx = 0, offy = 0, clip = nil,
  scroll = {}, stack = {}, cursorBlink = 0,
}
ui.state = st

function ui.load()
  local R = APP_ROOT or ""
  local F = R .. "assets/Rajdhani-Medium.ttf"
  local SB = R .. "assets/Rajdhani-SemiBold.ttf"
  local B = R .. "assets/Rajdhani-Bold.ttf"
  local FB = R .. "assets/DejaVuSans.ttf"
  local function font(path, size)
    local f = lg.newFont(path, size)
    f:setFallbacks(lg.newFont(FB, math.floor(size * 0.86)))
    return f
  end
  ui.fonts = {
    small = font(SB, 14), normal = font(F, 16), medium = font(B, 19),
    bold = font(B, 16), big = font(B, 26), huge = font(B, 46), title = font(B, 30),
  }
  lg.setFont(ui.fonts.normal)
end

-- Événements -----------------------------------------------------------
function ui.mousepressed(x, y, b) if b == 1 then st.pressed = true; st.down = true end end
function ui.mousereleased(x, y, b) if b == 1 then st.released = true; st.down = false end end
function ui.wheelmoved(x, y) st.wheel = st.wheel + y end
function ui.textinput(t) st.text[#st.text + 1] = t end
function ui.keypressed(k)
  -- le modificateur est lu au moment de la touche (pas plus tard dans l'image suivante)
  if love.keyboard.isDown("lctrl", "rctrl", "lgui", "rgui") and #k == 1 then k = "ctrl+" .. k end
  st.keys[#st.keys + 1] = k
end

function ui.begin_frame(dt)
  st.mx, st.my = love.mouse.getPosition()
  st.cursorBlink = (st.cursorBlink + dt) % 1
  st.hoverAny = false
  st.clickConsumed = false
  if st.pressed then st.focusTouched = false end
end

function ui.end_frame()
  if st.pressed and not st.focusTouched then st.focus = nil end
  st.pressed, st.released, st.wheel = false, false, 0
  st.text, st.keys = {}, {}
  if not st.down then st.active = nil end
  love.keyboard.setTextInput(st.focus ~= nil)
end

function ui.has_focus() return st.focus ~= nil end

-- Géométrie ------------------------------------------------------------
local function local_mouse() return st.mx - st.offx, st.my - st.offy end

local function in_clip()
  local c = st.clip
  if not c then return true end
  return st.mx >= c[1] and st.mx < c[1] + c[3] and st.my >= c[2] and st.my < c[2] + c[4]
end

function ui.hover(x, y, w, h)
  if st.blocked then return false end
  -- une liste déroulante ouverte passe devant tout le reste
  local d = st.dd
  if d and not d.done and not st.inOverlay and d.rx and st.mx >= d.rx and st.mx < d.rx + d.rw and st.my >= d.ry and st.my < d.ry + d.rh then
    return false
  end
  local mx, my = local_mouse()
  return mx >= x and mx < x + w and my >= y and my < y + h and in_clip()
end

function ui.clicked(x, y, w, h)
  if st.released and not st.clickConsumed and ui.hover(x, y, w, h) then
    st.clickConsumed = true
    return true
  end
  return false
end

-- Dessin ---------------------------------------------------------------
function ui.color(c, a) lg.setColor(c[1], c[2], c[3], a or c[4] or 1) end

-- Formes « coins coupés » (haut-gauche et bas-droite), style HUD
local function chamfer_pts(x, y, w, h, k)
  k = math.min(k, w / 3, h / 3)
  return { x + k, y, x + w, y, x + w, y + h - k, x + w - k, y + h, x, y + h, x, y + k }
end

function ui.rect(x, y, w, h, c, r, mode)
  ui.color(c)
  if r and r > 0 and w > 6 and h > 6 then
    lg.polygon(mode or "fill", chamfer_pts(x, y, w, h, r * 1.6))
  else
    lg.rectangle(mode or "fill", x, y, w, h)
  end
end

function ui.outline(x, y, w, h, c, r, a)
  ui.color(c, a)
  lg.setLineWidth(1)
  if r and r > 0 then lg.polygon("line", chamfer_pts(x + 0.5, y + 0.5, w - 1, h - 1, r * 1.6))
  else lg.rectangle("line", x + 0.5, y + 0.5, w - 1, h - 1) end
end

-- Fond : grille fine
function ui.background(w, h)
  lg.clear(T.bg)
  ui.color(T.line, 0.10)
  for gx = 0, w, 40 do lg.line(gx + 0.5, 0, gx + 0.5, h) end
  for gy = 0, h, 40 do lg.line(0, gy + 0.5, w, gy + 0.5) end
end

local UP = { ["é"]="É", ["è"]="È", ["ê"]="Ê", ["à"]="À", ["â"]="Â", ["ç"]="Ç", ["î"]="Î", ["ô"]="Ô", ["û"]="Û", ["ù"]="Ù", ["ë"]="Ë", ["ï"]="Ï" }
local I18N = require("lib.i18n")
ui.i18n = I18N
function ui.tr(s) return I18N.tr(s) end

function ui.upper(s)
  s = I18N.tr(s):upper()
  for k, v in pairs(UP) do s = s:gsub(k, v) end
  return s
end

function ui.panel(x, y, w, h, title)
  ui.rect(x, y, w, h, T.panel, 6)
  ui.outline(x, y, w, h, T.line, 6)
  -- équerres d'angle
  ui.color(T.accent, 0.8); lg.setLineWidth(2)
  lg.line(x + w - 18, y + 1, x + w - 1, y + 1, x + w - 1, y + 18)
  lg.line(x + 1, y + h - 18, x + 1, y + h - 1, x + 18, y + h - 1)
  lg.setLineWidth(1)
  if title then
    ui.rect(x + 10, y + 9, 4, 14, T.accent)
    lg.setFont(ui.fonts.bold)
    ui.color(T.accent)
    local t = ui.upper(ui.tr(title))
    lg.print(t, x + 20, y + 6)
    local tw = ui.fonts.bold:getWidth(t)
    ui.color(T.line, 0.9); lg.line(x + 28 + tw, y + 16.5, x + w - 30, y + 16.5)
    lg.setFont(ui.fonts.normal)
    return y + 32
  end
  return y + 8
end

function ui.text(s, x, y, c, font, limitW, align)
  if font then lg.setFont(ui.fonts[font] or font) end
  ui.color(c or T.text)
  s = ui.tr(tostring(s))
  if limitW then
    local f = lg.getFont()
    if f:getWidth(s) > limitW then
      align = nil
      while #s > 1 and f:getWidth(s .. "…") > limitW do
        local off = utf8.offset(s, -1)
        s = s:sub(1, (off or #s) - 1)
      end
      s = s .. "…"
    end
    if align then lg.printf(s, x, y, limitW, align) else lg.print(s, x, y) end
  else
    lg.print(s, x, y)
  end
  if font then lg.setFont(ui.fonts.normal) end
end

function ui.wrap(s, x, y, w, c, font)
  if font then lg.setFont(ui.fonts[font]) end
  ui.color(c or T.text)
  s = ui.tr(tostring(s))
  lg.printf(s, x, y, w)
  local _, lines = lg.getFont():getWrap(s, w)
  local h = #lines * lg.getFont():getHeight()
  if font then lg.setFont(ui.fonts.normal) end
  return h
end

-- Widgets --------------------------------------------------------------
function ui.button(label, x, y, w, h, opt)
  opt = opt or {}
  local hov = ui.hover(x, y, w, h)
  if hov then st.hoverAny = true end
  local bg = opt.active and T.sel or (hov and T.hover or (opt.bg or T.panel2))
  ui.rect(x, y, w, h, bg, 3)
  ui.outline(x, y, w, h, opt.active and T.accent or (opt.border or (hov and T.dim or T.line)), 3)
  if opt.active then ui.rect(x + 6, y + h - 2, w - 12, 2, T.accent) end
  lg.setFont(ui.fonts[opt.font or "normal"])
  local f = lg.getFont()
  ui.color(opt.disabled and T.dim or (opt.color or (opt.active and T.accent or T.text)))
  lg.printf(ui.tr(label), x + 4, y + math.floor((h - f:getHeight()) / 2), w - 8, opt.align or "center")
  lg.setFont(ui.fonts.normal)
  if opt.disabled then return false end
  return ui.clicked(x, y, w, h)
end

-- Ligne cliquable (listes)
function ui.row(x, y, w, h, selected)
  local hov = ui.hover(x, y, w, h)
  if selected then ui.rect(x, y, w, h, T.sel)
  elseif hov then ui.rect(x, y, w, h, T.hover) end
  return ui.clicked(x, y, w, h)
end

-- Champ texte. filter = "number" pour n'accepter que des chiffres
function ui.input(id, x, y, w, h, text, opt)
  opt = opt or {}
  text = text or ""
  local hov = ui.hover(x, y, w, h)
  if st.pressed and hov then st.focus = id; st.focusTouched = true end
  local focused = st.focus == id
  local submitted = false
  if focused then
    for _, t in ipairs(st.text) do
      if opt.filter ~= "number" or t:match("^[%d%.,]$") then text = text .. (t == "," and "." or t) end
    end
    for _, k in ipairs(st.keys) do
      if k == "backspace" then
        local off = utf8.offset(text, -1)
        if off then text = text:sub(1, off - 1) end
      elseif k == "ctrl+v" then
        local clip = (love.system.getClipboardText() or ""):gsub("[\r\n]+", " "):gsub('^%s*"?', ""):gsub('"?%s*$', "")
        if opt.filter == "number" then clip = clip:gsub(",", "."):gsub("[^%d%.]", "") end
        text = text .. clip
      elseif k == "ctrl+a" or k == "ctrl+x" then
        if k == "ctrl+x" then love.system.setClipboardText(text) end
        text = ""
      elseif k == "ctrl+c" then love.system.setClipboardText(text)
      elseif k == "return" or k == "kpenter" then submitted = true
      elseif k == "escape" then st.focus = nil
      elseif k == "tab" then st.focus = nil end
    end
  end
  ui.rect(x, y, w, h, T.bg, 3)
  ui.outline(x, y, w, h, focused and T.accent or T.line, 3)
  local f = lg.getFont()
  local ty = y + math.floor((h - f:getHeight()) / 2)
  lg.push("all")
  local sx, sy = lg.transformPoint(x + 4, y)
  lg.intersectScissor(sx, sy, w - 8, h)
  local tw = f:getWidth(text)
  local shift = math.max(0, tw - (w - 14))
  if text == "" and opt.placeholder and not focused then
    ui.color(T.dim); lg.print(ui.tr(opt.placeholder), x + 6, ty)
  else
    ui.color(T.text); lg.print(text, x + 6 - shift, ty)
  end
  if focused and st.cursorBlink < 0.55 then
    ui.color(T.accent); lg.rectangle("fill", x + 7 + tw - shift, ty + 1, 1, f:getHeight() - 2)
  end
  lg.pop()
  return text, submitted, focused
end

-- Champ de qualité : affiche « Q 500 » ; clic = saisie au clavier (chiffres), Entrée ou clic ailleurs = valider,
-- Échap = annuler. La molette fait ±25. Retourne la valeur (bornée lo…hi) et true si elle a changé.
st.qbuf = {}
function ui.qinput(id, x, y, w, h, value, opt)
  opt = opt or {}
  local lo, hi = opt.lo or 0, opt.hi or 1000
  local function commit(b)
    local n = tonumber(b)
    if not n then return value, false end
    n = math.max(lo, math.min(hi, math.floor(n + 0.5)))
    return n, n ~= value
  end
  if st.focus ~= id then
    local b = st.qbuf[id]
    if b then st.qbuf[id] = nil; return commit(b) end           -- focus perdu (clic ailleurs) : on valide
    local hov = ui.hover(x, y, w, h)
    ui.rect(x, y, w, h, hov and T.hover or T.bg, 3)
    ui.outline(x, y, w, h, hov and T.accent or T.line, 3)
    ui.text((opt.prefix or "Q ") .. value, x, y + math.floor((h - ui.fonts.bold:getHeight()) / 2), opt.color or T.text, "bold", w, "center")
    if hov and st.wheel ~= 0 and not st.blocked then
      local nv = math.max(lo, math.min(hi, value + (st.wheel > 0 and 1 or -1) * (opt.wheelStep or 25)))
      st.wheel = 0
      if nv ~= value then return nv, true end
    end
    if st.pressed and hov then
      st.focus = id; st.focusTouched = true; st.clickConsumed = true
      st.qbuf[id] = ""
    end
    return value, false
  end
  local esc = false
  for _, k in ipairs(st.keys) do if k == "escape" then esc = true end end
  local txt, sub = ui.input(id, x, y, w, h, st.qbuf[id] or "", { filter = "number", placeholder = tostring(value) })
  txt = txt:gsub("[^%d]", ""):sub(1, 4)
  if esc then st.qbuf[id] = nil; st.focus = nil; return value, false end
  if txt == "" then ui.text(tostring(value), x, y + math.floor((h - ui.fonts.bold:getHeight()) / 2), T.dim, "bold", w, "center") end
  if sub then st.focus = nil; st.qbuf[id] = nil; return commit(txt) end
  st.qbuf[id] = txt
  return value, false
end

-- Bouton qui fait défiler une liste d'options {value,label}
function ui.cycle(x, y, w, h, options, value, prefix)
  local idx = 1
  for i, o in ipairs(options) do if o[1] == value then idx = i end end
  local label = ui.tr(prefix or "") .. ui.tr(options[idx][2])
  if ui.button(label .. "  ▸", x, y, w, h) then
    idx = idx % #options + 1
    return options[idx][1], true
  end
  return value, false
end

-- Curseur horizontal (valeur entière entre lo et hi). marks = { {pos=, color=} }
function ui.slider(id, x, y, w, value, lo, hi, opt)
  opt = opt or {}
  local h = 18
  local hov = ui.hover(x - 6, y - 4, w + 12, h + 8)
  if st.pressed and hov then st.active = id; st.clickConsumed = true; st.focusTouched = true end
  local changed = false
  if st.active == id and st.down then
    local mx = local_mouse()
    local t = math.max(0, math.min(1, (mx - x) / w))
    local nv = math.floor(lo + (hi - lo) * t + 0.5)
    if opt.step then nv = math.floor(nv / opt.step + 0.5) * opt.step end
    if nv ~= value then value = nv; changed = true end
  end
  if hov and st.wheel ~= 0 and not st.blocked then
    value = math.max(lo, math.min(hi, value + (st.wheel > 0 and 1 or -1) * (opt.wheelStep or 25)))
    st.wheel = 0; changed = true
  end
  -- piste
  ui.rect(x, y + h / 2 - 3, w, 6, T.bg)
  if opt.bands then
    for _, b in ipairs(opt.bands) do
      local bx = x + w * (b[1] - lo) / (hi - lo)
      local bw = w * (b[2] - b[1]) / (hi - lo)
      ui.rect(bx, y + h / 2 - 3, bw, 6, b[3])
    end
  else
    ui.rect(x, y + h / 2 - 3, w * (value - lo) / (hi - lo), 6, opt.color or T.accent)
  end
  for _, m in ipairs(opt.marks or {}) do
    local mx2 = x + w * (m.pos - lo) / (hi - lo)
    ui.rect(mx2 - 1, y, 2, h, m.color or T.dim)
  end
  local kx = x + w * (value - lo) / (hi - lo)
  ui.color((st.active == id or hov) and T.text or (opt.color or T.accent))
  lg.polygon("fill", kx, y + 1, kx + 6, y + h / 2, kx, y + h - 1, kx - 6, y + h / 2)
  return value, changed
end

-- Liste déroulante : options = { {valeur, libellé}, ... }
function ui.dropdown(id, x, y, w, h, options, value)
  local d = st.dd
  if d and d.id == id and d.done then
    st.dd = nil
    if d.result ~= nil then return d.result, d.result ~= value end
    return value, false
  end
  local label = options[1] and options[1][2] or ""
  for _, o in ipairs(options) do if o[1] == value then label = o[2] end end
  label = ui.tr(label)
  local open = d and d.id == id
  if ui.button(label .. (open and "  ▴" or "  ▾"), x, y, w, h, { align = "left", active = open, font = "small" }) then
    if open then st.dd = nil
    else
      local sx, sy = lg.transformPoint(x, y)
      st.dd = { id = id, opts = options, value = value, bx = sx, by = sy, bw = w, bh = h, scroll = 0, fresh = true }
    end
  end
  return value, false
end

-- À appeler à la fin du dessin : affiche la liste ouverte par-dessus tout
function ui.draw_overlays()
  local d = st.dd
  if not d or d.done then return end
  local W, H = lg.getDimensions()
  local ih = 26
  local total = #d.opts * ih
  local rh = math.min(total, 320)
  local rx, rw = d.bx, math.max(d.bw, 220)
  if rx + rw > W - 6 then rx = W - 6 - rw end
  local ry = d.by + d.bh + 2
  if ry + rh > H - 30 then ry = d.by - rh - 2 end
  d.rx, d.ry, d.rw, d.rh = rx, ry, rw, rh
  st.inOverlay = true
  local inside = st.mx >= rx and st.mx < rx + rw and st.my >= ry and st.my < ry + rh
  if inside and st.wheel ~= 0 then
    d.scroll = math.max(0, math.min(total - rh, d.scroll - st.wheel * 40)); st.wheel = 0
  end
  ui.rect(rx + 4, ry + 4, rw, rh, { 0, 0, 0, 0.45 })
  ui.rect(rx, ry, rw, rh, T.panel2)
  ui.outline(rx, ry, rw, rh, T.accent)
  lg.push("all")
  lg.setScissor(rx, ry, rw, rh)
  for i, o in ipairs(d.opts) do
    local iy = ry + (i - 1) * ih - d.scroll
    if iy + ih > ry and iy < ry + rh then
      local hov = inside and st.my >= iy and st.my < iy + ih
      if o[1] == d.value then ui.rect(rx + 1, iy, rw - 2, ih, T.sel) end
      if hov then ui.rect(rx + 1, iy, rw - 2, ih, T.hover) end
      ui.text(o[2], rx + 10, iy + 5, (o[1] == d.value) and T.accent or T.text, "small", rw - 24)
      if hov and st.released and not d.fresh then d.result = o[1]; d.done = true end
    end
  end
  lg.pop()
  if total > rh then
    local bh = math.max(20, rh * rh / total)
    ui.rect(rx + rw - 5, ry + (rh - bh) * d.scroll / (total - rh), 4, bh, T.dim)
  end
  -- clic à l'extérieur ou Échap : fermer
  local onButton = st.mx >= d.bx and st.mx < d.bx + d.bw and st.my >= d.by and st.my < d.by + d.bh
  if st.released and not inside and not onButton and not d.fresh then d.done = true end
  for _, k in ipairs(st.keys) do if k == "escape" then d.done = true end end
  if st.released then st.clickConsumed = true end
  d.fresh = false
  st.inOverlay = false
end

-- Barre de progression
function ui.bar(x, y, w, h, frac, c)
  frac = math.max(0, math.min(1, frac or 0))
  ui.rect(x, y, w, h, T.bg, 2)
  if frac > 0 then ui.rect(x, y, math.max(2, w * frac), h, c or T.accent, 2) end
end

-- Zones défilantes -------------------------------------------------------
function ui.scroll_begin(id, x, y, w, h)
  local s = st.scroll[id] or { y = 0, content = 0 }
  st.scroll[id] = s
  local hov = ui.hover(x, y, w, h)
  if hov and st.wheel ~= 0 and not st.blocked then
    s.y = s.y - st.wheel * 48
    st.wheel = 0
  end
  local maxY = math.max(0, s.content - h)
  s.y = math.max(0, math.min(s.y, maxY))
  st.stack[#st.stack + 1] = { id = id, x = x, y = y, w = w, h = h, offx = st.offx, offy = st.offy, clip = st.clip }
  lg.push("all")
  local sx, sy = lg.transformPoint(x, y)
  lg.intersectScissor(sx, sy, w, h)
  -- clip en coordonnées écran
  local nc = { sx, sy, w, h }
  if st.clip then
    local c = st.clip
    local x1, y1 = math.max(c[1], nc[1]), math.max(c[2], nc[2])
    local x2, y2 = math.min(c[1] + c[3], nc[1] + nc[3]), math.min(c[2] + c[4], nc[2] + nc[4])
    nc = { x1, y1, math.max(0, x2 - x1), math.max(0, y2 - y1) }
  end
  st.clip = nc
  lg.translate(0, -math.floor(s.y))
  st.offy = st.offy - math.floor(s.y)
  return s.y
end

function ui.scroll_end(contentHeight)
  local fr = table.remove(st.stack)
  lg.pop()
  st.offx, st.offy, st.clip = fr.offx, fr.offy, fr.clip
  local s = st.scroll[fr.id]
  s.content = contentHeight
  if contentHeight > fr.h then
    local frac = fr.h / contentHeight
    local bh = math.max(24, fr.h * frac)
    local by = fr.y + (fr.h - bh) * (s.y / (contentHeight - fr.h))
    ui.rect(fr.x + fr.w - 5, by, 4, bh, T.line, 2)
    -- glisser la barre
    if st.pressed and ui.hover(fr.x + fr.w - 10, fr.y, 10, fr.h) then st.active = "sb:" .. fr.id; st.clickConsumed = true end
    if st.active == "sb:" .. fr.id and st.down then
      local _, my = local_mouse()
      local t = (my - fr.y - bh / 2) / (fr.h - bh)
      s.y = math.max(0, math.min(1, t)) * (contentHeight - fr.h)
    end
  end
end

function ui.scroll_reset(id) if st.scroll[id] then st.scroll[id].y = 0 end end

-- Formatage ------------------------------------------------------------
function ui.fmt(n, d)
  if type(n) ~= "number" then return "—" end
  d = d or 2
  local s = string.format("%." .. d .. "f", n)
  if d > 0 then s = s:gsub("0+$", ""):gsub("%.$", "") end
  return s
end

function ui.pct(n, d) return type(n) == "number" and (ui.fmt(n * 100, d or 1) .. " %") or "—" end

function ui.time(sec, short)
  sec = math.floor(sec or 0)
  if short then
    if sec < 3600 then return string.format("%d:%02d", math.floor(sec / 60), sec % 60) end
    return string.format("%dh%02d", math.floor(sec / 3600), math.floor(sec / 60) % 60)
  end
  if sec < 60 then return sec .. " s" end
  local m, s = math.floor(sec / 60), sec % 60
  if m < 60 then return string.format("%d min %02d s", m, s) end
  return string.format("%d h %02d min", math.floor(m / 60), m % 60)
end

-- Tasse de café dessinée (plus grande et plus nette que le caractère ☕) ; s = taille en pixels
function ui.coffee(x, y, s, col)
  local g = love.graphics
  ui.color(col)
  local lw = math.max(1.5, s / 10)
  g.setLineWidth(lw)
  local bx, by, bw, bh = x + s * 0.08, y + s * 0.38, s * 0.62, s * 0.46
  g.rectangle("fill", bx, by, bw, bh * 0.55)
  g.rectangle("fill", bx, by, bw, bh, s * 0.14, s * 0.14)                 -- tasse
  g.arc("line", "open", bx + bw, by + bh * 0.42, s * 0.15, -math.pi / 2, math.pi / 2)   -- anse
  g.line(x, y + s * 0.92, x + s * 0.82, y + s * 0.92)                       -- soucoupe
  for k = 0, 1 do                                                            -- vapeur
    local sx = bx + bw * (0.32 + k * 0.38)
    g.line(sx, y + s * 0.30, sx + s * 0.06, y + s * 0.20, sx - s * 0.02, y + s * 0.11, sx + s * 0.04, y + s * 0.02)
  end
  g.setLineWidth(1)
end

return ui
