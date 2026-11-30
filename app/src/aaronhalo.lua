-- Encadré « Entrer dans les bandes de l'Aaron Halo » (distances de sortie de quantum)
local ui = require("lib.ui")
local S = require("src.store")
local T = ui.theme
local lg = love.graphics

local AH = { data = require("src.aaron_halo_data") }
local L = require("lib.i18n").L

function AH.applies(loc) return loc and loc.name == "Aaron Halo" end

local function fmt(n)
  return (tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", ""))
end

local function cfg()
  S.config.halo = S.config.halo or { ref = "ARC-L1", band = 5, reverse = false }
  return S.config.halo
end

local function refinery()
  local c = cfg()
  for _, r in ipairs(AH.data.refineries) do if r.code == c.ref then return r end end
  return AH.data.refineries[1]
end

-- Hauteur nécessaire pour dessiner l'encadré
function AH.height()
  return 112 + #refinery().routes * 24
end

function AH.draw(id, x, y, w)
  local c = cfg()
  local r = refinery()
  local h = AH.height()
  ui.rect(x, y, w, h, { 0.06, 0.09, 0.13 }, 6)
  ui.outline(x, y, w, h, T.accent2, 6, 0.6)
  ui.text("ENTRER DANS LES BANDES DE L'AARON HALO", x + 12, y + 8, T.accent2, "small")
  ui.text("le contenu vient de SCMDB, la position des bandes de CaptSheppard (3.19.1)", x + 12, y + 24, T.dim, "small", w - 24)

  -- sélecteurs
  local opts = {}
  for _, rf in ipairs(AH.data.refineries) do opts[#opts + 1] = { rf.code, rf.code .. " · " .. rf.station } end
  ui.text("Départ", x + 12, y + 50, T.dim, "small", 60)
  local nv, ch = ui.dropdown(id .. "_ref", x + 70, y + 44, 242, 26, opts, r.code)
  if ch then c.ref = nv; S.save_config() end
  local rv = ui.cycle(x + 320, y + 44, 230, 26, { { false, "raffinerie → destination" }, { true, "destination → raffinerie" } },
    c.reverse == true, "Sens : ")
  if rv ~= (c.reverse == true) then c.reverse = rv; S.save_config() end

  -- tableau : destinations × bandes
  local ty = y + 80
  local nameW = 84
  local colW = math.floor((w - 24 - nameW) / 10)
  ui.text(c.reverse and L("Depuis → vers ") .. r.code or "Quantum vers", x + 12, ty + 2, T.dim, "small", nameW)
  for b = 1, 10 do
    local bx = x + 12 + nameW + (b - 1) * colW
    local sel = c.band == b
    if sel then ui.rect(bx + 1, ty, colW - 2, 20 + #r.routes * 24, { T.accent2[1], T.accent2[2], T.accent2[3], 0.14 }, 4)
    elseif b % 2 == 0 then ui.rect(bx + 1, ty + 20, colW - 2, #r.routes * 24, { 1, 1, 1, 0.035 }, 2) end
    if ui.button(colW >= 70 and (L("Bande ") .. b) or (L("B") .. b), bx + 2, ty - 2, colW - 4, 20, { active = sel, font = "small", color = sel and T.accent2 or T.dim, bg = T.panel }) then
      c.band = b; S.save_config()
    end
  end
  for i, rt in ipairs(r.routes) do
    local ry = ty + 22 + (i - 1) * 24
    ui.text(rt.dest, x + 12, ry + 2, T.text, nil, nameW - 4)
    for b = 1, 10 do
      local v = rt.bands[b] and rt.bands[b][c.reverse and 2 or 1]
      local bx = x + 12 + nameW + (b - 1) * colW
      if v then
        local sel = c.band == b
        ui.text(fmt(v), bx, ry + 3, sel and T.accent2 or T.text, "small", colW, "center")
      end
    end
  end
  return h
end

-- Phrase-résumé pour la bande choisie (utilisée en info-bulle / texte)
function AH.hint()
  local c = cfg()
  local r = refinery()
  local rt = r.routes[1]
  if not rt then return "" end
  return L("Ex. : depuis %s, quantum vers %s et sortir à %s km restants = bande %d"):format(
    r.code, rt.dest, fmt(rt.bands[c.band][1]), c.band)
end

return AH
