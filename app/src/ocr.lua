-- Import de matériaux par capture d'écran (OCR Windows, script tools/ocr_watch.ps1)
-- L'app lance le script caché, lit data/ocr_resultats.txt et transforme chaque capture
-- de l'infobulle d'une caisse (« Nom / Capacity: 1.00SCU / Nom 0  1 SCU ») en ligne à valider.
local S = require("src.store")
local fetch = require("src.fetch")
local L = require("lib.i18n").L

local O = { pending = {}, running = false, status = nil, pos = 0, hbT = 0, readT = 1 }

local IS_WIN = love.system.getOS() == "Windows"

local function real_app_dir()
  local base = love.filesystem.isFused() and love.filesystem.getSourceBaseDirectory() or love.filesystem.getSource()
  return base .. "/app"
end

local function win(p) return (p:gsub("/", "\\")) end

-- Lance un programme sans aucune fenêtre (évite qu'une console passe devant le jeu)
local function run_hidden(exe, args)
  local ok, ffi = pcall(require, "ffi")
  if ok and IS_WIN then
    pcall(ffi.cdef, [[
      void* ShellExecuteA(void* hwnd, const char* op, const char* file, const char* params, const char* dir, int show);
    ]])
    local shell = ffi.load("shell32")
    local r = shell.ShellExecuteA(nil, "open", exe, args, nil, 0)
    return tonumber(ffi.cast("intptr_t", r)) > 32
  end
  return os.execute(exe .. " " .. args .. " &") == 0
end

-- Dossier des captures : réglage mémorisé, sinon déduit du dossier du jeu (aucune recherche automatique)
function O.dir_default()
  local c = S.config.ocr or {}
  if c.dir and c.dir ~= "" then return c.dir end
  local gl = S.config.gamelog
  if gl and gl.path and gl.path ~= "" then return gl.path .. "/screenshots" end
  return ""
end

function O.detect_dir()
  local G = require("src.gamelog")
  local d = G.detect()
  return d and (d .. "/screenshots") or nil
end

local function heartbeat()
  fetch.writefile(S.dir .. "/ocr_heartbeat.txt", tostring(os.time()))
end

function O.start(dir, mode)
  if not IS_WIN then O.status = "La lecture d'images utilise l'OCR de Windows : disponible seulement sous Windows."; return false end
  dir = (dir or ""):gsub("\\", "/"):gsub("/+$", "")
  S.config.ocr = S.config.ocr or {}
  S.config.ocr.dir = dir
  S.save_config()
  os.remove(S.dir .. "/ocr_stop.txt")
  os.remove(S.dir .. "/ocr_statut.txt")
  heartbeat()
  local ps1path = real_app_dir() .. "/tools/ocr_watch.ps1"
  if PUBLIC_BUILD then
    -- version publique : le script est dans l'exe ; on l'écrit (à neuf, à chaque fois) dans data/_cache pour PowerShell
    require("src.fetch").mkdir(S.dir .. "/_cache")
    ps1path = S.dir .. "/_cache/ocr_watch.ps1"
    local f = io.open(ps1path, "wb")
    if f then f:write(love.filesystem.read(APP_ROOT .. "tools/ocr_watch.ps1") or ""); f:close() end
  end
  local ps1 = win(ps1path)
  local args = ('-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%s" -Dir "%s" -Data "%s" -Mode %s')
    :format(ps1, win(dir), win(S.dir), mode or "watch")
  local ok = run_hidden("powershell.exe", args)
  O.running = ok and (mode or "watch") == "watch"
  O.dir = dir
  O.mode = mode; O.imgs = 0; O.found = 0; O.refinery = 0; O.errs = 0; O.lastErr = nil; O.busy = ok and mode == "once"; O.busyT = 0
  O.status = ok and (mode == "once" and "Lecture des captures existantes…" or "Surveillance des captures démarrée") or "Impossible de lancer PowerShell"
  return ok
end

function O.stop()
  fetch.writefile(S.dir .. "/ocr_stop.txt", "stop")
  O.running = false
  O.status = "Surveillance arrêtée"
end

-- Distance d'édition (noms mal lus : « Titaniurn » -> « Titanium »)
local function lev(a, b)
  local la, lb = #a, #b
  if la == 0 then return lb elseif lb == 0 then return la end
  local prev = {}
  for j = 0, lb do prev[j] = j end
  for i = 1, la do
    local cur = { [0] = i }
    local ai = a:sub(i, i)
    for j = 1, lb do
      local cost = (ai == b:sub(j, j)) and 0 or 1
      cur[j] = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
    end
    prev = cur
  end
  return prev[lb]
end

function O.match(raw, extra)
  local n = raw:lower():gsub("[^%a%s%-']", ""):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  if n == "" then return nil end
  local best, bd
  for _, m in ipairs(S.materials or {}) do
    local d = lev(n, m.name:lower())
    if not bd or d < bd then best, bd = m.name, d end
  end
  if best and bd <= math.max(1, math.floor(#n / 4)) + (extra or 0) and bd < #n then return best end
  return nil
end

-- Chiffres mal lus par l'OCR : i/I/l/|/j/J/! -> 1, o/O/Ø/ø/D -> 0, virgule -> point
local function digits(s)
  s = s:gsub("\195\152", "0"):gsub("\195\184", "0")       -- Ø ø
  s = s:gsub("[iIl|jJ!]", "1"):gsub("[oOD]", "0"):gsub(",", ".")
  return s
end

local function num(s)
  if not s then return nil end
  return tonumber(digits(s))
end

-- Valeur de « Capacity: 1.00SCU » (taille de la caisse)
local function capacity_value(t)
  local after = t:match("[:;]%s*(.*)$") or t:match("[Aa][Pp][Aa][Cc][Ii][Tt][Yy]?[^%w]*(.*)$") or ""
  after = after:gsub("[sS5][cC][uU].*$", "")
  local c = after:match("^%s*[cC]%s*$")
  local v = digits(after):match("(%d+%.?%d*)")
  v = tonumber(v)
  if v and v > 0 and v <= 100000 then return v end
  return nil
end

-- Retire le nom en tête (autant de mots que le nom du matériau : « Pressurized Ice » = 2)
local function strip_name(t, mat)
  local n = 1
  if mat then n = select(2, mat:gsub("%S+", "")) end
  local out = t
  for _ = 1, n do
    local rest = out:match("^%s*[^%s%d]+%s+(.*)$")   -- un mot sans chiffre
    if not rest then
      if out:match("^%s*[^%s%d]+%s*$") then return "" end
      break
    end
    out = rest
  end
  return " " .. out
end

-- Qualité affichée sous une case : « 324Q », « 3240 », « 324 Q »
local function cell_quality(t)
  t = t:gsub("%s+", "")
  local d = t:match("^(%d%d?%d?%d?)[QqOo0\195\152]$")   -- 1 à 4 chiffres + Q (Q souvent lu 0)
  local v = tonumber(d)
  if v and v <= 1000 then return v end
  return nil
end

-- Analyse les lignes OCR {y,x,text} d'une capture -> enregistrement ou nil
-- zoom : lignes de la 2e passe (agrandie x3 autour de l'infobulle), plus fiables pour le petit texte
function O.parse(lines, file, zoom, bandL)
  local function find_cap(ls)
    for _, l in ipairs(ls) do
      -- casse mixte « Capacity » (l'en-tête de l'écran est en majuscules) et sans « / »
      -- (mal lu : « Cap,eity: I.OOSCU », « capatity: g.ooscu »)
      local t = l.text
      if not t:find("/", 1, true) and (t:find("apacit", 1, true)
          or t:lower():match("^%W*cap[%w,%.][%w,%.]?[%w,%.]?[%w,%.]?[%w,%.]?[:;%.]%s*%S*[s5]c")) then return l end
    end
  end
  local cap0 = find_cap(lines)
  if not cap0 then return nil end
  local src, cap = lines, cap0
  if zoom and #zoom > 0 then
    local cz = find_cap(zoom)
    if cz then src, cap = zoom, cz end
  end
  local function rel(l) return l.y - cap.y, l.x - cap.x end

  -- nom : ligne juste au-dessus de « Capacity », alignée à gauche
  local nameLine, detailLine
  for _, l in ipairs(src) do
    local dy, dx = rel(l)
    if dy < -15 and dy > -90 and math.abs(dx) < 80 and (not nameLine or l.y > nameLine.y) then nameLine = l end
    if dy > 12 and dy < 55 and dx > -30 and dx < 90 and (not detailLine or l.y < detailLine.y) then detailLine = l end
  end
  local raw = nameLine and nameLine.text or "?"
  local mat = O.match(raw)
  if not mat and detailLine then mat = O.match(detailLine.text:match("^[%a%s'%-]+") or "") end
  if not mat then mat = O.match(raw, 2) end

  -- taille de la caisse
  local capv = capacity_value(cap.text)
  if not capv then
    for _, l in ipairs(src) do   -- « Capacity. » puis « • 1,00SCU » sur une ligne à part
      local dy, dx = rel(l)
      if math.abs(dy) < 12 and dx > 20 and dx < 300 and l.text:lower():find("scu") then capv = capacity_value(L("capacity ") .. l.text) end
    end
  end

  -- bande du détail : « [Nom] [qualité] ... [quantité SCU] »
  local band = {}
  for _, l in ipairs(src) do
    local dy, dx = rel(l)
    if dy > 8 and dy < 60 and dx > -30 and dx < 700 then band[#band + 1] = l end
  end
  table.sort(band, function(a, b) return a.x < b.x end)

  -- quantité dans la caisse (badge jaune) : « 0.970 scu », « .054 sc », « 420 scu » (= 0.420)
  local qty, qtyGuess
  for _, l in ipairs(band) do
    local t = l.text
    local lt = t:lower()
    if lt:find("s%s*c") or lt:find("%d%s*s$") then
      local cs = lt:find("c%s*s%s*c%s*u") ~= nil
      local body = digits(t:gsub("[sS5]%s*[cC].*$", ""):gsub("%s*[sS]$", ""))
      body = body:gsub("^[^%d%.]+", "")
      local n = body:match("^%.?%d+%.?%d*")
      local v = tonumber(n and (n:sub(1, 1) == "." and "0" .. n or n))
      if v then
        if cs then v = v / 100 end
        if capv and v > capv and not n:find("%.") then v = tonumber("0." .. n) end
        if capv and v > capv then v = nil end
        if v and v > 0 then qty = v end
      end
    end
  end
  if not qty and capv then qty = capv; qtyGuess = true end

  -- qualité : badge sous le nom (après le nom) + qualité de la case (« 324Q »)
  local teal
  for _, l in ipairs(band) do
    local dy, dx = rel(l)
    local t = l.text
    if l == detailLine then t = strip_name(t, mat) end   -- retirer le nom
    if not t:lower():find("s%s*c") and dx < 320 then
      local tok = t:match("(%S*%d%S*)")
      if tok and not teal then teal = tok end
    end
  end
  local q
  if teal then
    -- seulement un nombre lu proprement (« 67t », « ii4 », « $69 » = douteux -> à corriger)
    local d = teal:gsub("^%s+", ""):gsub("[%s.,:;]+$", "")
    local v = tonumber(d)
    if d:match("^%d%d?%d?%d?$") and v and v <= 1000 then q = v end
  end

  -- 3e passe (ligne isolée, noir sur blanc) : la plus fiable -> elle a priorité
  local bandQ
  if bandL and #bandL > 0 then
    -- écarter la rangée « Capacity: I.OOSCU » (souvent coupée en deux morceaux)
    local capY = {}
    for _, l in ipairs(bandL) do
      local lt = l.text:lower()
      if lt:find("apac", 1, true) or lt:find("pacit", 1, true) or lt:find("city", 1, true)
        or lt:find("[%.,_%-;][o0][o0]%s*s") then capY[#capY + 1] = l.y end
    end
    local rows = {}
    for _, l in ipairs(bandL) do
      local nearCap = false
      for _, cy in ipairs(capY) do if math.abs(l.y - cy) <= 16 then nearCap = true end end
      if not nearCap then rows[#rows + 1] = l end
    end
    table.sort(rows, function(a, b) if math.abs(a.y - b.y) > 12 then return a.y < b.y end return a.x < b.x end)
    -- la ligne qui contient « SCU » (ou à défaut la première)
    local ly
    for _, l in ipairs(rows) do if l.text:lower():find("s%s*c%s*u") then ly = l.y; break end end
    ly = ly or (rows[1] and rows[1].y)
    local parts = {}
    for _, l in ipairs(rows) do if ly and math.abs(l.y - ly) <= 12 then parts[#parts + 1] = l.text end end
    local t = table.concat(parts, " ")
    if not mat then mat = O.match(t:match("^[%a%s'%-]+") or "", 1) end
    local rest = strip_name(t, mat)                        -- retirer le nom
    -- quantité : « 0.054 SCU », « 2SCU », « 15 cSCU »
    local n, c = rest:match("([%d%.,oOiIl|]+)%s*([cC]?)%s*[sS5][cC][uU]")
    local bq = n and tonumber(digits(n))
    if bq and c ~= "" then bq = bq / 100 end
    if bq and capv and bq > capv then bq = nil end
    if bq and bq > 0 then qty = bq; qtyGuess = nil end
    -- qualité : premier nombre entier (pas celui des SCU)
    local r2 = rest:gsub("[%d%.,oOiIl|]+%s*[cC]?%s*[sS5][cC][uU]", " ")
    for tok in r2:gmatch("%S+") do
      local v = tok:match("^(%d%d?%d?%d?)$")
      if tok == "O" or tok == "o" then v = "0" end                        -- « Tin O » = qualité 0
      -- « S7S », « S47 » : S lu à la place de 5 (seulement s'il y a aussi un vrai chiffre)
      if not v and tok:match("^[%dSs][%dSs]?[%dSs]$") and tok:find("%d") then v = tok:gsub("[Ss]", "5") end
      v = tonumber(v)
      if v and v <= 1000 then q = v; bandQ = tok; break end
    end
  end

  -- lecture douteuse : « Si4 », « 47 » (premier chiffre perdu)…
  local qGuess = false
  if not q and teal then
    local m = teal:match("^%s*([%dSsiIlOo][%dSsiIlOo][%dSsiIlOo])[%s%.,]*$")
    if m and m:find("%d") then q = tonumber((m:gsub("[Ss]", "5"):gsub("[iIl]", "1"):gsub("[Oo]", "0"))); qGuess = true end
  end
  if q and q >= 1 and q < 100 then
    -- 1 ou 2 chiffres : sans doute le début coupé. Une case « 547Q » visible qui finit pareil le confirme.
    local suf, found, n = tostring(q), nil, 0
    local all = {}
    for _, l in ipairs(lines) do all[#all + 1] = l end
    for _, l in ipairs(zoom or {}) do all[#all + 1] = l end
    for _, l in ipairs(bandL or {}) do all[#all + 1] = l end
    local seen = {}
    for _, l in ipairs(all) do
      local cv = cell_quality(l.text)
      if cv and cv >= 100 and tostring(cv):sub(-#suf) == suf and not seen[cv] then seen[cv] = true; found = cv; n = n + 1 end
    end
    if n == 1 then q = found else qGuess = true end
  end
  return { file = file, raw = raw, mat = mat or raw, known = mat ~= nil, qty = qty, q = q, cap = capv,
    qtyGuess = qtyGuess, qGuess = qGuess, ok = mat ~= nil and qty ~= nil and q ~= nil and not qtyGuess and not qGuess }
end

-- Lit les nouveaux blocs du fichier de résultats
function O.read_results()
  local path = S.dir .. "/ocr_resultats.txt"
  local f = io.open(path, "rb")
  if not f then return {} end
  local size = f:seek("end")
  if size < O.pos then O.pos = 0 end
  if size == O.pos then f:close(); return {} end
  f:seek("set", O.pos)
  local chunk = f:read(size - O.pos)
  f:close()
  local last = chunk:match(".*()@@END[^\n]*\n")
  if not last then return {} end
  local endline = chunk:find("\n", last)
  chunk = chunk:sub(1, endline)
  O.pos = O.pos + #chunk
  chunk = chunk:gsub("\239\187\191", "")
  local recs, cur = {}, nil
  for line in chunk:gmatch("[^\r\n]+") do
    local img = line:match("^@@IMAGE\t(.*)")
    if img then cur = { file = img, lines = {}, zoom = nil }
    elseif line:match("^@@WORDS") and cur then cur.words = {}; cur.inwords = true
    elseif line:match("^@@BAND") and cur then cur.band = {}; cur.inband = true
    elseif line:match("^@@ZOOM") and cur then cur.zoom = {}
    elseif line:match("^@@ERROR") and cur then cur.err = line:match("^@@ERROR\t(.*)")
    elseif line:match("^@@END") and cur then
      local r
      if not cur.err then
        local RO = require("src.refinery_ocr")
        if RO.is_refinery(cur.lines) then
          r = RO.parse(cur.lines, cur.words or {}, cur.file, O.match)
        else
          r = O.parse(cur.lines, cur.file, cur.zoom, cur.band)
        end
      end
      recs[#recs + 1] = r or { file = cur.file, none = true, err = cur.err }
      cur = nil
    elseif cur then
      local y, x, t = line:match("^(%-?%d+)\t(%-?%d+)\t(.*)$")
      if y then
        local dst = cur.inwords and cur.words or cur.inband and cur.band or cur.zoom or cur.lines
        dst[#dst + 1] = { y = tonumber(y), x = tonumber(x), text = t }
      end
    end
  end
  return recs
end

-- À appeler à chaque frame. Retourne les nouveaux enregistrements lisibles.
function O.tick(dt)
  O.hbT = O.hbT + dt
  O.readT = O.readT + dt
  if O.running and O.hbT > 5 then O.hbT = 0; heartbeat() end
  if O.readT < 1 then return nil end
  O.readT = 0
  local st = fetch.readfile(S.dir .. "/ocr_statut.txt")
  if st then st = st:gsub("\239\187\191", ""):gsub("%s+$", "") end
  if st and st:find("^ERREUR") then O.status = st; O.running = false end
  local recs = O.read_results()
  local got = {}
  for _, r in ipairs(recs) do
    O.imgs = (O.imgs or 0) + 1
    if r.err then O.errs = (O.errs or 0) + 1; O.lastErr = r.err end
    if O.dir and r.file then r.path = O.dir .. "/" .. r.file end
    -- une seule ligne par capture (relire le dossier remplace l'ancienne lecture)
    for k = #O.pending, 1, -1 do if O.pending[k].file == r.file then table.remove(O.pending, k) end end
    if r.kind == "refinery" then
      -- écran de raffinerie : directement dans « Mes raffinages » (pas de caisse à valider)
      local Jobs = require("src.jobs")
      local RO = require("src.refinery_ocr")
      local msg = #(r.panels or {}) > 0 and Jobs.ingest(r, RO.shot_time(r.file), r.path) or nil
      O.refinery = (O.refinery or 0) + 1
      if msg then O.jobsNew = true end   -- l'onglet Inventaire bascule sur « Mes raffinages »
      O.lastRefinery = msg and (L("Raffinerie ") .. (r.station or "?") .. " : " .. msg) or "Raffinerie : tableau illisible"
      O.found = (O.found or 0) + 1
      r.toast = O.lastRefinery
      got[#got + 1] = r
    elseif r.none then
      r.mat = "Infobulle introuvable"; r.known = false
      O.pending[#O.pending + 1] = r
    else
      O.pending[#O.pending + 1] = r; got[#got + 1] = r; O.found = (O.found or 0) + 1
    end
  end
  if O.busy then
    O.busyT = (O.busyT or 0) + 1
    if not st and O.busyT > 25 then
      O.busy = false
      O.status = "ERREUR : la lecture n'a pas démarré (PowerShell). Note le message et écris-moi."
    end
  end
  if O.busy and (O.imgs or 0) > 0 and not (st and st:find("^ARRET")) then
    O.status = L("Lecture des captures… %d image(s) lue(s)"):format(O.imgs)
  end
  if O.busy and st and st:find("^ARRET") then
    O.busy = false
    local n = tonumber(st:match("ARRET%s+(%d+)")) or O.imgs or 0
    if n == 0 then O.status = "Aucune image lue dans ce dossier."
    elseif (O.errs or 0) > 0 and (O.found or 0) == 0 then
      O.status = L("ERREUR : %d image(s) n'ont pas pu être lues par l'OCR de Windows. Détail : %s"):format(O.errs, O.lastErr or "?")
    elseif (O.found or 0) == 0 then
      O.status = (L("ERREUR : %d image(s) lue(s), mais aucune infobulle de caisse reconnue. Vérifie que l'infobulle ")
        .. L("(nom, Capacity, quantité) est bien visible sur la capture.")):format(n)
    else
      local nr = O.refinery or 0
      if O.found - nr == 0 then
        O.status = L("Terminé : %d image(s) lue(s), %d écran(s) de raffinerie : voir « Mes raffinages » à droite."):format(n, nr)
      else
      O.status = L("Terminé : %d image(s) lue(s), %d caisse(s) reconnue(s)%s — à valider ci-dessous."):format(n, O.found - nr,
        nr > 0 and (", " .. nr .. L(" écran(s) de raffinerie (voir « Mes raffinages »)")) or "")
      end
    end
  end
  return got
end

-- Capture traitée : à la Corbeille si l'option est active (par défaut)
function O.discard(r)
  if not r or not r.path then return false end
  local c = S.config.ocr or {}
  if c.recycle == false then return false end
  return require("src.winfs").recycle(r.path)
end

-- Au démarrage : ne pas reprendre les anciens résultats
function O.init()
  local f = io.open(S.dir .. "/ocr_resultats.txt", "rb")
  if f then O.pos = f:seek("end"); f:close() end
end

return O
