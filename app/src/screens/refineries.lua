-- Écran Raffineries : bonus de rendement par minerai
local ui = require("lib.ui")
local W = require("src.widgets")
local S = require("src.store")
local T = ui.theme

local R = { sel = nil, ore = nil }

function R.draw(x, y, w, h, app)
  local m = S.mining
  local lw = math.floor(w * 0.40)
  local cy = ui.panel(x, y, lw, h, "Raffineries")
  local r = W.table("refs", x + 8, cy, lw - 16, h - (cy - y) - 8, {
    { label = "Raffinerie", w = 0.7, text = function(f) return f.name end, sort = function(f) return f.name end },
    { label = "Système", w = 0.3, text = function(f) return f.system end, sort = function(f) return f.system end },
  }, m.refineries, { selected = function(f) return f == R.sel end })
  if r then R.sel = r end

  local dx, dw = x + lw + 10, w - lw - 10
  cy = ui.panel(dx, y, dw, h, "Bonus de rendement")
  local f = R.sel
  if not f then
    ui.text("Sélectionne une raffinerie.\nAstuce : la fiche d'un minerai (onglet Minerais)\nclasse les raffineries du meilleur au pire bonus.",
      dx + 16, cy + 10, T.dim)
    return
  end
  ui.text(f.name, dx + 16, cy, T.text, "big")
  ui.text(f.system, dx + 16, cy + 30, T.dim, "small")
  local rows = {}
  for mat, v in pairs(f.bonus) do rows[#rows + 1] = { mat = mat, v = v } end
  table.sort(rows, function(a, b) return a.v > b.v end)
  local rr = W.table("ref_bonus", dx + 8, cy + 56, dw - 16, h - (cy - y) - 64, {
    { label = "Minerai", w = 0.4, text = function(b)
        local o = S.oreByName[b.mat]; return b.mat, o and ui.rarity[o.rarity]
      end, sort = function(b) return b.mat end },
    { label = "Bonus", w = 0.6, sort = function(b) return b.v end, desc = true,
      draw = function(b, cx, cy2, cw)
        local mid = cx + (cw - 60) / 2
        ui.rect(mid, cy2 + 6, 1, 12, T.line)
        local len = (cw - 60) / 2 * math.min(1, math.abs(b.v) / 15)
        if b.v > 0 then ui.rect(mid, cy2 + 8, len, 8, T.ok, 2)
        elseif b.v < 0 then ui.rect(mid - len, cy2 + 8, len, 8, T.bad, 2) end
        ui.text((b.v > 0 and "+" or "") .. b.v .. " %", cx + cw - 56, cy2 + 3,
          b.v > 0 and T.ok or (b.v < 0 and T.bad or T.dim), "small", 56, "right")
      end },
  }, rows)
  if rr then app.goto_ore(rr.mat) end
end

return R
