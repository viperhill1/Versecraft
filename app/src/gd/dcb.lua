-- Lecteur du DataCore de Star Citizen (Data\Game2.dcb, version 8) : la base de données du jeu.
-- Structure : définitions (structures, propriétés, énumérations), enregistrements nommés,
-- tableaux de valeurs, textes, puis les instances de chaque structure, à la suite.
local ffi = require("ffi")
local D = {}
D.__index = D

local T_BOOL, T_I8, T_I16, T_I32, T_I64, T_U8, T_U16, T_U32, T_U64 = 1, 2, 3, 4, 5, 6, 7, 8, 9
local T_STR, T_F32, T_F64, T_LOC, T_GUID, T_ENUM, T_CLASS = 0xA, 0xB, 0xC, 0xD, 0xE, 0xF, 0x10
local T_STRONG, T_WEAK, T_REF = 0x110, 0x210, 0x310
local NONE = 0xFFFFFFFF

local SIZE = { [T_BOOL] = 1, [T_I8] = 1, [T_I16] = 2, [T_I32] = 4, [T_I64] = 8, [T_U8] = 1, [T_U16] = 2,
  [T_U32] = 4, [T_U64] = 8, [T_F32] = 4, [T_F64] = 8, [T_STR] = 4, [T_LOC] = 4, [T_ENUM] = 4, [T_GUID] = 16,
  [T_STRONG] = 8, [T_WEAK] = 8, [T_REF] = 20 }
local ARR = { [T_BOOL] = "bool", [T_I8] = "i8", [T_I16] = "i16", [T_I32] = "i32", [T_I64] = "i64", [T_U8] = "u8",
  [T_U16] = "u16", [T_U32] = "u32", [T_U64] = "u64", [T_F32] = "f32", [T_F64] = "f64", [T_GUID] = "guid",
  [T_STR] = "str", [T_LOC] = "loc", [T_ENUM] = "enum", [T_STRONG] = "strong", [T_WEAK] = "weak", [T_REF] = "ref" }

-- p : uint8_t* sur tout le fichier décompressé (gardé vivant par l'appelant), len : taille
function D.new(p, len)
  local self = setmetatable({ p = p, len = len }, D)
  local u32p = ffi.cast("uint32_t*", p)
  assert(u32p[1] == 8, "DataCore : version " .. tostring(u32p[1]) .. " non prise en charge")
  local h = {}
  for i = 0, 29 do h[i] = tonumber(u32p[i]) end
  self.nStruct, self.nProp, self.nEnum, self.nMap, self.nRec = h[4], h[5], h[6], h[7], h[8]
  local names = { "bool", "i8", "i16", "i32", "i64", "u8", "u16", "u32", "u64", "f32", "f64", "guid", "str", "loc",
    "enum", "strong", "weak", "ref", "enumopt" }
  local cnt = {}
  for i, k in ipairs(names) do cnt[k] = h[8 + i] end
  local textLen, blobLen = h[28], h[29]
  local o = 120
  self.structs = {}
  for i = 0, self.nStruct - 1 do
    local q = ffi.cast("uint32_t*", p + o)
    local q16 = ffi.cast("uint16_t*", p + o + 8)
    self.structs[i] = { name = tonumber(q[0]), parent = tonumber(q[1]), ac = tonumber(q16[0]), fa = tonumber(q16[1]) }
    o = o + 16
  end
  self.props = {}
  for i = 0, self.nProp - 1 do
    local q = ffi.cast("uint16_t*", p + o + 4)
    self.props[i] = { name = tonumber(ffi.cast("uint32_t*", p + o)[0]), si = tonumber(q[0]), dt = tonumber(q[1]), ct = tonumber(q[2]) }
    o = o + 12
  end
  o = o + 8 * self.nEnum
  self.maps = {}
  for i = 0, self.nMap - 1 do
    local q = ffi.cast("uint32_t*", p + o)
    self.maps[i] = { count = tonumber(q[0]), si = tonumber(q[1]) }
    o = o + 8
  end
  self.recs = {}
  for i = 0, self.nRec - 1 do
    local q = ffi.cast("uint32_t*", p + o)
    local q16 = ffi.cast("uint16_t*", p + o + 32)
    self.recs[i] = { name = tonumber(q[0]), file = tonumber(q[1]), si = tonumber(q[3]), goff = o + 16, inst = tonumber(q16[0]) }
    o = o + 36
  end
  local order = { { "i8", 1 }, { "i16", 2 }, { "i32", 4 }, { "i64", 8 }, { "u8", 1 }, { "u16", 2 }, { "u32", 4 },
    { "u64", 8 }, { "bool", 1 }, { "f32", 4 }, { "f64", 8 }, { "guid", 16 }, { "str", 4 }, { "loc", 4 }, { "enum", 4 },
    { "strong", 8 }, { "weak", 8 }, { "ref", 20 }, { "enumopt", 4 } }
  self.arr = {}
  for _, e in ipairs(order) do
    self.arr[e[1]] = { off = o, sz = e[2] }
    o = o + e[2] * cnt[e[1]]
  end
  self.textOff = o; o = o + textLen
  self.blobOff = o; o = o + blobLen
  self.strCache, self.blobCache = {}, {}
  self.sname, self.pname = {}, {}
  for i = 0, self.nStruct - 1 do self.sname[i] = self:blob(self.structs[i].name) end
  for i = 0, self.nProp - 1 do self.pname[i] = self:blob(self.props[i].name) end
  self.propsOf, self.sizes = {}, {}
  for i = 0, self.nStruct - 1 do self.sizes[i] = self:struct_size(i) end
  self.instOff = {}
  for i = 0, self.nMap - 1 do
    local m = self.maps[i]
    self.instOff[m.si] = o
    o = o + m.count * self.sizes[m.si]
  end
  assert(o == len, ("DataCore : taille inattendue (%d au lieu de %d)"):format(o, len))
  -- index des enregistrements
  self.recByName, self.recByGuid = {}, {}
  for i = 0, self.nRec - 1 do
    local r = self.recs[i]
    r.rname = self:blob(r.name)
    r.guid = self:guid(r.goff)
    self.recByName[r.rname] = r
    self.recByGuid[r.guid] = r
  end
  return self
end

function D:cstr(off)
  return ffi.string(self.p + off)
end

function D:blob(off)
  local s = self.blobCache[off]
  if not s then s = ffi.string(self.p + self.blobOff + off); self.blobCache[off] = s end
  return s
end

function D:text(off)
  local s = self.strCache[off]
  if not s then s = ffi.string(self.p + self.textOff + off); self.strCache[off] = s end
  return s
end

-- GUID au format de CIG : u16 c, u16 b, u32 a, puis 8 octets à l'envers
function D:guid(o)
  local p = self.p
  local c = p[o] + p[o + 1] * 256
  local b = p[o + 2] + p[o + 3] * 256
  local a = p[o + 4] + p[o + 5] * 256 + p[o + 6] * 65536 + p[o + 7] * 16777216
  return ("%08x-%04x-%04x-%02x%02x-%02x%02x%02x%02x%02x%02x"):format(a, b, c,
    p[o + 15], p[o + 14], p[o + 13], p[o + 12], p[o + 11], p[o + 10], p[o + 9], p[o + 8])
end

function D:all_props(si)
  local c = self.propsOf[si]
  if c then return c end
  local s = self.structs[si]
  local out = {}
  if s.parent ~= NONE then for _, x in ipairs(self:all_props(s.parent)) do out[#out + 1] = x end end
  for i = s.fa, s.fa + s.ac - 1 do out[#out + 1] = i end
  self.propsOf[si] = out
  return out
end

function D:struct_size(si)
  if self.sizes[si] then return self.sizes[si] end
  local n = 0
  for _, pi in ipairs(self:all_props(si)) do
    local pr = self.props[pi]
    if pr.ct ~= 0 then n = n + 8
    elseif pr.dt == T_CLASS then n = n + self:struct_size(pr.si)
    else n = n + assert(SIZE[pr.dt], "type inconnu " .. pr.dt) end
  end
  self.sizes[si] = n
  return n
end

local function u32(p, o) return ffi.cast("uint32_t*", p + o)[0] end

-- Valeur scalaire de type dt à l'adresse o (hors pointeurs / classes)
function D:scalar(dt, o)
  local p = self.p
  if dt == T_BOOL then return p[o] ~= 0
  elseif dt == T_I8 then return tonumber(ffi.cast("int8_t*", p + o)[0])
  elseif dt == T_I16 then return tonumber(ffi.cast("int16_t*", p + o)[0])
  elseif dt == T_I32 then return tonumber(ffi.cast("int32_t*", p + o)[0])
  elseif dt == T_I64 then return tonumber(ffi.cast("int64_t*", p + o)[0])
  elseif dt == T_U8 then return p[o]
  elseif dt == T_U16 then return tonumber(ffi.cast("uint16_t*", p + o)[0])
  elseif dt == T_U32 then return tonumber(u32(p, o))
  elseif dt == T_U64 then return tonumber(ffi.cast("uint64_t*", p + o)[0])
  elseif dt == T_F32 then return tonumber(ffi.cast("float*", p + o)[0])
  elseif dt == T_F64 then return tonumber(ffi.cast("double*", p + o)[0])
  elseif dt == T_STR or dt == T_LOC or dt == T_ENUM then return self:text(tonumber(u32(p, o)))
  elseif dt == T_GUID then return self:guid(o)
  end
end

-- Référence vers un enregistrement -> { _record, _file } (nil si vide ou introuvable)
function D:refval(o)
  local g = self:guid(o + 4)
  if g == "00000000-0000-0000-0000-000000000000" then return nil end
  local r = self.recByGuid[g]
  if not r then return { _dangling = g } end
  return { _record = r.rname, _file = self:text(r.file) }
end

-- Lit l'instance idx de la structure si. budget = nombre de niveaux de pointeurs à suivre.
function D:inst(si, idx, budget)
  if budget < 0 then return false end
  return self:read(si, self.instOff[si] + idx * self.sizes[si], budget)
end

function D:read(si, o, budget)
  local p = self.p
  local d = { _type = self.sname[si] }
  for _, pi in ipairs(self:all_props(si)) do
    local pr = self.props[pi]
    local name, dt = self.pname[pi], pr.dt
    if pr.ct ~= 0 then
      local cnt, first = tonumber(u32(p, o)), tonumber(u32(p, o + 4))
      o = o + 8
      local list = {}
      if dt == T_CLASS then
        for j = 0, cnt - 1 do list[j + 1] = self:inst(pr.si, first + j, budget - 1) end
      else
        local a = self.arr[ARR[dt]]
        for j = 0, cnt - 1 do
          local q = a.off + a.sz * (first + j)
          if dt == T_STRONG or dt == T_WEAK then
            local s2, i2 = tonumber(u32(p, q)), tonumber(u32(p, q + 4))
            list[j + 1] = (s2 ~= NONE) and self:inst(s2, i2, budget - 1) or false
          elseif dt == T_REF then
            list[j + 1] = self:refval(q) or false
          else
            list[j + 1] = self:scalar(dt, q)
          end
        end
      end
      d[name] = list
    elseif dt == T_CLASS then
      d[name] = self:read(pr.si, o, budget)
      o = o + self.sizes[pr.si]
    elseif dt == T_STRONG or dt == T_WEAK then
      local s2, i2 = tonumber(u32(p, o)), tonumber(u32(p, o + 4))
      if s2 ~= NONE then d[name] = self:inst(s2, i2, budget - 1) end
      o = o + 8
    elseif dt == T_REF then
      d[name] = self:refval(o)
      o = o + 20
    else
      d[name] = self:scalar(dt, o)
      o = o + SIZE[dt]
    end
  end
  return d
end

-- Enregistrement complet (r = entrée de recs / recByName), pointeurs suivis sur `depth` niveaux
function D:record(r, depth)
  local d = self:inst(r.si, r.inst, depth + 1)
  d._record, d._file, d._guid = r.rname, self:text(r.file), r.guid
  return d
end

function D:of_type(name)
  local out = {}
  for i = 0, self.nRec - 1 do
    local r = self.recs[i]
    if self.sname[r.si] == name then out[#out + 1] = r end
  end
  return out
end

return D
