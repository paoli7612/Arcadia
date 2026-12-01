-- load.lua

--- Read a line of `true`/`false` flags into a list of booleans.
-- Flags are normally separated by spaces, but old saves wrote the mission
-- flags glued together ("truefalse"), so the words are matched one by one.
-- @param line string|nil Line read from the save file.
-- @return table List of booleans.
local function read_flags(line)
  local list = {}
  if line then
    for word in string.gmatch(line, "[tf]%a-e") do
      table.insert(list, word == "true")
    end
  end
  return list
end

--- Load the game state from the `.pia` files in the save folder.
-- The function is local so it no longer replaces Lua's built-in `load`.
-- @param boss table The shared game context.
local function load_game(boss)
  local file = nil

  local function catch(name)
    if file then file:close() end
    file = io.open("save/"..name..".pia", "r")
    return file ~= nil
  end

  local function read() return file:read() end

  local function player()
    if not catch("player") then return end
    local name_map = read()
    local x = tonumber(read())
    local y = tonumber(read())

    -- a save made inside an empty map is unplayable: restart from the
    -- initial position, keeping life, level and money
    if not boss.maps.playable(name_map) then
      local init = io.open("save/init/player.pia", "r")
      if init then
        name_map = init:read()
        x = tonumber(init:read())
        y = tonumber(init:read())
        init:close()
      end
    end

    boss.audio.change_map(name_map)
    love.window.setTitle("The world of Arcadia")
    boss.group = boss.maps[name_map]
    boss.name_map = name_map
    boss.player.reset_coord(x,y)

    local attr = boss.player.inventory.attr
    attr.life = tonumber(read())
    attr.life_max = tonumber(read())
    attr.exp = tonumber(read())
    attr.exp_max = tonumber(read())
    attr.level = tonumber(read())
    attr.money = tonumber(read())

  end

  local function quest_completed()
    if not catch("quest_completed") then return end
    local completed = boss.player.inventory.quest_list.completed
    for line in file:lines() do
      table.insert(completed, line)
    end
  end

  --- Give a started quest back to its npc, with the saved progress.
  local function restore_quest(name_map, nickname, title, talk, mission, kills)
    local group = boss.maps[name_map]
    if not group then return end
    for _,npc in pairs(group.updater) do
      if npc.name == "npc" and npc.nickname == nickname then
        for _,quest in ipairs(npc.description.quests) do
          if quest.name == title then
            npc.current_quest = quest
            boss.player.inventory.quest_list.add(npc, quest)
            for i,purpose in ipairs(quest.purpose.talk) do
              purpose.completed = talk[i] or false
            end
            for i,purpose in ipairs(quest.purpose.mission) do
              purpose.completed = mission[i] or false
            end
            for i,purpose in ipairs(quest.purpose.kill or {}) do
              purpose.done = kills[i] or 0
              purpose.completed = purpose.done >= purpose.count
            end
          end
        end
      end
    end
  end

  local function quest_started()
    if not catch("quest_started") then return end
    local name_map = read()
    while name_map do
      local nickname = read()
      local title = read()
      local talk = read_flags(read())
      local mission = read_flags(read())

      -- optional sixth line "kill 2 0": saves made before kill objectives
      -- existed do not have it, and the line is then the next record
      local kills = {}
      local line = read()
      if line and line:match("^kill") then
        for number in line:gmatch("%d+") do table.insert(kills, tonumber(number)) end
        line = read()
      end

      restore_quest(name_map, nickname, title, talk, mission, kills)
      name_map = line
    end
  end


  -- bag, equipment and opened chests; a save made before the inventory was
  -- stored has no such file and keeps the starting equipment
  local function inventory()
    if not catch("inventory") then return end
    local lines = {}
    for line in file:lines() do table.insert(lines, line) end
    boss.player.inventory.import(lines)
  end

  player()
  quest_completed()
  quest_started()
  inventory()
  if file then file:close() end
end

return load_game
