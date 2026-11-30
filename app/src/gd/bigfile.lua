-- Lecture de gros fichiers (Data.p4k = 160 Go) à n'importe quel décalage 64 bits.
-- io.open/seek de Lua est limité à 2 Go sous Windows : on passe par l'API Windows (FFI),
-- ou par fopen/fseeko ailleurs (tests sous Linux). Les tampons sont alloués avec malloc
-- (hors du tas de Lua) et doivent être libérés avec B.free.
local ffi = require("ffi")
local B = {}

pcall(ffi.cdef, [[
  void* malloc(size_t n);
  void free(void* p);
]])

local isWin = ffi.os == "Windows"

if isWin then
  pcall(ffi.cdef, [[
    typedef void* SCC_HANDLE;
    SCC_HANDLE CreateFileW(const uint16_t* name, uint32_t access, uint32_t share, void* sec,
                           uint32_t disposition, uint32_t flags, void* tmpl);
    int SetFilePointerEx(SCC_HANDLE h, int64_t dist, int64_t* newpos, uint32_t method);
    int ReadFile(SCC_HANDLE h, void* buf, uint32_t n, uint32_t* got, void* ov);
    int GetFileSizeEx(SCC_HANDLE h, int64_t* size);
    int CloseHandle(SCC_HANDLE h);
    int MultiByteToWideChar(unsigned int cp, uint32_t flags, const char* s, int n, uint16_t* w, int wn);
  ]])
else
  pcall(ffi.cdef, [[
    typedef struct SCC_FILE SCC_FILE;
    SCC_FILE* fopen(const char* p, const char* m);
    int fseeko(SCC_FILE* f, int64_t off, int whence);
    int64_t ftello(SCC_FILE* f);
    size_t fread(void* b, size_t s, size_t n, SCC_FILE* f);
    int fclose(SCC_FILE* f);
  ]])
end

local F = {}
F.__index = F

local function wide(s)
  local n = ffi.C.MultiByteToWideChar(65001, 0, s, -1, nil, 0)
  local w = ffi.new("uint16_t[?]", n + 1)
  ffi.C.MultiByteToWideChar(65001, 0, s, -1, w, n)
  return w
end

function B.open(path)
  local self = setmetatable({ path = path }, F)
  if isWin then
    local h = ffi.C.CreateFileW(wide((path:gsub("/", "\\"))), 0x80000000, 0x7, nil, 3, 0x08000000, nil)
    if h == ffi.cast("SCC_HANDLE", -1) then return nil, "impossible d'ouvrir " .. path end
    self.h = h
    local sz = ffi.new("int64_t[1]")
    ffi.C.GetFileSizeEx(h, sz)
    self.size = tonumber(sz[0])
  else
    local f = ffi.C.fopen(path, "rb")
    if f == nil then return nil, "impossible d'ouvrir " .. path end
    self.f = f
    ffi.C.fseeko(f, 0, 2)
    self.size = tonumber(ffi.C.ftello(f))
  end
  return self
end

-- Lit len octets à partir de off dans un tampon malloc ; retourne le pointeur (uint8_t*)
function F:read(off, len)
  local buf = ffi.cast("uint8_t*", ffi.C.malloc(math.max(1, len)))
  if buf == nil then error("mémoire insuffisante (" .. len .. " octets)") end
  if isWin then
    local pos = ffi.new("int64_t[1]")
    assert(ffi.C.SetFilePointerEx(self.h, off, pos, 0) ~= 0, "positionnement impossible")
    local done, got = 0, ffi.new("uint32_t[1]")
    while done < len do
      local n = math.min(len - done, 64 * 1024 * 1024)
      if ffi.C.ReadFile(self.h, buf + done, n, got, nil) == 0 or got[0] == 0 then
        ffi.C.free(buf); error("lecture impossible dans " .. self.path)
      end
      done = done + got[0]
    end
  else
    ffi.C.fseeko(self.f, off, 0)
    local got = ffi.C.fread(buf, 1, len, self.f)
    if tonumber(got) ~= len then ffi.C.free(buf); error("lecture incomplète") end
  end
  return buf
end

function F:close()
  if self.h then ffi.C.CloseHandle(self.h); self.h = nil end
  if self.f then ffi.C.fclose(self.f); self.f = nil end
end

function B.free(p) if p ~= nil then ffi.C.free(p) end end
B.malloc = function(n) return ffi.cast("uint8_t*", ffi.C.malloc(n)) end
return B
