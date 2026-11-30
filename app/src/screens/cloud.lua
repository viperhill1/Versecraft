-- Fenêtre « Synchroniser entre mes ordinateurs » (Google Drive, OneDrive…)
local ui = require("lib.ui")
local S = require("src.store")
local Cl = require("src.cloudsync")
local L = require("lib.i18n").L
local T = ui.theme

local Y = { open = false, cands = nil }

function Y.show()
  Y.open = true
  ui.state.focus = nil
  local c = Cl.cfg()
  if (c.dir or "") == "" then
    Y.cands = Cl.detect()
    if Y.cands[1] then c.dir = Y.cands[1] end
  end
end

function Y.draw(W, H, app)
  local w, h = math.min(760, W - 80), math.min(620, H - 100)
  local x, y = math.floor((W - w) / 2), math.floor((H - h) / 2)
  ui.rect(0, 0, W, H, { 0, 0, 0, 0.6 })
  local cy = ui.panel(x, y, w, h, "Synchroniser entre mes ordinateurs")
  local c = Cl.cfg()
  local yy = cy + 2
  yy = yy + ui.wrap(L("Partage ton inventaire, tes plans possédés, ta file de craft et tes configurations de vaisseaux entre ton PC de jeu et ton autre PC, ")
    .. L("à travers un dossier Google Drive (ou OneDrive, Dropbox)."), x + 18, yy, w - 36, T.text) + 10

  ui.text("CE QU'IL FAUT", x + 18, yy, T.accent, "small"); yy = yy + 18
  yy = yy + ui.wrap(L("1. Installe « Google Drive pour ordinateur » sur les deux PC, avec le même compte Google. ")
    .. L("Ton Drive apparaît comme un disque (souvent G:\\Mon Drive).\n")
    .. L("2. Sur chaque PC, choisis le même dossier ci-dessous, puis clique « Synchroniser maintenant »."),
    x + 18, yy, w - 36, T.dim, "small") + 12

  ui.text("DOSSIER DE SYNCHRONISATION", x + 18, yy, T.accent, "small"); yy = yy + 18
  c.dir = ui.input("cloud_dir", x + 18, yy, w - 36 - 120, 30, c.dir or "", { placeholder = "G:\\Mon Drive\\SCCompanion" })
  if ui.button("Détecter", x + w - 132, yy, 114, 30) then
    Y.cands = Cl.detect()
    if Y.cands[1] then c.dir = Y.cands[1]; Cl.status = #Y.cands .. L(" emplacement(s) trouvé(s).")
    else Cl.status = "Aucun Google Drive trouvé : installe Google Drive pour ordinateur, ou colle le chemin d'un dossier synchronisé." end
  end
  yy = yy + 36
  for i, p in ipairs(Y.cands or {}) do
    if i > 3 then break end
    if ui.button(p, x + 18, yy, w - 36, 24, { font = "small", align = "left", active = c.dir == p }) then c.dir = p end
    yy = yy + 28
  end
  yy = yy + 6
  if ui.button("⇅ Synchroniser maintenant", x + 18, yy, 260, 34, { font = "bold", color = T.accent }) then
    S.save_config()
    local ok, msgs = Cl.sync()
    if ok then app.toast(Cl.status) end
  end
  if ui.button(c.auto and "● Automatique (démarrage + 5 min)" or "○ Synchro automatique",
      x + 290, yy, w - 308, 34, { active = c.auto, color = c.auto and T.ok or T.text }) then
    c.auto = not c.auto; S.save_config()
  end
  yy = yy + 46
  if Cl.conflict then
    yy = yy + ui.wrap(Cl.status, x + 18, yy, w - 36, T.warn) + 8
    local bw = math.floor((w - 44) / 2)
    if ui.button("Garder la version de CE PC", x + 18, yy, bw, 32, { color = T.accent }) then
      if Cl.sync("local") then app.toast(Cl.status) end
    end
    if ui.button("Prendre la version du Drive", x + 26 + bw, yy, bw, 32) then
      if Cl.sync("remote") then app.toast(Cl.status) end
    end
    yy = yy + 42
  elseif Cl.status then yy = yy + ui.wrap(Cl.status, x + 18, yy, w - 36, Cl.status:find("^ERREUR") and T.bad or T.accent2) + 8 end
  if c.last then ui.text(L("Dernière synchronisation : ") .. os.date("%Y-%m-%d %H:%M", c.last), x + 18, yy, T.dim, "small"); yy = yy + 22 end
  yy = yy + 6
  ui.text("COMMENT ÇA FUSIONNE", x + 18, yy, T.accent, "small"); yy = yy + 18
  ui.wrap(L("• Plans possédés, inventaire, file de craft et configurations de vaisseaux : la version modifiée le plus récemment remplace l'autre ")
    .. L("(un seul compte de jeu = une seule liste, rien n'est additionné).\n")
    .. L("• Les données du jeu (minerais, plans, missions) ne sont pas synchronisées : fais « Mettre à jour » sur chaque PC."),
    x + 18, yy, w - 36, T.dim, "small")

  if ui.button("Fermer", x + w - 120, y + h - 44, 102, 30) then Y.open = false end
end

return Y
