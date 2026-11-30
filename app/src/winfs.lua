-- Accès fichiers Windows sans console : liste de dossier et test d'existence via l'API Win32 (FFI).
-- Évite les fenêtres noires (cmd) qui apparaissent avec io.popen / os.execute.
local W = {}

local IS_WIN = love and love.system and love.system.getOS() == "Windows"
local ffi, k32
if IS_WIN then
  local ok
  ok, ffi = pcall(require, "ffi")
  if ok then
    pcall(ffi.cdef, [[
      typedef struct { uint32_t dwLowDateTime, dwHighDateTime; } SCC_FILETIME;
      typedef struct {
        uint32_t dwFileAttributes;
        SCC_FILETIME ftCreationTime, ftLastAccessTime, ftLastWriteTime;
        uint32_t nFileSizeHigh, nFileSizeLow, dwReserved0, dwReserved1;
        uint16_t cFileName[260];
        uint16_t cAlternateFileName[14];
      } SCC_WIN32_FIND_DATAW;
      int MultiByteToWideChar(unsigned int cp, uint32_t flags, const char* s, int n, uint16_t* w, int wn);
      int WideCharToMultiByte(unsigned int cp, uint32_t flags, const uint16_t* w, int wn, char* s, int n, const char* d, int* u);
      void* FindFirstFileW(const uint16_t* name, SCC_WIN32_FIND_DATAW* data);
      int FindNextFileW(void* h, SCC_WIN32_FIND_DATAW* data);
      int FindClose(void* h);
      uint32_t GetFileAttributesW(const uint16_t* name);
    ]])
    pcall(ffi.cdef, [[ int CreateDirectoryW(const uint16_t* name, void* sec); ]])
    k32 = ffi.C
  else
    ffi = nil
  end
end

local function wide(s)
  local n = k32.MultiByteToWideChar(65001, 0, s, -1, nil, 0)
  local buf = ffi.new("uint16_t[?]", n + 1)
  k32.MultiByteToWideChar(65001, 0, s, -1, buf, n)
  return buf
end

local function narrow(w)
  local n = k32.WideCharToMultiByte(65001, 0, w, -1, nil, 0, nil, nil)
  local buf = ffi.new("char[?]", n + 1)
  k32.WideCharToMultiByte(65001, 0, w, -1, buf, n, nil, nil)
  return ffi.string(buf)
end

W.available = ffi ~= nil and k32 ~= nil

-- Noms des fichiers (pas des dossiers) de `dir` ; filtre Lua optionnel sur le nom en minuscules
function W.list(dir, luapattern)
  local out = {}
  if not W.available then return nil end
  local data = ffi.new("SCC_WIN32_FIND_DATAW")
  local h = k32.FindFirstFileW(wide((dir:gsub("/", "\\")) .. "\\*"), data)
  if h == nil or ffi.cast("intptr_t", h) == -1 then return out end
  repeat
    local isdir = bit.band(data.dwFileAttributes, 0x10) ~= 0
    if not isdir then
      local name = narrow(data.cFileName)
      if not luapattern or name:lower():match(luapattern) then out[#out + 1] = name end
    end
  until k32.FindNextFileW(h, data) == 0
  k32.FindClose(h)
  return out
end

function W.isdir(path)
  if not W.available then return nil end
  local a = k32.GetFileAttributesW(wide((path:gsub("/", "\\"))))
  return a ~= 0xFFFFFFFF and bit.band(a, 0x10) ~= 0
end


-- Boîte « Choisir un dossier » native de Windows (aucune console). Retourne le chemin ou nil.
local shell
function W.pick_folder(title)
  if not W.available then return nil end
  local ok, res = pcall(function()
    pcall(ffi.cdef, [[
      typedef struct {
        void* hwndOwner; void* pidlRoot; uint16_t* pszDisplayName; const uint16_t* lpszTitle;
        uint32_t ulFlags; void* lpfn; intptr_t lParam; int iImage;
      } SCC_BROWSEINFOW;
      void* SHBrowseForFolderW(SCC_BROWSEINFOW* bi);
      int SHGetPathFromIDListW(void* pidl, uint16_t* path);
      long CoInitializeEx(void* r, uint32_t m);
      void CoTaskMemFree(void* p);
      void* GetActiveWindow(void);
    ]])
    shell = shell or ffi.load("shell32")
    local ole = ffi.load("ole32")
    ole.CoInitializeEx(nil, 2)
    local disp = ffi.new("uint16_t[520]")
    local bi = ffi.new("SCC_BROWSEINFOW")
    bi.hwndOwner = ffi.load("user32").GetActiveWindow()
    bi.pszDisplayName = disp
    bi.lpszTitle = wide(title or "Choisir un dossier")
    bi.ulFlags = 0x1 + 0x40   -- dossiers seulement + nouveau style (avec barre d'adresse)
    local pidl = shell.SHBrowseForFolderW(bi)
    if pidl == nil then return nil end
    local buf = ffi.new("uint16_t[1024]")
    local got = shell.SHGetPathFromIDListW(pidl, buf)
    ole.CoTaskMemFree(pidl)
    if got == 0 then return nil end
    return narrow(buf)
  end)
  if ok then return res end
  return nil
end


-- Envoie un fichier à la Corbeille (récupérable). Retourne true si c'est fait.
function W.recycle(path)
  if not W.available or not path or path == "" then return false end
  local ok, res = pcall(function()
    pcall(ffi.cdef, [[
      typedef struct {
        void* hwnd; uint32_t wFunc; const uint16_t* pFrom; const uint16_t* pTo; uint16_t fFlags;
        int fAnyOperationsAborted; void* hNameMappings; const uint16_t* lpszProgressTitle;
      } SCC_SHFILEOPSTRUCTW;
      int SHFileOperationW(SCC_SHFILEOPSTRUCTW* op);
    ]])
    shell = shell or ffi.load("shell32")
    local w = wide((path:gsub("/", "\\")))
    local n = 0
    while w[n] ~= 0 do n = n + 1 end
    local from = ffi.new("uint16_t[?]", n + 2)          -- double zéro final exigé
    ffi.copy(from, w, n * 2)
    local op = ffi.new("SCC_SHFILEOPSTRUCTW")
    op.wFunc = 3                                         -- FO_DELETE
    op.pFrom = from
    op.fFlags = 0x0454                                   -- corbeille, silencieux, sans confirmation ni erreur
    return shell.SHFileOperationW(op) == 0 and op.fAnyOperationsAborted == 0
  end)
  return ok and res or false
end

-- Crée un dossier (et ses parents) sans lancer cmd.exe : instantané et sans fenêtre noire
function W.mkdir(path)
  if not W.available then return false end
  local p = (path:gsub("/", "\\")):gsub("\\+$", "")
  local acc = ""
  for part in p:gmatch("[^\\]+") do
    acc = (acc == "" and (p:sub(1, 2) == "\\\\" and "\\\\" or "") .. part) or (acc .. "\\" .. part)
    if not acc:match("^%a:$") then k32.CreateDirectoryW(wide(acc), nil) end
  end
  return true
end

return W
