-- Icônes vectorielles dessinées avec love.graphics (aucune image externe)
local lg = love.graphics
local I = {}

local function poly(pts, cx, cy, s, mode)
  local t = {}
  for i = 1, #pts, 2 do t[#t + 1] = cx + pts[i] * s; t[#t + 1] = cy + pts[i + 1] * s end
  lg.polygon(mode or "line", t)
end
local function line(pts, cx, cy, s)
  local t = {}
  for i = 1, #pts, 2 do t[#t + 1] = cx + pts[i] * s; t[#t + 1] = cy + pts[i + 1] * s end
  lg.line(t)
end
local function circ(x, y, r, cx, cy, s, mode) lg.circle(mode or "line", cx + x * s, cy + y * s, r * s) end
local function rect(x, y, w, h, cx, cy, s, mode, r)
  lg.rectangle(mode or "line", cx + x * s, cy + y * s, w * s, h * s, (r or 0) * s, (r or 0) * s)
end
local function arc(x, y, r, a1, a2, cx, cy, s) lg.arc("line", "open", cx + x * s, cy + y * s, r * s, a1, a2, 24) end

-- Toutes les formes sont définies dans un carré [-1, 1]
local D = {}

D.ship = function(c, x, y, s)
  poly({ 0, -1, 0.35, 0.1, 0.9, 0.55, 0.9, 0.75, 0.25, 0.55, 0.15, 0.85, -0.15, 0.85, -0.25, 0.55, -0.9, 0.75, -0.9, 0.55, -0.35, 0.1 }, x, y, s)
  line({ 0, -0.45, 0, 0.3 }, x, y, s)
end
D.fps = function(c, x, y, s)
  circ(0, -0.6, 0.3, x, y, s)
  poly({ -0.55, 0.95, -0.5, 0.05, 0, -0.2, 0.5, 0.05, 0.55, 0.95 }, x, y, s)
end
D.mission = function(c, x, y, s)
  rect(-0.75, -0.55, 1.5, 1.35, x, y, s, "line", 0.1)
  line({ -0.75, -0.1, 0.75, -0.1 }, x, y, s)
  rect(-0.2, -0.25, 0.4, 0.3, x, y, s, "line", 0.05)
  arc(0, -0.55, 0.35, math.pi, 2 * math.pi, x, y, s)
end
D.shield = function(c, x, y, s)
  poly({ 0, -0.95, 0.8, -0.65, 0.7, 0.2, 0, 0.95, -0.7, 0.2, -0.8, -0.65 }, x, y, s)
  poly({ 0, -0.55, 0.45, -0.38, 0.38, 0.1, 0, 0.5, -0.38, 0.1, -0.45, -0.38 }, x, y, s)
end
D.power = function(c, x, y, s)
  poly({ 0.15, -0.95, -0.55, 0.15, -0.05, 0.15, -0.2, 0.95, 0.55, -0.2, 0.05, -0.2 }, x, y, s)
end
D.cooler = function(c, x, y, s)
  for i = 0, 2 do
    local a = i * math.pi / 3 + math.pi / 2
    local dx, dy = math.cos(a), math.sin(a)
    line({ -dx * 0.9, -dy * 0.9, dx * 0.9, dy * 0.9 }, x, y, s)
    for _, k in ipairs({ 1, -1 }) do
      local ex, ey = dx * 0.6 * k, dy * 0.6 * k
      local px, py = -dy * 0.25, dx * 0.25
      line({ ex + px + dx * 0.2 * k, ey + py + dy * 0.2 * k, ex, ey, ex - px + dx * 0.2 * k, ey - py + dy * 0.2 * k }, x, y, s)
    end
  end
end
D.quantum = function(c, x, y, s)
  circ(0, 0, 0.22, x, y, s, "fill")
  lg.push(); lg.translate(x, y)
  for i = 0, 2 do
    lg.push(); lg.rotate(i * math.pi / 3)
    lg.ellipse("line", 0, 0, 0.9 * s, 0.35 * s, 32)
    lg.pop()
  end
  lg.pop()
end
D.radar = function(c, x, y, s)
  circ(0, 0, 0.9, x, y, s); circ(0, 0, 0.55, x, y, s); circ(0, 0, 0.2, x, y, s)
  line({ 0, 0, 0.64, -0.64 }, x, y, s)
  circ(0.35, 0.3, 0.08, x, y, s, "fill")
end
D.shipgun = function(c, x, y, s)
  rect(-0.9, -0.25, 1.1, 0.5, x, y, s, "line", 0.08)
  rect(0.2, -0.12, 0.75, 0.24, x, y, s)
  rect(-0.6, 0.25, 0.4, 0.5, x, y, s)
  line({ -0.5, -0.25, -0.5, -0.55, 0, -0.55, 0, -0.25 }, x, y, s)
end
D.mining = function(c, x, y, s)
  line({ -0.75, 0.85, 0.35, -0.25 }, x, y, s)
  arc(0.35, -0.25, 0.6, -math.pi * 1.05, -math.pi * 0.0, x, y, s)
end
D.laser = function(c, x, y, s)
  rect(-0.95, -0.3, 0.8, 0.6, x, y, s, "line", 0.1)
  line({ -0.15, 0, 0.95, 0 }, x, y, s)
  line({ 0.2, -0.35, 0.95, -0.6 }, x, y, s); line({ 0.2, 0.35, 0.95, 0.6 }, x, y, s)
end
D.module = function(c, x, y, s)
  rect(-0.6, -0.6, 1.2, 1.2, x, y, s, "line", 0.1)
  rect(-0.25, -0.25, 0.5, 0.5, x, y, s, "fill")
  for i = -1, 1 do
    line({ i * 0.35, -0.6, i * 0.35, -0.9 }, x, y, s); line({ i * 0.35, 0.6, i * 0.35, 0.9 }, x, y, s)
    line({ -0.6, i * 0.35, -0.9, i * 0.35 }, x, y, s); line({ 0.6, i * 0.35, 0.9, i * 0.35 }, x, y, s)
  end
end
D.pod = function(c, x, y, s)
  rect(-0.5, -0.85, 1, 1.7, x, y, s, "line", 0.45)
  line({ -0.5, -0.2, 0.5, -0.2 }, x, y, s); line({ -0.5, 0.25, 0.5, 0.25 }, x, y, s)
end
D.salvage = function(c, x, y, s)
  poly({ -0.9, 0.6, -0.3, -0.7, 0.4, -0.3, 0.9, 0.7 }, x, y, s)
  line({ -0.4, 0.1, 0.5, 0.25 }, x, y, s)
end
D.tractor = function(c, x, y, s)
  arc(0, -0.2, 0.7, math.pi, 2 * math.pi, x, y, s)
  line({ -0.7, -0.2, -0.7, 0.4 }, x, y, s); line({ 0.7, -0.2, 0.7, 0.4 }, x, y, s)
  rect(-0.9, 0.4, 0.4, 0.4, x, y, s, "fill"); rect(0.5, 0.4, 0.4, 0.4, x, y, s, "fill")
end
D.fuel = function(c, x, y, s)
  poly({ 0, -0.95, 0.6, 0.1, 0.6, 0.35, 0.35, 0.8, -0.35, 0.8, -0.6, 0.35, -0.6, 0.1 }, x, y, s)
end
D.armor = function(c, x, y, s)
  poly({ -0.35, -0.85, 0.35, -0.85, 0.85, -0.55, 0.65, 0.05, 0.45, -0.1, 0.45, 0.9, -0.45, 0.9, -0.45, -0.1, -0.65, 0.05, -0.85, -0.55 }, x, y, s)
  line({ -0.35, -0.85, 0, -0.45, 0.35, -0.85 }, x, y, s)
end
D.torso = D.armor
D.helmet = function(c, x, y, s)
  arc(0, 0.1, 0.8, math.pi, 2 * math.pi, x, y, s)
  line({ -0.8, 0.1, -0.8, 0.75, 0.8, 0.75, 0.8, 0.1 }, x, y, s)
  rect(-0.55, 0.0, 1.1, 0.35, x, y, s, "fill", 0.1)
end
D.arms = function(c, x, y, s)
  poly({ -0.6, -0.9, 0.05, -0.9, 0.2, -0.1, 0.75, 0.45, 0.55, 0.9, -0.1, 0.4, -0.45, -0.1 }, x, y, s)
end
D.legs = function(c, x, y, s)
  poly({ -0.6, -0.9, 0.6, -0.9, 0.55, 0.9, 0.15, 0.9, 0, -0.3, -0.15, 0.9, -0.55, 0.9 }, x, y, s)
end
D.backpack = function(c, x, y, s)
  rect(-0.6, -0.7, 1.2, 1.55, x, y, s, "line", 0.3)
  rect(-0.4, 0.15, 0.8, 0.5, x, y, s, "line", 0.1)
  arc(0, -0.7, 0.3, math.pi, 2 * math.pi, x, y, s)
end
D.undersuit = D.fps
D.rifle = function(c, x, y, s)
  line({ -0.95, -0.05, 0.95, -0.05 }, x, y, s)
  poly({ -0.95, -0.2, 0.3, -0.2, 0.3, 0.15, -0.55, 0.15, -0.75, 0.45, -0.95, 0.45 }, x, y, s)
  line({ -0.05, 0.15, 0.05, 0.6 }, x, y, s)
end
D.sniper = function(c, x, y, s)
  D.rifle(c, x, y, s)
  rect(-0.4, -0.45, 0.55, 0.22, x, y, s, "line", 0.1)
end
D.pistol = function(c, x, y, s)
  poly({ -0.7, -0.35, 0.75, -0.35, 0.75, -0.05, -0.1, -0.05, -0.25, 0.75, -0.65, 0.75, -0.5, -0.05, -0.7, -0.05 }, x, y, s)
end
D.smg = function(c, x, y, s)
  poly({ -0.8, -0.3, 0.7, -0.3, 0.7, 0.0, -0.8, 0.0 }, x, y, s)
  rect(-0.15, 0.0, 0.22, 0.75, x, y, s); line({ -0.55, 0, -0.65, 0.5 }, x, y, s)
end
D.shotgun = function(c, x, y, s)
  line({ -0.4, -0.2, 0.95, -0.2 }, x, y, s); line({ -0.4, 0.0, 0.95, 0.0 }, x, y, s)
  poly({ -0.4, -0.25, -0.4, 0.1, -0.95, 0.45, -0.95, 0.15 }, x, y, s)
end
D.lmg = function(c, x, y, s)
  D.rifle(c, x, y, s); rect(-0.35, 0.15, 0.4, 0.4, x, y, s, "fill", 0.08)
end
D.crossbow = function(c, x, y, s)
  line({ -0.9, 0, 0.9, 0 }, x, y, s)
  arc(0.2, 0, 0.75, -math.pi / 2, math.pi / 2, x, y, s)
  line({ 0.2, -0.75, -0.3, 0, 0.2, 0.75 }, x, y, s)
end
D.launcher = function(c, x, y, s)
  rect(-0.95, -0.25, 1.9, 0.45, x, y, s, "line", 0.2)
  rect(-0.2, 0.2, 0.2, 0.45, x, y, s)
end
D.ammo = function(c, x, y, s)
  for i = -1, 1 do
    local ox = i * 0.45
    rect(ox - 0.15, -0.3, 0.3, 1.0, x, y, s)
    arc(ox, -0.3, 0.15, math.pi, 2 * math.pi, x, y, s)
  end
end
-- accessoires d'arme : lunette, bouche du canon, sous le canon
D.scope = function(c, x, y, s)
  rect(-0.85, -0.3, 1.7, 0.6, x, y, s, "line", 0.25)
  circ(-0.85, 0, 0.3, x, y, s); circ(0.85, 0, 0.3, x, y, s)
  line({ -0.3, 0.3, -0.3, 0.7, 0.3, 0.7, 0.3, 0.3 }, x, y, s)
end
D.muzzle = function(c, x, y, s)
  rect(-0.95, -0.2, 0.9, 0.4, x, y, s)
  rect(-0.05, -0.35, 0.95, 0.7, x, y, s, "line", 0.1)
  line({ 0.25, -0.35, 0.25, 0.35 }, x, y, s); line({ 0.55, -0.35, 0.55, 0.35 }, x, y, s)
end
D.underbarrel = function(c, x, y, s)
  rect(-0.9, -0.55, 1.8, 0.35, x, y, s)
  rect(-0.45, -0.2, 0.9, 0.45, x, y, s, "line", 0.1)
  line({ 0.45, 0.02, 0.95, -0.1 }, x, y, s); line({ 0.45, 0.02, 0.95, 0.3 }, x, y, s)
end
-- classes
D.civil = function(c, x, y, s) poly({ -0.8, 0, 0, -0.8, 0.8, 0, 0.55, 0, 0.55, 0.8, -0.55, 0.8, -0.55, 0 }, x, y, s) end
D.military = function(c, x, y, s)
  local pts = {}
  for i = 0, 9 do
    local a = -math.pi / 2 + i * math.pi / 5
    local r = (i % 2 == 0) and 0.9 or 0.38
    pts[#pts + 1] = math.cos(a) * r; pts[#pts + 1] = math.sin(a) * r
  end
  poly(pts, x, y, s)
end
D.industrial = function(c, x, y, s)
  local pts = {}
  for i = 0, 15 do
    local a = i * math.pi / 8
    local r = (i % 2 == 0) and 0.9 or 0.68
    pts[#pts + 1] = math.cos(a) * r; pts[#pts + 1] = math.sin(a) * r
  end
  poly(pts, x, y, s); circ(0, 0, 0.3, x, y, s)
end
D.competition = function(c, x, y, s)
  line({ -0.7, -0.85, -0.7, 0.9 }, x, y, s)
  for i = 0, 3 do for j = 0, 2 do
    if (i + j) % 2 == 0 then rect(-0.7 + i * 0.4, -0.85 + j * 0.3, 0.4, 0.3, x, y, s, "fill") end
  end end
  rect(-0.7, -0.85, 1.6, 0.9, x, y, s)
end
D.stealth = function(c, x, y, s)
  lg.ellipse("line", x, y, 0.9 * s, 0.5 * s, 32)
  circ(0, 0, 0.25, x, y, s, "fill")
  line({ -0.85, 0.75, 0.85, -0.75 }, x, y, s)
end
D.weight1 = function(c, x, y, s) rect(-0.7, 0.35, 1.4, 0.35, x, y, s, "line", 0.1) end
D.weight2 = function(c, x, y, s) rect(-0.7, 0.35, 1.4, 0.35, x, y, s, "line", 0.1); rect(-0.55, -0.1, 1.1, 0.35, x, y, s, "line", 0.1) end
D.weight3 = function(c, x, y, s) D.weight2(c, x, y, s); rect(-0.4, -0.55, 0.8, 0.35, x, y, s, "line", 0.1) end
D.unknown = function(c, x, y, s) circ(0, 0, 0.85, x, y, s); lg.setFont(c.font); lg.printf("?", x - s, y - c.font:getHeight() / 2, 2 * s, "center") end

-- Couleurs par classe
I.COLORS = {
  civil = { 0.45, 0.80, 0.95 }, military = { 0.95, 0.40, 0.35 }, industrial = { 0.98, 0.72, 0.25 },
  competition = { 0.45, 0.90, 0.45 }, stealth = { 0.70, 0.55, 0.98 },
}

-- Dessine l'icône centrée en (x, y), demi-taille s
function I.draw(name, x, y, s, color, font)
  lg.push("all")
  lg.setColor(color)
  lg.setLineWidth(math.max(1.5, s / 14))
  lg.setLineJoin("bevel")
  local f = D[name] or D.unknown
  f({ font = font or lg.getFont() }, x, y, s)
  lg.pop()
end

function I.has(name) return D[name] ~= nil end

return I
