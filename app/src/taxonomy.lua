local L = require("lib.i18n").L
-- Classement des plans de fabrication en arbre (domaine > catégorie > classe > grade…)
-- Modifiable sans retélécharger : l'arbre est construit au chargement des données.
local X = {}

X.CLASS = {
  Civilian = { "Civil", "civil", 1 }, Military = { "Militaire", "military", 2 },
  Industrial = { "Industriel", "industrial", 3 }, Competition = { "Compétition", "competition", 4 },
  Stealth = { "Furtif", "stealth", 5 },
}
X.GRADE = { "A", "B", "C", "D" }

local WEIGHT = { Light = { "Léger", 1 }, Medium = { "Moyen", 2 }, Heavy = { "Lourd", 3 } }
local ATTACH_SUB = {
  IronSight = { "Optiques", "scope", 1 },
  Barrel = { "Bouche du canon", "muzzle", 2 },
  BottomAttachment = { "Sous le canon", "underbarrel", 3 },
}
local PIECE = {
  Char_Armor_Helmet = { "Casques", "helmet", 1 }, Char_Armor_Torso = { "Torses", "torso", 2 },
  Char_Armor_Arms = { "Bras", "arms", 3 }, Char_Armor_Legs = { "Jambes", "legs", 4 },
  Char_Armor_Backpack = { "Sacs à dos", "backpack", 5 }, Char_Armor_Undersuit = { "Combinaisons", "undersuit", 6 },
}

local COMPONENTS = {
  shield = { "Boucliers", "shield", 2 }, powerplant = { "Générateurs", "power", 3 },
  cooler = { "Refroidisseurs", "cooler", 4 }, quantumdrive = { "Moteurs quantiques", "quantum", 5 },
  radar = { "Radars", "radar", 6 },
}
local SHIP_OTHER = {
  weapons = { "Armes", "shipgun", 1 }, mininglaser = { "Minage", "mining", 7 }, miningmodule = { "Minage", "mining", 7 },
  orepod = { "Minage", "mining", 7 }, salvage = { "Récupération", "salvage", 8 }, tractorbeam = { "Rayons tracteurs", "tractor", 9 },
  refuelling = { "Ravitaillement", "fuel", 10 },
}
local MINING_SUB = { mininglaser = { "Lasers", "laser", 1 }, miningmodule = { "Modules", "module", 2 }, orepod = { "Nacelles", "pod", 3 } }

local FPSKIND = {
  { "Sniper", "Fusils de précision", "sniper", 5 }, { "Shotgun", "Fusils à pompe", "shotgun", 4 },
  { "SMG", "Pistolets-mitrailleurs", "smg", 2 }, { "LMG", "Mitrailleuses", "lmg", 6 }, { "HMG", "Mitrailleuses", "lmg", 6 },
  { "Pistol", "Pistolets", "pistol", 1 }, { "Crossbow", "Arbalètes", "crossbow", 7 },
  { "Launcher", "Lance-roquettes", "launcher", 8 }, { "Railgun", "Lourdes", "launcher", 8 },
  { "Rifle", "Fusils", "rifle", 3 },
}

local function node(id, label, icon, order, extra)
  local n = { id = id, label = label, icon = icon, order = order or 99 }
  if extra then for k, v in pairs(extra) do n[k] = v end end
  return n
end

local function size_node(b)
  local s = b.size
  if not s then return node("size:?", "Taille ?", "size", 99, { big = "S?" }) end
  return node(L("size:") .. s, L("Taille ") .. s, "size", s, { big = L("S") .. s })
end

local function grade_node(b)
  local g = b.grade and X.GRADE[b.grade]
  if not g then return node("grade:?", "Grade ?", "grade", 99, { big = "?" }) end
  return node(L("grade:") .. g, L("Grade ") .. g, "grade", b.grade, { big = g })
end

-- Retourne le chemin (liste de nœuds) d'un plan
function X.path(b)
  local p = {}
  if b.gear == "vehiclegear" then
    p[1] = node("ship", "Vaisseau", "ship", 1)
    local comp = COMPONENTS[b.type]
    if comp then
      p[2] = node(b.type, comp[1], comp[2], comp[3])
      local c = X.CLASS[b.class or ""]
      p[3] = c and node(L("class:") .. b.class, c[1], c[2], c[3]) or node("class:?", "Sans classe", "unknown", 9)
      p[4] = grade_node(b)
    else
      local o = SHIP_OTHER[b.type] or { b.type, "unknown", 50 }
      p[2] = node(o[1], o[1], o[2], o[3])
      if MINING_SUB[b.type] then
        local m = MINING_SUB[b.type]
        p[3] = node(b.type, m[1], m[2], m[3])
        if b.type == "mininglaser" then p[4] = size_node(b) end
      elseif b.type == "weapons" then
        p[3] = size_node(b)
      end
    end
  elseif b.gear == "fpsgear" then
    p[1] = node("fps", "Équipement FPS", "fps", 2)
    if b.type == "armour" then
      p[2] = node("armour", "Armures", "armor", 1)
      local w = WEIGHT[b.sub or ""]
      p[3] = w and node(L("w:") .. b.sub, w[1], "weight" .. w[2], w[2]) or node("w:?", "Autre", "unknown", 9)
      local pc = PIECE[b.attach or ""]
      p[4] = pc and node(b.attach, pc[1], pc[2], pc[3]) or node("piece:?", "Autres pièces", "unknown", 9)
    elseif b.type == "weapons" then
      p[2] = node("fpsweapons", "Armes", "rifle", 2)
      local name = b.itemName or b.name or ""
      local k
      for _, f in ipairs(FPSKIND) do if name:find(f[1], 1, true) then k = f; break end end
      p[3] = k and node(L("kind:") .. k[3], k[2], k[3], k[4]) or node("kind:?", "Autres armes", "unknown", 9)
    elseif b.type == "ammo" then
      p[2] = node("ammo", "Munitions", "ammo", 3)
    elseif b.type == "attachments" then
      -- accessoires d'arme (catégorie du jeu depuis 5.0) : optiques, bouche du canon, sous le canon
      p[2] = node("attachments", "Accessoires d'arme", "scope", 4)
      local sub = ATTACH_SUB[b.sub or ""]
      p[3] = sub and node("att:" .. b.sub, sub[1], sub[2], sub[3]) or node("att:?", "Autres accessoires", "unknown", 9)
    else
      p[2] = node(b.type, b.type, "unknown", 9)
    end
  else
    p[1] = node("mission", "Objets de mission", "mission", 3)
  end
  return p
end

-- Construit l'arbre complet
function X.build(blueprints)
  local root = { id = "root", label = "Crafting", children = {}, map = {}, bps = {}, all = {} }
  for _, b in ipairs(blueprints) do
    local cur = root
    cur.all[#cur.all + 1] = b
    b.path = X.path(b)
    for _, n in ipairs(b.path) do
      local ch = cur.map[n.id]
      if not ch then
        ch = n
        ch.children, ch.map, ch.bps, ch.all, ch.parent = {}, {}, {}, {}, cur
        cur.map[n.id] = ch
        cur.children[#cur.children + 1] = ch
      end
      cur = ch
      cur.all[#cur.all + 1] = b
    end
    cur.bps[#cur.bps + 1] = b
  end
  local function sortrec(n)
    table.sort(n.children, function(a, b)
      if a.order ~= b.order then return a.order < b.order end
      return a.label < b.label
    end)
    for _, c in ipairs(n.children) do sortrec(c) end
  end
  sortrec(root)
  return root
end

return X
