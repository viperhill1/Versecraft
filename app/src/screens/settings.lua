-- Fenêtre « Réglages » : langue de l'app, langue des noms du jeu, source des données
local ui = require("lib.ui")
local S = require("src.store")
local T = ui.theme
local tl = require("lib.i18n").L

local Y = { open = false }

function Y.show()
  Y.open = true
  ui.state.focus = nil
  local c = S.config
  Y.lang = c.lang or "en"
  Y.names = c.names or "en"
  Y.source = c.dataSource or "jeu"
end

local function choice(x, y, w, opts, value)
  local bw = math.floor((w - (#opts - 1) * 8) / #opts)
  for i, o in ipairs(opts) do
    if ui.button(o[2], x + (i - 1) * (bw + 8), y, bw, 30, { active = value == o[1], font = "small" }) then value = o[1] end
  end
  return value
end

function Y.draw(W, H, app)
  local w, h = math.min(640, W - 80), 450
  local x, y = math.floor((W - w) / 2), math.floor((H - h) / 2)
  ui.rect(0, 0, W, H, { 0, 0, 0, 0.6 })
  local cy = ui.panel(x, y, w, h, "Réglages")
  local yy = cy + 6

  ui.text("Langue de l'application", x + 18, yy, T.accent, "small"); yy = yy + 20
  Y.lang = choice(x + 18, yy, w - 36, { { "en", "English" }, { "fr", "Français" } }, Y.lang); yy = yy + 44

  ui.text("Noms du jeu (minerais, objets, missions)", x + 18, yy, T.accent, "small"); yy = yy + 20
  Y.names = choice(x + 18, yy, w - 36, { { "en", "Anglais (comme dans le jeu)" }, { "fr", "Français (traduction officielle du jeu)" } }, Y.names)
  yy = yy + 36
  yy = yy + ui.wrap("La traduction française officielle du jeu ne couvre pas tout : les noms manquants restent en anglais. Fais « Mettre à jour » pour créer la liste des noms français.",
    x + 18, yy, w - 36, T.dim, "small") + 14

  ui.text("Source des données", x + 18, yy, T.accent, "small"); yy = yy + 20
  Y.source = choice(x + 18, yy, w - 36, { { "jeu", "Fichiers du jeu installé (sinon scmdb.net)" }, { "scmdb", "scmdb.net seulement" } }, Y.source)
  yy = yy + 48

  -- mise à jour de l'app elle-même (pas des données du jeu)
  local AC = require("src.appcheck")
  ui.text("Version de l'app", x + 18, yy, T.accent, "small"); yy = yy + 20
  ui.text("Versecraft v" .. APP_VERSION, x + 18, yy + 7, T.text, "bold")
  if AC.latest then
    if ui.button(tl("⬆ Installer la ") .. AC.latest.tag, x + w - 258, yy, 240, 30, { color = T.ok, font = "small" }) then AC.open = true end
  elseif ui.button(AC.thread and "Vérification…" or "Vérifier les mises à jour", x + w - 258, yy, 240, 30, { font = "small" }) then
    AC.check_now()
  end
  yy = yy + 36
  if AC.status then
    ui.text(AC.status, x + 18, yy, AC.statusErr and T.warn or T.ok, "small", w - 36)
    if AC.statusErr and AC.detail then ui.text(AC.detail, x + 18, yy + 18, T.dim, "small", w - 36) end
  end
  -- nouvelle version trouvée : on ferme les réglages pour montrer la fenêtre « Nouvelle version disponible »
  if AC.open then Y.open = false end

  -- reprendre les données d'une ancienne installation (zip) : inventaire, file, plans, hangar…
  if ui.button("Reprendre les données d'une ancienne version…", x + 18, y + h - 46, 330, 32, { font = "small" }) then
    local n, err = require("src.importold").run()
    if n then love.event.quit("restart") elseif err then Y.importMsg = err end
  end
  if Y.importMsg then ui.text(Y.importMsg, x + 18, y + h - 76, T.warn, "small", w - 280) end

  local c = S.config
  local langChanged = Y.lang ~= (c.lang or "en") or Y.names ~= (c.names or "en")
  if langChanged then ui.text("Changer la langue redémarre l'application.", x + 18, y + h - 76, T.warn, "small") end
  if ui.button(langChanged and "Appliquer et redémarrer" or "Fermer", x + w - 238, y + h - 46, 220, 32, { color = T.accent, font = "bold" }) then
    c.dataSource = Y.source ~= "jeu" and Y.source or nil
    if langChanged then
      c.lang, c.names = Y.lang, Y.names
      S.save_config()
      love.event.quit("restart")
    else
      S.save_config()
    end
    Y.open = false
  end
end

return Y
