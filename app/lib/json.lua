-- Décodeur JSON minimal (Lua 5.1 / LuaJIT / 5.4)
-- null -> nil ; les tableaux gardent leurs index (trous possibles)
local json = {}

local byte, sub, find, char = string.byte, string.sub, string.find, string.char
local tonumber, concat = tonumber, table.concat

local function utf8char(cp)
  if cp < 0x80 then return char(cp)
  elseif cp < 0x800 then return char(0xC0 + math.floor(cp / 64), 0x80 + cp % 64)
  elseif cp < 0x10000 then
    return char(0xE0 + math.floor(cp / 4096), 0x80 + math.floor(cp / 64) % 64, 0x80 + cp % 64)
  else
    return char(0xF0 + math.floor(cp / 262144), 0x80 + math.floor(cp / 4096) % 64,
      0x80 + math.floor(cp / 64) % 64, 0x80 + cp % 64)
  end
end

local escapes = { ['"'] = '"', ['\\'] = '\\', ['/'] = '/', b = '\b', f = '\f', n = '\n', r = '\r', t = '\t' }

local str, pos

local function err(msg) error(("JSON: %s à la position %d"):format(msg, pos), 0) end

local function skip()
  pos = find(str, "[^ \t\r\n]", pos) or #str + 1
end

local parse

local function parse_string()
  pos = pos + 1
  local buf, n = {}, 0
  while true do
    local s, e = find(str, '["\\]', pos)
    if not s then err("chaîne non terminée") end
    if s > pos then n = n + 1; buf[n] = sub(str, pos, s - 1) end
    if byte(str, s) == 34 then pos = e + 1; break end
    local c = sub(str, s + 1, s + 1)
    if c == "u" then
      local cp = tonumber(sub(str, s + 2, s + 5), 16) or err("\\u invalide")
      pos = s + 6
      if cp >= 0xD800 and cp <= 0xDBFF and sub(str, pos, pos + 1) == "\\u" then
        local lo = tonumber(sub(str, pos + 2, pos + 5), 16)
        if lo and lo >= 0xDC00 and lo <= 0xDFFF then
          cp = 0x10000 + (cp - 0xD800) * 1024 + (lo - 0xDC00)
          pos = pos + 6
        end
      end
      n = n + 1; buf[n] = utf8char(cp)
    else
      n = n + 1; buf[n] = escapes[c] or err("échappement invalide")
      pos = s + 2
    end
  end
  return concat(buf)
end

local function parse_number()
  local s, e = find(str, "^-?%d+%.?%d*[eE]?[-+]?%d*", pos)
  if not s then err("nombre invalide") end
  local v = tonumber(sub(str, s, e)) or err("nombre invalide")
  pos = e + 1
  return v
end

local function parse_array()
  pos = pos + 1
  local arr, n = {}, 0
  skip()
  if byte(str, pos) == 93 then pos = pos + 1; return arr end
  while true do
    n = n + 1
    arr[n] = parse()
    skip()
    local c = byte(str, pos)
    pos = pos + 1
    if c == 93 then return arr end
    if c ~= 44 then err("',' ou ']' attendu") end
  end
end

local function parse_object()
  pos = pos + 1
  local obj = {}
  skip()
  if byte(str, pos) == 125 then pos = pos + 1; return obj end
  while true do
    skip()
    if byte(str, pos) ~= 34 then err("clé attendue") end
    local k = parse_string()
    skip()
    if byte(str, pos) ~= 58 then err("':' attendu") end
    pos = pos + 1
    obj[k] = parse()
    skip()
    local c = byte(str, pos)
    pos = pos + 1
    if c == 125 then return obj end
    if c ~= 44 then err("',' ou '}' attendu") end
  end
end

parse = function()
  skip()
  local c = byte(str, pos)
  if c == 123 then return parse_object()
  elseif c == 91 then return parse_array()
  elseif c == 34 then return parse_string()
  elseif c == 116 and sub(str, pos, pos + 3) == "true" then pos = pos + 4; return true
  elseif c == 102 and sub(str, pos, pos + 4) == "false" then pos = pos + 5; return false
  elseif c == 110 and sub(str, pos, pos + 3) == "null" then pos = pos + 4; return nil
  else return parse_number() end
end

function json.decode(s)
  str, pos = s, 1
  local v = parse()
  str = nil
  return v
end

return json
