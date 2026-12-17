--- Turn a map drawn with characters into the lists the game loads.
--
-- A drawn map is a Lua file in `maps/` like this:
--
--     return {
--       name = "borgo",
--       fondo = "prato",              -- ground put under trees, people, ...
--       legenda = {
--         ["."] = "prato",
--         ["#"] = "acciottolato",
--         ["T"] = "quercia",          -- big objects fill their whole shape
--         ["A"] = {casa = {tetto = "rosso", muro = "crema"}},
--         ["1"] = {porta = "porta_crema", dest = "spawn", arrivo = "piazza"},
--         ["p"] = {"acciottolato", punto = "piazza"},
--       },
--       disegno = {
--         "..TT..AAAA",
--         "..TT..AAAA",
--         "......A1AA",
--         "####p#####",
--       },
--     }
--
-- Every character is one tile; a space is the void outside the map. The names
-- come from `img/names.json` (written by tools/make_tiles.py); a five digit
-- code works too. The map can have any size.
--
-- What a legend entry can be:
-- * `"name"`: that tile;
-- * `{"ground", "name"}`: that tile over a ground different from `fondo`;
-- * `{casa = {tetto = , muro = }}`: a rectangle of this symbol becomes a
--   house, roof above and a row of facade below. Door symbols may replace
--   the house symbol anywhere but in its top row;
-- * `{porta = "name", dest = "map", arrivo = "point"}`: a door that leads to
--   the point of that name in another map (or `dest_x`, `dest_y`);
-- * `{"ground", punto = "name"}`: a named point, where doors arrive;
-- * `{muro = "scuola"}`: a wall that picks by itself its piece (corner,
--   side, top...) looking at the walls around it; with `finestra = true`
--   the piece has a window. The sets of pieces are in WALLS below;
-- * `{tile = "targa", testi = {{"Aula 1A"}, {"Bagni", "Secondo rigo"}}}`:
--   one symbol for many cartels; each one, in reading order (left to right,
--   then top to bottom), takes the next list of lines: the first is its
--   title;
-- * `{nemico = {code = , life = , damage = , ...}}`: an enemy;
-- * any other field (`text`, `nickname`, `allow_x`, `datasheet`, ...) is
--   passed to the sprite as it is.
-- @module blueprint

local json = require("json")

local KIND = {
  ["0"] = "wall", ["1"] = "floor", ["2"] = "decor", ["3"] = "door", ["4"] = "torch",
  ["5"] = "cartel", ["6"] = "npc", ["7"] = "water", ["8"] = "lever", ["9"] = "chest"
}

-- kinds that cover the whole tile: nothing is put under them
local OPAQUE = {wall = true, floor = true, water = true}

-- the facade of each kind of house: plain piece, piece with a window
local FACADES = {
  crema = {"intonaco_crema", "intonaco_crema_finestra"},
  rosa = {"intonaco_rosa", "intonaco_rosa_finestra"},
  giallo = {"intonaco_giallo", "intonaco_giallo_finestra"},
  graticcio = {"graticcio", "graticcio_finestra"},
  pietra = {"pietra", "pietra_finestra_gotica"}
}

-- sets of pieces for the walls drawn with `muro`: the stone walls of the
-- old maps of the Marie Curie school
local WALLS = {
  scuola = {
    alto = "00013", basso = "00014", sinistra = "00009", destra = "00010",
    alto_sx = "00011", alto_dx = "00012", basso_sx = "00015", basso_dx = "00016",
    finestra = {
      alto = "scuola_finestra_alto", basso = "scuola_finestra_basso",
      sinistra = "scuola_finestra_sinistra", destra = "scuola_finestra_destra"
    }
  }
}

-- words of a legend entry that are orders for this module, not sprite data
local RESERVED = {
  tile = true, sotto = true, casa = true, porta = true, punto = true, nemico = true,
  muro = true, finestra = true, testi = true
}

local names

local function load_names()
  local text = ""
  for line in io.lines("src/img/names.json") do text = text .. line end
  return json.decode(text)
end

--- Expand a drawn map.
-- @param level table The table returned by the map file.
-- @return table The same table, with `properties`, `points`, `width` and
-- `height` filled in.
local function expand(level)
  names = names or load_names()

  local rows = level.disegno
  local height = #rows
  local width = 0
  for _,row in ipairs(rows) do width = math.max(width, #row) end

  local properties = {
    wall = {}, floor = {}, door = {}, npc = {}, decor = {}, torch = {},
    cartel = {}, water = {}, lever = {}, chest = {}, enemy = {}
  }
  local points = {}
  local read = {} -- how many texts of `testi` each symbol has used
  local used = {} -- cells already drawn by a big object or a house

  local function fail(message, x, y)
    local where = (x and (", riga " .. (y + 1) .. " colonna " .. (x + 1))) or ""
    error("Mappa '" .. tostring(level.name) .. "'" .. where .. ": " .. message, 0)
  end

  local function symbol(x, y)
    local row = rows[y + 1]
    if not row or x < 0 or x >= #row then return " " end
    return row:sub(x + 1, x + 1)
  end

  local function code_of(name, x, y)
    local code = names[name] or (tostring(name):match("^%d%d%d%d%d$") and name)
    if not code then fail("non esiste una tile chiamata '" .. tostring(name) .. "'", x, y) end
    return code
  end

  --- Put one tile on the map.
  local function place(name, x, y, extra)
    local code = code_of(name, x, y)
    local kind = KIND[code:sub(1, 1)]
    local item = {code = code, coord_x = x, coord_y = y}
    for key,value in pairs(extra or {}) do
      if not RESERVED[key] and type(key) == "string" then item[key] = value end
    end
    table.insert(properties[kind], item)
    return kind
  end

  --- Size in tiles of an object: big ones are named name_column_row.
  local function size(name)
    if names[name] or not names[name .. "_0_0"] then return 1, 1 end
    local w, h = 1, 1
    while names[name .. "_" .. w .. "_0"] do w = w + 1 end
    while names[name .. "_0_" .. h] do h = h + 1 end
    return w, h
  end

  local function ground(entry, x, y)
    local name = entry.sotto or level.fondo
    if name then place(name, x, y) end
  end

  local legend = {}
  for char,entry in pairs(level.legenda) do
    if #char ~= 1 then fail("i simboli della legenda sono di un solo carattere semplice: '" .. char .. "'") end
    if type(entry) == "string" then
      entry = {tile = entry}
    elseif entry[2] then
      entry.sotto, entry.tile = entry[1], entry[2]
    elseif entry[1] then
      entry.tile = entry[1]
    end
    legend[char] = entry
  end

  local function entry_at(x, y)
    local char = symbol(x, y)
    if char == " " then return nil end
    local entry = legend[char]
    if not entry then fail("il simbolo '" .. char .. "' non e' nella legenda", x, y) end
    return entry, char
  end

  --- Tell whether a cell holds a wall (or a door, or a tile drawn on walls).
  local function walled(x, y)
    local char = symbol(x, y)
    local entry = legend[char]
    if char == " " or not entry then return false end
    if entry.muro or entry.porta then return true end
    if entry.tile then
      local name = entry.tile
      local code = names[name] or names[name .. "_0_0"] or (tostring(name):match("^%d%d%d%d%d$") and name)
      -- the plaques with the names of the rooms hang on the walls
      return code ~= nil and (code:sub(1, 1) == "0" or tostring(name):match("^targa") ~= nil)
    end
    return false
  end

  --- The piece of a `muro` wall that fits among its neighbours.
  local function wall_piece(entry, x, y)
    local set = WALLS[entry.muro]
    if not set then fail("muro sconosciuto: '" .. tostring(entry.muro) .. "'", x, y) end
    local left, right = walled(x - 1, y), walled(x + 1, y)
    local up, down = walled(x, y - 1), walled(x, y + 1)
    local piece
    if (left or right) and (up or down) and not (left and right) and not (up and down) then
      piece = (down and "alto_" or "basso_") .. (right and "sx" or "dx")
    elseif left or right or not (up or down) then
      -- a wall with nothing above is the top edge of the building
      piece = (symbol(x, y - 1) == " ") and "alto" or "basso"
    else
      -- a side wall; the walls inside the building look like the right side
      piece = (symbol(x - 1, y) == " ") and "sinistra" or "destra"
    end
    if entry.finestra and set.finestra[piece] then return set.finestra[piece] end
    return set[piece]
  end

  --- Draw the house whose top left corner is at (x, y).
  local function house(char, entry, x, y)
    local w = 0
    while symbol(x + w, y) == char do w = w + 1 end
    -- the rows below belong to the house while they hold only it and doors
    local h = 1
    while true do
      local whole = true
      for i = 0, w - 1 do
        local below = symbol(x + i, y + h)
        if below ~= char and not (legend[below] and legend[below].porta) then whole = false end
      end
      if not whole then break end
      h = h + 1
    end
    if h < 2 then fail("una casa e' alta almeno due caselle: tetto e facciata", x, y) end

    local roof = "tetto_" .. (entry.casa.tetto or "rosso") .. "_"
    local facade = FACADES[entry.casa.muro or "crema"]
    if not facade then fail("muro sconosciuto: '" .. tostring(entry.casa.muro) .. "'", x, y) end

    for j = 0, h - 1 do
      for i = 0, w - 1 do
        if symbol(x + i, y + j) == char then
          used[(y + j) * 10000 + x + i] = true
          if j == h - 1 then
            -- windows at the two ends and on every other piece
            place(facade[(i % 2 == 0) and 2 or 1], x + i, y + j)
          else
            local row = (j == h - 2) and "basso" or (j == 0 and "alto" or "centro")
            local side = ""
            if w > 1 and i == 0 then side = "_sx" elseif w > 1 and i == w - 1 then side = "_dx" end
            place(roof .. row .. side, x + i, y + j)
          end
        end
      end
    end
  end

  --- Draw an object of more than one tile whose top left corner is at (x, y).
  local function big(char, entry, x, y, w, h)
    for j = 0, h - 1 do
      for i = 0, w - 1 do
        if symbol(x + i, y + j) ~= char or used[(y + j) * 10000 + x + i] then
          fail("'" .. entry.tile .. "' occupa " .. w .. "x" .. h .. " caselle: riempile tutte con '" .. char .. "'", x, y)
        end
        used[(y + j) * 10000 + x + i] = true
        ground(entry, x + i, y + j)
        place(entry.tile .. "_" .. i .. "_" .. j, x + i, y + j, entry)
      end
    end
  end

  for y = 0, height - 1 do
    for x = 0, width - 1 do
      local entry, char = entry_at(x, y)
      if entry and not used[y * 10000 + x] then
        if entry.punto then points[entry.punto] = {x = x, y = y} end

        if entry.casa then
          house(char, entry, x, y)
        elseif entry.porta then
          place(entry.porta, x, y, entry)
        elseif entry.muro then
          place(wall_piece(entry, x, y), x, y, entry)
        elseif entry.nemico then
          ground(entry, x, y)
          local enemy = {coord_x = x, coord_y = y}
          for key,value in pairs(entry.nemico) do enemy[key] = value end
          table.insert(properties.enemy, enemy)
        elseif entry.tile then
          local w, h = size(entry.tile)
          if w > 1 or h > 1 then
            big(char, entry, x, y, w, h)
          else
            local kind = KIND[code_of(entry.tile, x, y):sub(1, 1)]
            if not OPAQUE[kind] then ground(entry, x, y) end
            local extra = entry
            if entry.testi then
              read[char] = (read[char] or 0) + 1
              local lines = entry.testi[read[char]]
              if not lines then fail("il simbolo '" .. char .. "' ha piu' caselle che `testi`", x, y) end
              extra = {title = lines[1], text = lines}
            end
            place(entry.tile, x, y, extra)
          end
        else
          fail("la voce '" .. char .. "' della legenda non dice cosa disegnare", x, y)
        end
      end
    end
  end

  for char,entry in pairs(legend) do
    if entry.testi and (read[char] or 0) < #entry.testi then
      fail("il simbolo '" .. char .. "' ha meno caselle che `testi`")
    end
  end

  level.properties = properties
  level.points = points
  level.width, level.height = width, height
  return level
end

return {expand = expand}
