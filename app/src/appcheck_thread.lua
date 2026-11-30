-- Thread : lit la dernière Release GitHub (sans fenêtre console) et renvoie { tag, url }
require("love.filesystem")
local api, dest, root = ...
if root and root ~= "" then love.filesystem.setRequirePath(root .. "?.lua;" .. root .. "?/init.lua") end
local out = love.thread.getChannel("appcheck")
local ok, res = pcall(function()
  local s
  if package.config:sub(1, 1) == "\\" then
    local ffi = require("ffi")
    pcall(ffi.cdef, [[
      long URLDownloadToFileW(void *caller, const uint16_t *url, const uint16_t *file, unsigned long reserved, void *cb);
      int MultiByteToWideChar(unsigned int cp, unsigned long flags, const char *s, int n, uint16_t *w, int wn);
      int DeleteUrlCacheEntryW(const uint16_t *url);
    ]])
    local function W(t)
      local n = ffi.C.MultiByteToWideChar(65001, 0, t, -1, nil, 0)
      local b = ffi.new("uint16_t[?]", n)
      ffi.C.MultiByteToWideChar(65001, 0, t, -1, b, n)
      return b
    end
    -- jamais la réponse en cache d'Internet Explorer : on veut la vraie dernière version
    pcall(function() ffi.load("wininet").DeleteUrlCacheEntryW(W(api)) end)
    local hr = ffi.load("urlmon").URLDownloadToFileW(nil, W(api), W((dest:gsub("/", "\\"))), 0, nil)
    if hr ~= 0 then error(("téléchargement impossible (code 0x%08X)"):format(tonumber(hr) % 4294967296), 0) end
  else
    local r = os.execute('curl -sSL --fail -A SC-Companion -o "' .. dest .. '" "' .. api .. '"')
    if r ~= true and r ~= 0 then error("téléchargement impossible") end
  end
  local f = io.open(dest, "rb"); s = f and f:read("*a"); if f then f:close() end
  if not s or #s == 0 then error("réponse vide de GitHub", 0) end
  local j = require("lib.json").decode(s or "")
  if type(j) ~= "table" or type(j.tag_name) ~= "string" then error("réponse inattendue de GitHub", 0) end
  return { tag = j.tag_name, url = j.html_url }
end)
out:push(ok and res or { err = tostring(res) })
