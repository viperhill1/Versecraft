-- Lecture des journaux du jeu (Game.log + logbackups) dans un fil séparé :
-- l'interface reste fluide et la mémoire reste basse même avec des Go de journaux.
-- On lit chaque fichier par morceaux de 4 Mo et on ne renvoie que les lignes « Added notification ».
-- Messages envoyés : "F\t<i>\t<n>\t<octets>" fichier lu, "E\t<chemin>" illisible, "L\t<ligne>", "D" fini.
local paths, out = ...
local NEEDLE = "Added notification"
local CHUNK = 4 * 1024 * 1024

local function line_at(s, pos)
  local a = pos
  while a > 1 and s:byte(a - 1) ~= 10 do a = a - 1 end
  local b = s:find("\n", pos, true) or (#s + 1)
  return s:sub(a, b - 1), b
end

for i, p in ipairs(paths) do
  local f = io.open(p, "rb")
  if not f then
    out:push("E\t" .. p)
  else
    local size, tail = 0, ""
    while true do
      local chunk = f:read(CHUNK)
      if not chunk then break end
      size = size + #chunk
      local s = tail .. chunk
      -- garder la dernière ligne incomplète pour le morceau suivant
      local cut = #s
      while cut > 0 and s:byte(cut) ~= 10 do cut = cut - 1 end
      if cut == 0 and #s < 64 * 1024 then
        tail = s
      else
        if cut == 0 then cut = #s end
        local body = s:sub(1, cut)
        tail = s:sub(cut + 1)
        local init = 1
        while true do
          local pos = body:find(NEEDLE, init, true)
          if not pos then break end
          local line, nexti = line_at(body, pos)
          out:push("L\t" .. line:gsub("\r$", ""))
          init = nexti
        end
      end
    end
    if tail:find(NEEDLE, 1, true) then out:push("L\t" .. tail:gsub("\r$", "")) end
    f:close()
    out:push(("F\t%d\t%d\t%d"):format(i, #paths, size))
  end
  collectgarbage()
end
out:push("D")
