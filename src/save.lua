-- save.lua
-- Player
  -- coords
  -- inventory
    -- items
    -- equiped
  -- interface
    -- level
    -- life
    -- money
    -- exp
-- boss
  -- name_map
-- Quest_list
  -- completed

--- Write the current game state to the `.pia` files in the save folder.
-- Everything here is local on purpose: these helpers used to be globals and
-- clashed with the ones defined in load.lua (`player`, `quest_started`, ...).
-- @param boss table The shared game context.
local function save(boss)
  local text = ""

  local function add(p) text = text .. tostring(p) .. "\n" end
  local function del() text = "" end

  local function write(name)
    local file = io.open("save/"..name..".pia", "w")
    if not file then
      print("save: cannot write save/"..name..".pia")
      return
    end
    file:write(text)
    file:close()
  end

  --- Join the `completed` flags of a list of purposes, separated by spaces.
  local function flags(purposes)
    local words = {}
    for _,purpose in ipairs(purposes) do
      table.insert(words, tostring(purpose.completed))
    end
    return table.concat(words, " ")
  end

  -- player
  local function player()
    del()
    add(boss.name_map)
    add(boss.player.x)
    add(boss.player.y)
    local attr = boss.player.inventory.attr
    add(attr.life)
    add(attr.life_max)
    add(attr.exp)
    add(attr.exp_max)
    add(attr.level)
    add(attr.money)
    write("player")
  end

  local function quest_completed()
    del()
    for _,completed in ipairs(boss.player.inventory.quest_list.completed) do
      add(completed) end
    write("quest_completed")
  end

  local function quest_started()
    del()
    for _,level in pairs(boss.maps) do
      if not (type(level) == "function") then
        for _,sprite in pairs(level.updater) do
          if sprite.name == "npc" then
            if not (sprite.current_quest == false) then
              local purpose = sprite.current_quest.purpose
              add(sprite.name_map)
              add(sprite.nickname)
              add(sprite.current_quest.name)
              add(flags(purpose.talk))
              add(flags(purpose.mission))
              -- always written, so load.lua can tell it from the next record
              local kills = {"kill"}
              for _,kill in ipairs(purpose.kill or {}) do
                table.insert(kills, tostring(kill.done or 0))
              end
              add(table.concat(kills, " "))
            end
          end
        end
      end
    end
    write("quest_started")
  end

  local function inventory()
    del()
    for _,line in ipairs(boss.player.inventory.export()) do add(line) end
    write("inventory")
  end

  player()
  quest_completed()
  quest_started()
  inventory()

end

return save
