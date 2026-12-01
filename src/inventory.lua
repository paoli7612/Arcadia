--- Everything the player owns: attributes, quests, bag and equipment.
--
-- The bag is a list of slots `{code = "A0001", count = 3}`: equal items share
-- a slot. One sword and one bow are always carried and one of the two is in
-- hand (`inventory.hand`); equipping another weapon puts the old one of the
-- same kind back in the bag and takes the new one in hand. Items are described in items.lua.
-- @module inventory

local Attr = require("attr")
local Quest_list = require("quest_list")
local Items = require("items")

local CAPACITY = 20  -- bag slots
local COLUMNS = 5    -- slots per row in the panel

local function Inventory(boss)
  local inventory = {open = false, hand = "sword"} -- hand: weapon in use, "sword" or "bow"
  local bag = {}
  local equip = {sword = Items.starter.sword, bow = Items.starter.bow}
  local cursor = 1
  local opened = {}  -- chests already emptied, keyed "map name"

  inventory.attr = Attr(boss)
  inventory.quest_list = Quest_list(boss)

  --- Add items to the bag.
  -- @param code string Item code.
  -- @param count number How many (default 1).
  -- @return boolean False when the bag is full and the item was not added.
  function inventory.add(code, count)
    count = count or 1
    for _,slot in ipairs(bag) do
      if slot.code == code then
        slot.count = slot.count + count
        return true
      end
    end
    if #bag >= CAPACITY then return false end
    table.insert(bag, {code = code, count = count})
    return true
  end

  --- Remove one item from a bag slot.
  local function take(index)
    local slot = bag[index]
    slot.count = slot.count - 1
    if slot.count <= 0 then
      table.remove(bag, index)
      cursor = math.max(1, math.min(cursor, #bag))
    end
  end

  --- Count the food items in the bag.
  function inventory.count_food()
    local count = 0
    for _,slot in ipairs(bag) do
      if Items.get(slot.code).kind == "food" then count = count + slot.count end
    end
    return count
  end

  --- Use the item of a bag slot: food is eaten, a weapon is equipped.
  -- @return boolean Whether something happened.
  function inventory.use(index)
    local slot = bag[index]
    if not slot then return false end
    local item = Items.get(slot.code)

    if item.kind == "food" then
      if inventory.attr.life >= inventory.attr.life_max then return false end
      inventory.attr.add_life(item.heal)
      take(index)
      return true
    end

    -- weapon: swap with the equipped one of the same kind
    local old = equip[item.kind]
    equip[item.kind] = item.code
    inventory.hand = item.kind
    take(index)
    inventory.add(old)
    return true
  end

  --- Eat the first food of the bag (the quick key, without opening the panel).
  function inventory.eat()
    for i,slot in ipairs(bag) do
      if Items.get(slot.code).kind == "food" then return inventory.use(i) end
    end
    return false
  end

  --- Take the other weapon in hand.
  -- @return string The weapon now in hand, "sword" or "bow".
  function inventory.swap_hand()
    inventory.hand = inventory.hand == "sword" and "bow" or "sword"
    return inventory.hand
  end

  --- Return the equipped weapon of a kind.
  -- @param kind string "sword" or "bow".
  -- @return table Item definition.
  function inventory.weapon(kind)
    return Items.get(equip[kind])
  end

  --- Damage dealt with the equipped weapon of a kind, level bonus included.
  function inventory.damage(kind)
    local bonus = (inventory.attr.level - 1) * 2
    return inventory.weapon(kind).damage + bonus
  end

  --- Remember that a chest was emptied, and tell whether it already was.
  function inventory.is_opened(map, name) return opened[map .. " " .. name] == true end
  function inventory.set_opened(map, name) opened[map .. " " .. name] = true end

  -- panel ------------------------------------------------------------------

  --- Open or close the inventory panel.
  function inventory.show()
    inventory.open = not inventory.open
    cursor = math.max(1, math.min(cursor, math.max(1, #bag)))
  end

  --- Handle a key while the panel is open.
  function inventory.keypressed(key)
    if key == "i" or key == "escape" then
      inventory.open = false
    elseif key == "right" then
      if cursor % COLUMNS ~= 0 then cursor = cursor + 1 end
    elseif key == "left" then
      if cursor % COLUMNS ~= 1 then cursor = cursor - 1 end
    elseif key == "down" then
      if cursor + COLUMNS <= CAPACITY then cursor = cursor + COLUMNS end
    elseif key == "up" then
      if cursor - COLUMNS >= 1 then cursor = cursor - COLUMNS end
    elseif key == "return" or key == "kpenter" or key == "q" or key == "space" then
      inventory.use(cursor)
    end
  end

  function inventory.draw()
    if inventory.open then
      boss.interface.draw_inventory({
        bag = bag,
        capacity = CAPACITY,
        columns = COLUMNS,
        cursor = cursor,
        sword = inventory.weapon("sword"),
        bow = inventory.weapon("bow"),
        hand = inventory.hand,
        sword_damage = inventory.damage("sword"),
        bow_damage = inventory.damage("bow"),
        attr = inventory.attr
      })
    end
  end

  -- save and load ------------------------------------------------------------

  --- Describe the inventory as text lines for save.lua.
  function inventory.export()
    local lines = {"sword " .. equip.sword, "bow " .. equip.bow, "hand " .. inventory.hand}
    for _,slot in ipairs(bag) do
      table.insert(lines, "item " .. slot.code .. " " .. slot.count)
    end
    for key in pairs(opened) do
      table.insert(lines, "chest " .. key)
    end
    return lines
  end

  --- Rebuild the inventory from the lines written by `export`.
  function inventory.import(lines)
    bag = {}
    opened = {}
    equip = {sword = Items.starter.sword, bow = Items.starter.bow}
    for _,line in ipairs(lines) do
      local word, a, b = line:match("^(%S+)%s+(%S+)%s*(%S*)")
      if word == "sword" or word == "bow" then equip[word] = a
      elseif word == "hand" then inventory.hand = a == "bow" and "bow" or "sword"
      elseif word == "item" then inventory.add(a, tonumber(b) or 1)
      elseif word == "chest" then opened[a .. " " .. b] = true end
    end
    cursor = 1
  end

  return inventory
end

return Inventory
