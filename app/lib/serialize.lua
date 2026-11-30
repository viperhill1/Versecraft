-- Écrit des tables Lua sous forme de source Lua lisible (et rechargeable)
local S = {}

local function is_ident(k)
  return type(k) == "string" and k:match("^[%a_][%w_]*$") and not ({
    ["and"]=1,["break"]=1,["do"]=1,["else"]=1,["elseif"]=1,["end"]=1,["false"]=1,["for"]=1,
    ["function"]=1,["goto"]=1,["if"]=1,["in"]=1,["local"]=1,["nil"]=1,["not"]=1,["or"]=1,
    ["repeat"]=1,["return"]=1,["then"]=1,["true"]=1,["until"]=1,["while"]=1 })[k]
end

local function num(v)
  if v ~= v or v == math.huge or v == -math.huge then return "0" end
  if v == math.floor(v) and math.abs(v) < 2^53 then return string.format("%d", v) end
  return string.format("%.10g", v)
end

local function str(v)
  return '"' .. v:gsub('[%c"\\]', function(c)
    if c == '"' then return '\\"' elseif c == "\\" then return "\\\\"
    elseif c == "\n" then return "\\n" elseif c == "\r" then return "\\r" elseif c == "\t" then return "\\t"
    else return string.format("\\%03d", c:byte()) end
  end) .. '"'
end

local function val(v, out)
  local t = type(v)
  if t == "number" then out[#out + 1] = num(v)
  elseif t == "string" then out[#out + 1] = str(v)
  elseif t == "boolean" then out[#out + 1] = tostring(v)
  elseif t == "table" then
    out[#out + 1] = "{"
    local n = #v
    for i = 1, n do
      if i > 1 then out[#out + 1] = "," end
      val(v[i], out)
    end
    local keys = {}
    for k in pairs(v) do
      if not (type(k) == "number" and k >= 1 and k <= n and k == math.floor(k)) then keys[#keys + 1] = k end
    end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local first = n == 0
    for _, k in ipairs(keys) do
      if not first then out[#out + 1] = "," end
      first = false
      if is_ident(k) then out[#out + 1] = k .. "="
      elseif type(k) == "number" then out[#out + 1] = "[" .. num(k) .. "]="
      else out[#out + 1] = "[" .. str(tostring(k)) .. "]=" end
      val(v[k], out)
    end
    out[#out + 1] = "}"
  else
    out[#out + 1] = "nil"
  end
end

function S.value(v)
  local out = {}
  val(v, out)
  return table.concat(out)
end

-- Sérialise un module de données : les gros tableaux de premier niveau
-- sont écrits par blocs dans des fonctions séparées (limites de LuaJIT).
function S.module(t, header, chunk)
  chunk = chunk or 150
  local lines = { "-- " .. (header or "Données générées automatiquement"), "local D = {}" }
  local keys = {}
  for k in pairs(t) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do
    local v = t[k]
    local ref = is_ident(k) and ("D." .. k) or ("D[" .. str(k) .. "]")
    if type(v) == "table" and #v > chunk then
      lines[#lines + 1] = ref .. " = {}"
      for i = 1, #v, chunk do
        lines[#lines + 1] = "do local T = " .. ref .. " ; (function()"
        for j = i, math.min(i + chunk - 1, #v) do
          lines[#lines + 1] = "T[" .. j .. "] = " .. S.value(v[j])
        end
        lines[#lines + 1] = "end)() end"
      end
    elseif type(v) == "table" and #v == 0 and next(v) ~= nil then
      local mk = {}
      for kk in pairs(v) do mk[#mk + 1] = kk end
      if #mk > chunk then
        table.sort(mk, function(a, b) return tostring(a) < tostring(b) end)
        lines[#lines + 1] = ref .. " = {}"
        for i = 1, #mk, chunk do
          lines[#lines + 1] = "do local T = " .. ref .. " ; (function()"
          for j = i, math.min(i + chunk - 1, #mk) do
            local kk = mk[j]
            local kref = type(kk) == "number" and ("[" .. num(kk) .. "]") or ("[" .. str(tostring(kk)) .. "]")
            lines[#lines + 1] = "T" .. kref .. " = " .. S.value(v[kk])
          end
          lines[#lines + 1] = "end)() end"
        end
      else
        lines[#lines + 1] = ref .. " = " .. S.value(v)
      end
    else
      lines[#lines + 1] = ref .. " = " .. S.value(v)
    end
  end
  lines[#lines + 1] = "return D"
  return table.concat(lines, "\n") .. "\n"
end

return S
