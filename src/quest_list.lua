--- Quests of the player: the active ones and the names of the completed ones.
--
-- A quest (see descriptions/*.lua) has a `purpose` with up to three lists of
-- objectives, all optional but `talk` and `mission`:
-- * `talk`: speak with an npc (`npc`, `map`, `chat`).
-- * `mission`: another quest must be completed, or a flag set (`quest`;
--   `text` replaces the line shown in the quest log).
-- * `kill`: defeat enemies in a map (`map`, `count`, `label`); progress is
--   kept in `done`.
-- @module quest_list

local function Quest_list(boss)
  local quest_list = {}

  local quests = {}
  local npcs = {}
  quest_list.completed = {}

  --- Tell whether a quest was already completed.
  -- @param name string Quest name.
  function quest_list.is_completed(name)
    for _,completed in ipairs(quest_list.completed) do
      if completed == name then return true end
    end
    return false
  end

  --- Remember something that happened in the story (a choice, a boss
  -- defeated). Flags live with the completed quests, so they are saved with
  -- them and `requires` works on both.
  function quest_list.set_flag(name)
    if not quest_list.is_completed(name) then table.insert(quest_list.completed, name) end
  end

  --- Start a quest.
  -- @return boolean False when the quest was already completed.
  function quest_list.add(npc, quest)
    if quest_list.is_completed(quest.name) then return false end
    table.insert(npcs, npc)
    table.insert(quests, quest)
    return true
  end

  --- Mark a quest as completed and remove it from the active ones.
  function quest_list.del(name)
    table.insert(quest_list.completed, name)
    for i = #quests, 1, -1 do
      if quests[i].name == name then
        table.remove(npcs, i)
        table.remove(quests, i)
      end
    end
  end

  --- Speak with an npc: complete the first talk objective that asks for it.
  -- @return table|nil The dialog lines of the objective, if any.
  function quest_list.talk(npc)
    for _,quest in ipairs(quests) do
      for _,talk in ipairs(quest.purpose.talk) do
        if talk.npc == npc.nickname and talk.map == boss.name_map and not talk.completed then
          talk.completed = true
          return talk.chat
        end
      end
    end
  end

  --- Count an enemy defeated in a map for every kill objective that wants it.
  -- @param map string Name of the map where the enemy died.
  function quest_list.kill(map)
    for _,quest in ipairs(quests) do
      for _,kill in ipairs(quest.purpose.kill or {}) do
        if kill.map == map and not kill.completed then
          kill.done = (kill.done or 0) + 1
          if kill.done >= kill.count then kill.completed = true end
        end
      end
    end
  end

  --- Describe the objectives of a quest for the quest log.
  -- @return table List of `{text = string, done = boolean}`.
  function quest_list.objectives(quest)
    local list = {}
    for _,talk in ipairs(quest.purpose.talk) do
      table.insert(list, {text = "Parla con " .. (talk.label or talk.npc), done = talk.completed == true})
    end
    for _,mission in ipairs(quest.purpose.mission) do
      table.insert(list, {
        text = mission.text or ("Completa: " .. (mission.label or mission.quest)),
        done = mission.completed == true or quest_list.is_completed(mission.quest)
      })
    end
    for _,kill in ipairs(quest.purpose.kill or {}) do
      local done = math.min(kill.done or 0, kill.count)
      table.insert(list, {
        text = "Sconfiggi i nemici " .. (kill.label or kill.map) .. ": " .. done .. "/" .. kill.count,
        done = kill.completed == true
      })
    end
    return list
  end

  --- List the active quests for the quest log and the HUD.
  -- @return table List of `{title, giver, objectives, ready}`; `ready` is true
  -- when every objective is done and the reward is waiting at the giver.
  function quest_list.active()
    local list = {}
    for i,quest in ipairs(quests) do
      local objectives = quest_list.objectives(quest)
      local ready = true
      for _,objective in ipairs(objectives) do
        if not objective.done then ready = false end
      end
      table.insert(list, {
        title = quest.title or quest.name,
        giver = npcs[i].display or npcs[i].nickname,
        objectives = objectives,
        ready = ready
      })
    end
    return list
  end

  return quest_list
end

return Quest_list
