
Wall = require("sprites/wall")
Npc = require("sprites/npc")
Group = require("group")
Door = require("sprites/door")
Floor = require("sprites/floor")
Decor = require("sprites/decor")
Torch = require("sprites/torch")
Cartel = require("sprites/cartel")
Water = require("sprites/water")
Lever = require("sprites/lever")
Chest = require("sprites/chest")
local Enemy = require("sprites/enemy")
local Save = require("save")
local Blueprint = require("blueprint")

function Maps(boss)
  local grill = boss.grill
  local boss = boss
  local maps = {}

  function maps.change_map(door_prop)
    -- a door that leads nowhere yet (the houses of a drawn map)
    if door_prop.dest == nil then
      boss.chat.write("Porta chiusa", {"Bussi, ma non risponde nessuno."})
      boss.chat.show()
      return
    end
    maps.ensure(door_prop.dest)
    -- a door towards a missing or empty map would trap the player in the dark
    if not maps.playable(door_prop.dest) then
      boss.chat.write("Passaggio bloccato", {"Una frana blocca il passaggio.", "Da qui non si passa."})
      boss.chat.show()
      return
    end
    -- a map of the story can stay closed until something has happened
    local lock = maps[door_prop.dest].lock
    if lock and not boss.no_save and not boss.player.inventory.quest_list.is_completed(lock.dopo) then
      boss.chat.say(lock.titolo or "Passaggio chiuso", lock.testo)
      return
    end
    local new_map = door_prop.dest ~= boss.name_map
    -- drawn maps name the place where a door leads instead of counting tiles
    local x, y = door_prop.dest_x, door_prop.dest_y
    if door_prop.arrivo then
      local point = maps[door_prop.dest].points[door_prop.arrivo]
      if not point then
        error("La mappa '" .. door_prop.dest .. "' non ha un punto chiamato '" .. door_prop.arrivo .. "'", 0)
      end
      x, y = point.x, point.y
    end
    boss.player.reset_coord(x, y)
    maps.use(door_prop.dest)
    if boss.camera then boss.camera.snap() end
    if new_map then
      -- entering a map: its enemies are back and the game is saved,
      -- so dying only costs the progress made since the last door
      boss.group.respawn()
      if not boss.no_save then Save(boss) end
    end
  end

  -- A map can be entered only if it exists and has at least one floor tile.
  function maps.playable(name)
    local group = maps[name]
    return type(group) == "table" and #group.drawable > 0
  end

  function maps.use(dest)
    love.window.setTitle("The world of Arcadia")
    boss.group = maps[dest]
    boss.name_map = dest
    if boss.effects then boss.effects.clear() end
    if boss.camera then boss.camera.snap() end
    boss.audio.change_map(dest)
  end


  local function exists(name)
    return love.filesystem.getInfo("maps/" .. name .. ".lua") ~= nil
  end

  function load_map(level)
    -- a map drawn with characters is turned into the usual lists first
    if level.disegno then Blueprint.expand(level) end
    maps[level.name] = Group(maps,grill)
    maps[level.name].points = level.points or {}
    maps[level.name].lock = level.chiusa -- {dopo = flag, testo = lines}
    for i,door in ipairs(level.properties.door) do
      maps[level.name].add(Door(boss,door))
      if door.dest and maps[door.dest] == nil and not (door.dest == "null") and exists(door.dest) then
        load_map(require("maps/" .. door.dest)) end
    end
    for i,wall in ipairs(level.properties.wall) do maps[level.name].add(Wall(boss,wall)) end
    for i,floor in ipairs(level.properties.floor) do maps[level.name].add(Floor(boss,floor)) end
    for i,npc in ipairs(level.properties.npc) do maps[level.name].add(Npc(boss,npc,level.name)) end
    for i,decor in ipairs(level.properties.decor) do maps[level.name].add(Decor(boss,decor)) end
    for i,torch in ipairs(level.properties.torch) do maps[level.name].add(Torch(boss,torch)) end
    for i,cartel in ipairs(level.properties.cartel) do maps[level.name].add(Cartel(boss,cartel)) end
    for i,water in ipairs(level.properties.water) do maps[level.name].add(Water(boss,water)) end
    for i,lever in ipairs(level.properties.lever) do maps[level.name].add(Lever(boss,lever,level.name)) end
    for i,chest in ipairs(level.properties.chest) do maps[level.name].add(Chest(boss,chest,level.name)) end
    -- people added by the story live in their own optional file,
    -- people/<map>.lua, for the same reason as the enemies
    if love.filesystem.getInfo("people/" .. level.name .. ".lua") then
      for i,npc in ipairs(require("people/" .. level.name)) do maps[level.name].add(Npc(boss,npc,level.name)) end
    end
    -- enemies live in their own optional file: enemies/<map>.lua
    if love.filesystem.getInfo("enemies/" .. level.name .. ".lua") then
      for i,enemy in ipairs(require("enemies/" .. level.name)) do maps[level.name].add(Enemy(boss,enemy)) end
    end
    -- drawn maps can also place their enemies in the drawing
    for i,enemy in ipairs(level.properties.enemy or {}) do maps[level.name].add(Enemy(boss,enemy)) end
  end

  --- Load a map that no door loaded yet (maps opened directly for a test).
  function maps.ensure(name)
    if maps[name] == nil and exists(name) then load_map(require("maps/" .. name)) end
  end

  load_map(require("maps/spawn"))
  return maps
end

return Maps
