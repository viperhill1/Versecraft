-- Lecture d'une capture de l'écran « REFINEMENT CENTER » (raffinerie)
-- Entrées : lignes de la 1re passe (image entière) et mots de la passe « tableau »
--   (chaque mot : y = haut du mot, x = CENTRE du mot, en pixels de la capture d'origine).
-- Sortie : { kind = "refinery", station, panels = { {n, status, method, remain (s), rows = {...}} } }
--   rows d'une commande en préparation (SETUP)   : { mat, q, raw  (cSCU de minerai brut) }
--   rows d'une commande en cours (PROCESSING)     : { mat, q, yield (cSCU raffinés), todo, done }
local P = {}

local METHODS = {
  { "dinyx", "SOLVENT" }, { "ferron", "EXCHANGE" }, { "pyro", "CHROMAL" }, { "electro", "STAROL" },
  { "thermo", "THERMON" }, { "thermo", "DEPOSIT" }, { "gaskin", "GASKIN" }, { "cormack", "CORMACK" },
  { "kazen", "WINNOW" }, { "xcr", "XCR" },
}

local function up(t) return (t or ""):upper() end

-- « 1O96 », « l53 », « @ » (zéro barré) -> nombre
local function num(t)
  if not t then return nil end
  t = t:gsub("[%(%)%[%]«»,;:'`\"|]", "")
  if t == "@" or t == "e" or t == "θ" or t == "o" or t == "O" or t == "Ø" then return 0 end
  t = t:gsub("[oOD@]", "0"):gsub("[iIlL!]", "1"):gsub("[sS]", "5"):gsub("[B]", "8")
  if not t:match("^%d+%.?%d*$") then return nil end
  return tonumber(t)
end

local function is_num(t) return num(t) ~= nil and t:find("%d") ~= nil end

local function method_of(text)
  local u = up(text)
  for _, m in ipairs(METHODS) do if u:find(m[2], 1, true) then return m[1] end end
end

-- Durée « 18h 37m », « 4h 48m », « 2d 3h », « 37m », « 12s »
local function duration(text)
  local u = text:lower():gsub("%s+", " ")
  -- « h » mal lu : « 41-1 48m » = 4h 48m, « 1811 37m » = 18h 37m
  u = u:gsub("(%d)[1il|]%-[1il|]", "%1h"):gsub("^(%d%d?)11(%s+%d+m)", "%1h%2"):gsub("(%s)(%d%d?)11(%s+%d+m)", "%1%2h%3")
  local s, found = 0, false
  for n, unit in u:gmatch("(%d+)%s*([dhms])") do
    n = tonumber(n)
    if unit == "d" then s = s + n * 86400 elseif unit == "h" then s = s + n * 3600
    elseif unit == "m" then s = s + n * 60 else s = s + n end
    found = true
  end
  return found and s or nil
end

function P.is_refinery(lines)
  for _, l in ipairs(lines) do
    local u = up(l.text)
    if u:find("REFINEMENT", 1, true) or u:find("REFINMENT", 1, true) then return l end
  end
end

-- Regroupe des mots en rangées (même hauteur à ±tol pixels)
local function rows_of(ws, tol)
  table.sort(ws, function(a, b) return a.y < b.y end)
  local rows = {}
  for _, w in ipairs(ws) do
    local r = rows[#rows]
    if r and math.abs(w.y - r.y) <= tol then r.words[#r.words + 1] = w
    else rows[#rows + 1] = { y = w.y, words = { w } } end
  end
  for _, r in ipairs(rows) do table.sort(r.words, function(a, b) return a.x < b.x end) end
  return rows
end

function P.parse(lines, words, file, match)
  local title = P.is_refinery(lines)
  if not title then return nil end
  local res = { kind = "refinery", file = file, panels = {} }

  -- station : texte en majuscules à gauche du titre, sur la même hauteur (« LEVSKI »)
  local best
  for _, l in ipairs(lines) do
    local u = up(l.text)
    if l ~= title and math.abs(l.y - title.y) < 90 and l.x < title.x - 600 and l.text:match("%a%a%a")
        and not l.text:find("%d") and not u:find("ORDER", 1, true) and not u:find("BALANCE", 1, true) then
      if not best or l.x < best.x then best = l end
    end
  end
  if best then res.station = best.text:gsub("^%W+", ""):gsub("%W+$", "") end

  -- en-têtes de colonnes : un « QUALITY » par commande
  local heads = {}
  for _, w in ipairs(words) do
    local uq = up(w.text)
    if uq:match("^[QO0]UAL") or uq:match("^.UALIT") then heads[#heads + 1] = { q = w, y = w.y } end
  end
  table.sort(heads, function(a, b) return a.q.x < b.q.x end)
  if #heads == 0 then return res end

  for i, h in ipairs(heads) do
    -- colonnes sur la même rangée que QUALITY, à sa droite
    local cols = { q = h.q.x }
    local left = h.q.x - 520
    local right = heads[i + 1] and (heads[i + 1].q.x - 520) or math.huge
    for _, w in ipairs(words) do
      if math.abs(w.y - h.y) <= 14 and w.x > h.q.x and w.x < right then
        local u = up(w.text)
        if u:match("^YIEL") then cols.yield = w.x
        elseif u:match("^QTY") or u == "OTY" or u == "QT" or u == "0TY" then cols.qty = w.x
        elseif u:match("^TO") then cols.todo = w.x
        elseif u == "DO" then cols.todo = cols.todo or (w.x - 18)
        elseif u:match("^DON") then cols.done = w.x
        elseif u:match("^REF") then cols.refine = w.x end
      end
    end
    local p = { rows = {}, setup = cols.qty ~= nil }

    -- statut et n° de commande au-dessus de l'en-tête
    for _, w in ipairs(words) do
      if w.x >= left and w.x < right and w.y < h.y - 20 and w.y > h.y - 400 then
        local u = up(w.text)
        if u:match("^PROCESS") then p.status = "processing"
        elseif u:match("^SETUP") then p.status = "setup"
        elseif u:match("^COMPLET") or u:match("^READY") or u:match("^FINISH") then p.status = "done" end
        if u:match("^ORDER") then
          for _, w2 in ipairs(words) do
            if math.abs(w2.y - w.y) <= 14 and w2.x > w.x and w2.x < w.x + 260 and w2.text:match("^%d+$") then
              p.n = tonumber(w2.text)
            end
          end
        end
      end
    end
    if p.setup then p.status = "setup"; p.n = nil end

    -- fin du tableau : libellé « YIELD » / « TOTAL » aligné à gauche
    local stopY = math.huge
    for _, w in ipairs(words) do
      local u = up(w.text)
      if w.x >= left and w.x < h.q.x - 150 and w.y > h.y + 20 and (u == "YIELD" or u:match("^TOTAL")) and w.y < stopY then
        stopY = w.y
      end
    end

    local body = {}
    for _, w in ipairs(words) do
      if w.x >= left and w.x < right and w.y > h.y + 18 and w.y < stopY - 8 then body[#body + 1] = w end
    end
    for _, r in ipairs(rows_of(body, 18)) do
      local name, vals = {}, {}
      for _, w in ipairs(r.words) do
        if w.x < h.q.x - 70 then
          local t = w.text:gsub("[%[%]%(%)]", " ")
          for part in t:gmatch("%S+") do
            local letters = up(part):gsub("[^%a]", "")
            -- « (ORE) », « IOREJ », « (OREI », « [RAW] », « RAWI » : étiquettes, pas le nom
            local tag = #letters <= 5 and (letters:find("OR", 1, true) or letters:find("RAW", 1, true)
              or letters:find("GRE", 1, true) or letters:find("ON", 1, true) == 1)
            if part:match("%a%a") and not (tag and #name > 0) then name[#name + 1] = part end
          end
        elseif is_num(w.text) or (cols.done and math.abs(w.x - cols.done) < 50) then
          -- colonne la plus proche
          local bestc, bd
          for key, cx in pairs(cols) do
            local d = math.abs(w.x - cx)
            if not bd or d < bd then bestc, bd = key, d end
          end
          if bestc and bd < 90 and not vals[bestc] then vals[bestc] = num(w.text) end
        end
      end
      local raw = table.concat(name, " ")
      local u = up(raw)
      -- « BEXALITE (RAW) », « GOLD (ORE) » -> « Bexalite », « Gold »
      local clean = u:gsub("%f[%a]RAW%f[%A]", ""):gsub("%f[%a]ORE%f[%A]", ""):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
      if clean ~= "" and not u:find("INERT", 1, true) and (vals.q or vals.yield or vals.qty or vals.todo) then
        local nice = clean:lower():gsub("(%a)(%w*)", function(a, b) return a:upper() .. b end)
        local mat = match and match(nice, 2) or nice
        local row = { raw = raw, mat = mat or nice, known = mat ~= nil, q = vals.q }
        if p.setup then row.rawc = vals.qty
        else row.yield = vals.yield; row.todo = vals.todo; row.done = vals.done end
        if (p.setup and row.rawc) or (not p.setup and (row.yield or row.todo)) then p.rows[#p.rows + 1] = row end
      end
    end

    -- méthode (seulement en préparation) et temps restant : 1re passe, dans la colonne de la commande
    local remY
    for _, l in ipairs(lines) do
      if l.x >= left - 60 and l.x < right then
        p.method = p.method or method_of(l.text)
        if up(l.text):find("REMAIN", 1, true) then remY = l.y end
      end
    end
    if remY then
      local parts = {}
      for _, l in ipairs(lines) do
        if l.x >= left - 60 and l.x < right and l.y > remY - 40 and l.y < remY + 90 then
          local t = l.text:gsub("[Rr][Ee][Mm][Aa][Ii][Nn][Ii][Nn][Gg]", "")
          parts[#parts + 1] = t
        end
      end
      p.remain = duration(table.concat(parts, " "))
    end
    if #p.rows > 0 then res.panels[#res.panels + 1] = p end
  end
  return res
end

-- Heure de la capture d'après son nom « ScreenShot-2026-11-17_21-25-17-904.jpg » (heure locale)
function P.shot_time(file)
  local Y, M, D, h, m, s = (file or ""):match("(%d%d%d%d)%-(%d%d)%-(%d%d)_(%d%d)%-(%d%d)%-(%d%d)")
  if not Y then return nil end
  return os.time({ year = tonumber(Y), month = tonumber(M), day = tonumber(D), hour = tonumber(h), min = tonumber(m), sec = tonumber(s) })
end

P.num, P.duration, P.method_of = num, duration, method_of
return P
