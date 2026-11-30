-- Préparation d'une version publique (verrouillée) de Versecraft.
-- Lancé par « Publier.bat » (SCCompanion.exe --publier, lanceur de développement) sur le PC du développeur :
--   1. compile tout le code Lua en bytecode LuaJIT sans informations de débogage (avec le LuaJIT exact de LÖVE),
--   2. l'emballe dans une archive intégrée à Versecraft.exe (plus de dossier app/ lisible ni modifiable),
--   3. copie à côté de l'exe seulement ce qui doit rester un fichier : DLL, libzstd, licences, LISEZMOI.
-- La version publique ignore tout dossier app/ externe : on ne peut pas remplacer son code.
local P = {}

local bit = require("bit")

-- CRC-32 (pour l'archive zip)
local crcT = {}
for i = 0, 255 do
  local c = i
  for _ = 1, 8 do
    if bit.band(c, 1) ~= 0 then c = bit.bxor(bit.rshift(c, 1), 0xEDB88320) else c = bit.rshift(c, 1) end
  end
  crcT[i] = c
end
local function crc32(s)
  local c = 0xFFFFFFFF
  for i = 1, #s do c = bit.bxor(crcT[bit.band(bit.bxor(c, s:byte(i)), 0xFF)], bit.rshift(c, 8)) end
  c = bit.bxor(c, 0xFFFFFFFF)
  if c < 0 then c = c + 4294967296 end
  return c
end
local function u16(n) return string.char(n % 256, math.floor(n / 256) % 256) end
local function u32(n) return u16(n % 65536) .. u16(math.floor(n / 65536) % 65536) end

-- archive zip sans compression : files = { {name, data} }
-- deflate = true : fichiers compressés (zip de distribution) ; sinon stockés (archive intégrée à l'exe)
local function zip(files, deflate)
  local out, cd, off = {}, {}, 0
  for _, f in ipairs(files) do
    local name, data = f[1], f[2]
    local crc = crc32(data)
    local method, body = 0, data
    if deflate then
      local okc, comp = pcall(love.data.compress, "string", "deflate", data, 9)
      if okc and comp and #comp < #data then method, body = 8, comp end
    end
    local hdr = "PK\3\4" .. u16(20) .. u16(0) .. u16(method) .. u16(0) .. u16(0x21) .. u32(crc) .. u32(#body) .. u32(#data)
      .. u16(#name) .. u16(0) .. name
    out[#out + 1] = hdr; out[#out + 1] = body
    cd[#cd + 1] = "PK\1\2" .. u16(20) .. u16(20) .. u16(0) .. u16(method) .. u16(0) .. u16(0x21) .. u32(crc) .. u32(#body)
      .. u32(#data) .. u16(#name) .. u16(0) .. u16(0) .. u16(0) .. u16(0) .. u32(0) .. u32(off) .. name
    off = off + #hdr + #body
  end
  local cds = table.concat(cd)
  return table.concat(out) .. cds .. "PK\5\6" .. u16(0) .. u16(0) .. u16(#files) .. u16(#files) .. u32(#cds) .. u32(off) .. u16(0)
end

local function readf(p)
  local f = io.open(p, "rb"); if not f then return nil end
  local d = f:read("*a"); f:close(); return d
end
local function writef(p, d)
  local f, e = io.open(p, "wb"); if not f then return nil, e end
  f:write(d); f:close(); return true
end

-- fichiers de l'app à emballer (le dossier de travail moins les outils de développement)
local SKIP = { ["tools/extract.lua"] = true, ["src/publish.lua"] = true }
local function collect(root, rel, out)
  for _, name in ipairs(love.filesystem.getDirectoryItems(root .. rel)) do
    local p = rel .. name
    local info = love.filesystem.getInfo(root .. p)
    if info and info.type == "directory" then
      if p ~= "bin" then collect(root, p .. "/", out) end
    elseif info and not SKIP[p] and not p:match("%.md$") then
      out[#out + 1] = p
    end
  end
  return out
end

-- lanceur de la version publique : code uniquement dans l'exe
local MAIN = [[
PUBLIC_BUILD = true
APP_ROOT = "app/"
love.filesystem.setRequirePath("app/?.lua;app/?/init.lua")
require("app")
]]
local CONF = [[
function love.conf(t)
  t.identity = "SCCompanion"
  t.appendidentity = true   -- les fichiers intégrés à l'exe passent avant le dossier utilisateur (%APPDATA%)
  t.version = "11.5"
  t.window.title = "Versecraft — Star Citizen crafting & mining"
  t.window.width = 1360
  t.window.height = 820
  t.window.minwidth = 1100
  t.window.minheight = 640
  t.window.resizable = true
  t.window.vsync = 1
  t.window.msaa = 2
  t.modules.joystick = false
  t.modules.physics = false
  t.modules.audio = false
  t.modules.sound = false
  t.modules.video = false
end
]]

local function compile(src, name)
  local fn, err = loadstring(src, "=" .. name)
  if not fn then return nil, err end
  return string.dump(fn, true)            -- true = sans noms de variables ni numéros de ligne
end

-- log(msg) : affichage de la progression ; retourne true ou nil, erreur
function P.run(log)
  local base = love.filesystem.getSourceBaseDirectory()
  local root = APP_ROOT or "app/"
  local dev = base .. "/publier"            -- runtime LÖVE avec icône, licences, LISEZMOI
  local dest = base .. "/Publication"
  local runtime = readf(dev .. "/love_runtime.bin")
  if not runtime then return nil, "publier/love_runtime.bin introuvable" end
  local files = {}
  local n, bytes = 0, 0
  for _, p in ipairs(collect(root, "", {})) do
    local data = love.filesystem.read(root .. p)
    if p:match("%.lua$") then
      local bc, err = compile(data, p)
      if not bc then return nil, p .. " : " .. tostring(err) end
      data = bc; n = n + 1
    end
    bytes = bytes + #data
    files[#files + 1] = { "app/" .. p, data }
  end
  table.sort(files, function(a, b) return a[1] < b[1] end)
  local m, e1 = compile(MAIN, "main.lua"); if not m then return nil, e1 end
  local c, e2 = compile(CONF, "conf.lua"); if not c then return nil, e2 end
  table.insert(files, 1, { "conf.lua", c })
  table.insert(files, 1, { "main.lua", m })
  log(("%d fichiers Lua compilés en bytecode, %d fichiers au total (%.1f Mo)"):format(n, #files, bytes / 1048576))

  require("src.fetch").mkdir(dest)
  local exe = runtime .. zip(files)
  os.remove(dest .. "/SCCompanion.exe")   -- ancien nom de l'app (avant Versecraft)
  local ok, err = writef(dest .. "/Versecraft.exe", exe)
  if not ok then return nil, "écriture de Versecraft.exe : " .. tostring(err) end
  log("Versecraft.exe écrit (code intégré, non modifiable)")
  local dist = { { "Versecraft.exe", exe } }

  -- fichiers qui doivent rester visibles
  local copies = {
    { base, { "love.dll", "lua51.dll", "SDL2.dll", "OpenAL32.dll", "mpg123.dll", "msvcp120.dll", "msvcr120.dll" } },
    { base .. "/app/bin", { "libzstd.dll" } },
    { dev, { "README.txt", "LICENCE.txt", "LICENCES-TIERS.txt" } },
  }
  for _, grp in ipairs(copies) do
    for _, f in ipairs(grp[2]) do
      local d = readf(grp[1] .. "/" .. f)
      if not d then return nil, f .. " introuvable dans " .. grp[1] end
      local ok2, e3 = writef(dest .. "/" .. f, d)
      if not ok2 then return nil, f .. " : " .. tostring(e3) end
      dist[#dist + 1] = { f, d }
    end
  end
  log("DLL, README et licences copiés")

  -- archive prête à publier : SCCompanion-vX.YY.zip (les mêmes fichiers, sans dossier data)
  table.sort(dist, function(a, b) return a[1]:lower() < b[1]:lower() end)
  local zname = "Versecraft-v" .. tostring(APP_VERSION or "0") .. ".zip"
  local zdata = zip(dist, true)
  local okz, ez = writef(dest .. "/" .. zname, zdata)
  if not okz then return nil, zname .. " : " .. tostring(ez) end
  log(("%s créé : %d fichiers, %.1f Mo — c'est le fichier à joindre à la Release GitHub"):format(zname, #dist, #zdata / 1048576))
  -- installateur Windows (Inno Setup) : Versecraft-Setup-vX.YY.exe, à côté du zip.
  -- En pause jusqu'à ce que l'app soit signée (un installateur non signé inquiète les joueurs) :
  -- passer P.MAKE_SETUP à true pour le réactiver.
  if P.MAKE_SETUP then
    local okI, msgI = pcall(P.setup, dest, dev, dist)
    log(okI and msgI or ("Installateur non créé : " .. tostring(msgI)))
  end
  log("Terminé : " .. dest)
  return true
end

P.MAKE_SETUP = false   -- installateur en pause jusqu'à la signature de l'app

-- Script Inno Setup + compilation (si Inno Setup 6 est installé sur le PC du développeur)
function P.setup(dest, dev, dist)
  local ver = tostring(APP_VERSION or "0")
  local ico = readf(dev .. "/Versecraft.ico")
  if ico then writef(dest .. "/Versecraft.ico", ico) end
  local files = {}
  for _, f in ipairs(dist) do
    files[#files + 1] = ('Source: "%s"; DestDir: "{app}"; Flags: ignoreversion'):format(f[1])
  end
  local iss = table.concat({
    '; Généré par Publier.bat — ne pas modifier à la main',
    '[Setup]',
    'AppId={{8C5E2B1A-5D4F-4B9A-9C61-7A3E0F2B9D11}',
    'AppName=Versecraft',
    'AppVersion=' .. ver,
    'AppVerName=Versecraft ' .. ver,
    'AppPublisher=Viperhill',
    'AppPublisherURL=https://github.com/viperhill1/Versecraft',
    'AppSupportURL=https://github.com/viperhill1/Versecraft/issues',
    'DefaultDirName={autopf}\\Versecraft',
    'DisableProgramGroupPage=yes',
    'PrivilegesRequired=lowest',
    'OutputDir=.',
    'OutputBaseFilename=Versecraft-Setup-v' .. ver,
    ico and 'SetupIconFile=Versecraft.ico' or '',
    'UninstallDisplayIcon={app}\\Versecraft.exe',
    'LicenseFile=LICENCE.txt',
    'Compression=lzma2/max',
    'SolidCompression=yes',
    'WizardStyle=modern',
    'CloseApplications=yes',
    'ShowLanguageDialog=auto',
    '',
    '[Languages]',
    'Name: "en"; MessagesFile: "compiler:Default.isl"',
    'Name: "fr"; MessagesFile: "compiler:Languages\\French.isl"',
    '',
    '[Tasks]',
    'Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"',
    '',
    '[Files]',
    table.concat(files, "\r\n"),
    '',
    '[Icons]',
    'Name: "{autoprograms}\\Versecraft"; Filename: "{app}\\Versecraft.exe"',
    'Name: "{autodesktop}\\Versecraft"; Filename: "{app}\\Versecraft.exe"; Tasks: desktopicon',
    '',
    '[Run]',
    'Filename: "{app}\\Versecraft.exe"; Description: "{cm:LaunchProgram,Versecraft}"; Flags: nowait postinstall skipifsilent',
    '',
    '; le dossier « data » (inventaire, hangar, réglages) est créé par l\'app : il reste après une désinstallation',
  }, "\r\n")
  local ok, err = writef(dest .. "/Versecraft.iss", "\239\187\191" .. iss .. "\r\n")
  if not ok then return "Versecraft.iss : " .. tostring(err) end
  -- trouver le compilateur d'Inno Setup 6
  local cands = {
    (os.getenv("ProgramFiles(x86)") or "C:/Program Files (x86)") .. "/Inno Setup 6/ISCC.exe",
    (os.getenv("ProgramFiles") or "C:/Program Files") .. "/Inno Setup 6/ISCC.exe",
    (os.getenv("LOCALAPPDATA") or "") .. "/Programs/Inno Setup 6/ISCC.exe",
  }
  local iscc
  for _, c in ipairs(cands) do local f = io.open(c, "rb"); if f then f:close(); iscc = c; break end end
  if not iscc then return "Inno Setup 6 introuvable : seul le zip est créé (installe Inno Setup pour avoir aussi Versecraft-Setup-v" .. ver .. ".exe)" end
  local ffi = require("ffi")
  pcall(ffi.cdef, [[ void* ShellExecuteA(void* hwnd, const char* op, const char* file, const char* params, const char* dir, int show); ]])
  local r = ffi.load("shell32").ShellExecuteA(nil, "open", (iscc:gsub("/", "\\")), "/Q Versecraft.iss", (dest:gsub("/", "\\")), 0)
  if tonumber(ffi.cast("intptr_t", r)) <= 32 then return "Inno Setup n'a pas pu être lancé" end
  return "Versecraft-Setup-v" .. ver .. ".exe en cours de création (quelques secondes) — à joindre aussi à la Release GitHub"
end

return P
