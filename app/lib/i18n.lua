-- Langues de l'app.
-- L'interface est écrite en français ; en anglais, chaque texte affiché passe par I.tr :
--   1) traduction exacte (lang/en.lua, table `exact`) ;
--   2) sinon motifs pour les textes construits (table `patterns`, ex. « Ajouté à la file : 3 × Beryl ») ;
--   3) sinon le texte est affiché tel quel (noms du jeu, nombres…).
-- Noms du jeu (minerais, objets, missions) : anglais d'origine, ou noms français officiels du jeu
-- (data/noms_fr.lua, créé par la mise à jour) selon le réglage « noms du jeu ».
local I = { lang = "en", names = "en", memo = {}, memoN = 0 }

local EN
local function en()
  if EN == nil then
    local ok, t = pcall(require, "lang.en")
    EN = ok and t or { exact = {}, patterns = {} }
  end
  return EN
end

I.namesFr = {}

function I.set(lang, names)
  I.lang = lang or "en"   -- défaut : anglais (le joueur choisit le français dans ⚙ Réglages)
  I.names = names or "en"
  I.memo, I.memoN = {}, 0
end

function I.load_names(dir)
  local f = io.open(dir .. "/noms_fr.lua", "rb")
  if not f then I.namesFr = {}; return end
  local s = f:read("*a"); f:close()
  local chunk = s:byte(1) ~= 27 and (loadstring and loadstring(s) or load(s)) or nil   -- texte seulement
  if chunk and setfenv then setfenv(chunk, {}) end
  local ok, t = pcall(chunk or error)
  I.namesFr = ok and type(t) == "table" and t.names or {}
  -- les textes de l'interface ne sont pas des noms du jeu (ex. « Crafting » reste « Crafting »)
  for k in pairs(en().exact) do I.namesFr[k] = nil end
  I.memo, I.memoN = {}, 0
end

local function translate(s)
  if I.lang == "en" then
    local E = en()
    local x = E.exact[s]
    if x then return x end
    for _, p in ipairs(E.patterns) do
      local r, n = s:gsub(p[1], p[2])
      if n > 0 then
        if p[3] then r = p[3](r) end   -- traitement des morceaux (ex. noms d'unités)
        return r
      end
    end
  end
  if I.names == "fr" then
    local f = I.namesFr[s]
    if f then return f end
  end
  if I.lang == "en" and I.miss then I.miss[s] = true end
  return s
end

-- Outil de maintenance : SCC_I18N_MISS=fichier liste les textes affichés sans traduction anglaise
if os.getenv("SCC_I18N_MISS") then I.miss = {} end
function I.dump_missing()
  local path = os.getenv("SCC_I18N_MISS")
  if not (path and I.miss) then return end
  local t = {}
  for k in pairs(I.miss) do if k:find("[\195\194\226]") or k:find("%a%a%a") then t[#t + 1] = k end end
  table.sort(t)
  local f = io.open(path, "wb")
  if f then f:write(table.concat(t, "\n")); f:close() end
end

-- Texte affiché -> texte dans la langue choisie (résultats mémorisés)
function I.tr(s)
  if type(s) ~= "string" or s == "" then return s end
  if I.lang == "fr" and I.names ~= "fr" then return s end
  local m = I.memo[s]
  if m then return m end
  m = translate(s)
  if I.memoN > 20000 then I.memo, I.memoN = {}, 0 end
  I.memo[s] = m
  I.memoN = I.memoN + 1
  return m
end

-- Pour les textes construits dans le code : L("Ajouté à la file : %s"):format(x)
function I.L(s)
  if I.lang ~= "en" then return s end
  local x = en().exact[s]
  if not x and I.miss then I.miss[s] = true end
  return x or s
end

-- Nom du jeu dans la langue choisie (pour les textes composés)
function I.gn(s)
  if I.names == "fr" and type(s) == "string" then return I.namesFr[s] or s end
  return s
end

return I
