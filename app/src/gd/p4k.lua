-- Data.p4k : archive de type ZIP64 de Star Citizen (fichiers compressés en Zstandard, méthode 100).
-- On lit seulement le répertoire central pour trouver quelques fichiers, puis on les extrait.
local ffi = require("ffi")
local B = require("src.gd.bigfile")
local Z = require("src.gd.zstd")
local P = {}

local function u16(p, o) return p[o] + p[o + 1] * 256 end
local function u32(p, o) return p[o] + p[o + 1] * 256 + p[o + 2] * 65536 + p[o + 3] * 16777216 end
local function u64(p, o) return u32(p, o) + u32(p, o + 4) * 4294967296 end

-- wanted : { ["data\\game2.dcb"] = true, ... } (minuscules, barres obliques inverses)
-- Retourne { [nom minuscule] = { lo, csize, usize, method } }
function P.find(path, wanted, log)
  local f, err = B.open(path)
  if not f then error(err, 0) end
  local tailLen = math.min(f.size, 65536)
  local tail = f:read(f.size - tailLen, tailLen)
  local z64
  for i = tailLen - 56, 0, -1 do
    if tail[i] == 0x50 and tail[i + 1] == 0x4b and tail[i + 2] == 6 and tail[i + 3] == 6 then z64 = i; break end
  end
  if not z64 then B.free(tail); f:close(); error("Data.p4k : fin d'archive introuvable", 0) end
  local cdSize, cdOff = u64(tail, z64 + 40), u64(tail, z64 + 48)
  B.free(tail)

  local found, left, lens = {}, 0, {}
  for k in pairs(wanted) do left = left + 1; lens[#k] = true end
  local CH = 32 * 1024 * 1024
  local pos, n = 0, 0
  while pos < cdSize and left > 0 do
    local len = math.min(CH, cdSize - pos)
    local buf = f:read(cdOff + pos, len)
    local p = 0
    while p + 46 <= len do
      if buf[p] ~= 0x50 or buf[p + 1] ~= 0x4b or buf[p + 2] ~= 1 or buf[p + 3] ~= 2 then
        B.free(buf); f:close(); error("Data.p4k : répertoire central illisible", 0)
      end
      local nl, el, cl = u16(buf, p + 28), u16(buf, p + 30), u16(buf, p + 32)
      local total = 46 + nl + el + cl
      if p + total > len then break end           -- entrée coupée : relire à partir d'ici
      n = n + 1
      local name = lens[nl] and ffi.string(buf + p + 46, nl):lower()
      if name and wanted[name] and not found[name] then
        local method = u16(buf, p + 10)
        local csize, usize, lo = u32(buf, p + 20), u32(buf, p + 24), u32(buf, p + 42)
        -- champ supplémentaire ZIP64 (id 1) : tailles et position quand elles dépassent 32 bits
        local e, eEnd = p + 46 + nl, p + 46 + nl + el
        while e + 4 <= eEnd do
          local id, sz = u16(buf, e), u16(buf, e + 2)
          if id == 1 then
            local q = e + 4
            if usize == 0xFFFFFFFF then usize = u64(buf, q); q = q + 8 end
            if csize == 0xFFFFFFFF then csize = u64(buf, q); q = q + 8 end
            if lo == 0xFFFFFFFF then lo = u64(buf, q); q = q + 8 end
          end
          e = e + 4 + sz
        end
        found[name] = { lo = lo, csize = csize, usize = usize, method = method }
        left = left - 1
      end
      p = p + total
    end
    B.free(buf)
    if p == 0 then f:close(); error("Data.p4k : entrée trop grande", 0) end
    pos = pos + p
  end
  if log then log(("Archive du jeu : %d fichiers parcourus"):format(n)) end
  f:close()
  return found
end

-- Extrait un fichier trouvé par P.find : retourne (tampon malloc, taille). À libérer avec B.free.
function P.extract(path, e)
  local f = assert(B.open(path))
  local h = f:read(e.lo, 30)
  local ok = h[0] == 0x50 and h[1] == 0x4b and h[2] == 3 and h[3] == 4
  local nl, el = u16(h, 26), u16(h, 28)
  B.free(h)
  if not ok then f:close(); error("Data.p4k : en-tête de fichier invalide", 0) end
  local data = f:read(e.lo + 30 + nl + el, e.csize)
  f:close()
  if e.method == 0 then return data, e.csize end
  if e.method ~= 100 then B.free(data); error("Data.p4k : compression inconnue (" .. e.method .. ")", 0) end
  local out, n = Z.decompress(data, e.csize, e.usize)
  B.free(data)
  return out, n
end

return P
