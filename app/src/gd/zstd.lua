-- Décompression Zstandard (format des fichiers dans Data.p4k) via la bibliothèque libre libzstd.
local ffi = require("ffi")
local B = require("src.gd.bigfile")
local Z = {}

pcall(ffi.cdef, [[
  size_t ZSTD_decompress(void* dst, size_t dstCap, const void* src, size_t srcSize);
  unsigned ZSTD_isError(size_t code);
  const char* ZSTD_getErrorName(size_t code);
]])

local lib
-- libPath : chemin complet de libzstd.dll (dans app/bin) ; sous Linux, la bibliothèque du système
function Z.load(libPath)
  if lib then return lib end
  local ok, l = pcall(ffi.load, libPath or "zstd")
  if not ok and ffi.os ~= "Windows" then ok, l = pcall(ffi.load, "libzstd.so.1") end
  if not ok then error("libzstd introuvable (" .. tostring(libPath) .. ") : " .. tostring(l), 0) end
  lib = l
  return lib
end

-- src : uint8_t* de srcLen octets ; usize : taille décompressée connue. Retourne un tampon malloc.
function Z.decompress(src, srcLen, usize)
  local dst = B.malloc(usize)
  if dst == nil then error("mémoire insuffisante pour décompresser (" .. usize .. " octets)", 0) end
  local r = lib.ZSTD_decompress(dst, usize, src, srcLen)
  if lib.ZSTD_isError(r) ~= 0 then
    B.free(dst)
    error("décompression : " .. ffi.string(lib.ZSTD_getErrorName(r)), 0)
  end
  return dst, tonumber(r)
end

return Z
