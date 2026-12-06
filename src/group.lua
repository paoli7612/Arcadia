-- group.lua

function Group(maps,grill)
  local group = {
    collider = {},
    updater = {},
    drawable = {},
    arrow = {},
    enemies = {} -- every enemy of the map, dead ones included
  }
  local floor = {}  -- tiles that have a floor, keyed y * 10000 + x
  local solid = {}  -- the thing that never moves on each tile, same key
  local movers = {} -- npcs and enemies: the only sprites that change tile
  -- torches, water and chests win over a wall or a decor on the same tile
  local FIRST = {torch = true, water = true, chest = true}
  -- size in tiles: a screen at least, more for the large drawn maps
  group.width, group.height = grill.tile_w, grill.tile_h
  local maps = maps
  local grill = grill

  function group.add(new_sprite)
    if new_sprite.name == "wall" then table.insert(group.collider, new_sprite)
    elseif new_sprite.name == "npc" then table.insert(group.updater, new_sprite)
    elseif new_sprite.name == "door" then table.insert(group.collider, new_sprite)
    elseif new_sprite.name == "floor" then
      table.insert(group.drawable, new_sprite)
      floor[new_sprite.y * 10000 + new_sprite.x] = true
    elseif new_sprite.name == "decor" then table.insert(group.collider, new_sprite)
    elseif new_sprite.name == "cartel" then table.insert(group.collider, new_sprite)
    elseif new_sprite.name == "torch" then table.insert(group.updater, new_sprite)
    elseif new_sprite.name == "water" then table.insert(group.updater, new_sprite)
    elseif new_sprite.name == "lever" then table.insert(group.collider, new_sprite)
    elseif new_sprite.name == "chest" then table.insert(group.updater, new_sprite)
    elseif new_sprite.name == "arrow" then table.insert(group.arrow, new_sprite)
    elseif new_sprite.name == "enemy" then
      table.insert(group.updater, new_sprite)
      table.insert(group.enemies, new_sprite)
    end
    local name = new_sprite.name
    if name == "npc" or name == "enemy" then
      table.insert(movers, new_sprite)
    elseif name ~= "arrow" then
      group.width = math.max(group.width, new_sprite.x + 1)
      group.height = math.max(group.height, new_sprite.y + 1)
      if name ~= "floor" then
        local key = new_sprite.y * 10000 + new_sprite.x
        if FIRST[name] or not solid[key] then solid[key] = new_sprite end
      end
    end
    new_sprite.group = group
  end

  function group.show(any)
    if any == nil then
      print("sprites group: ")
      print("collider") for i,item in ipairs(group.collider) do print(" -" .. item.name) end
      print("updater") for i,item in ipairs(group.updater) do print(" -" .. item.name) end
      print("drawable") for i,item in ipairs(group.drawable) do print(" -" .. item.name) end
      print("arrow") for i,item in ipairs(group.arrow) do print(" -" .. item.name) end
    elseif any == "arrow" then for i,item in ipairs(group.arrow) do print(" -" .. item.name) end end

  end

  -- Only tiles with a floor can be walked on: the black area around a map
  -- and everything outside the grid are not part of the world.
  function group.walkable(x, y)
    return floor[y * 10000 + x] == true
  end

  function group.get_position(x,y)
    -- large maps hold thousands of sprites: only the few that move are
    -- searched, everything else is found by its tile
    for i,element in ipairs(movers) do
        if not element.dead and element.x == x and element.y == y
          and not (element.absent and element.absent()) then
          return element
        end
    end
    return solid[y * 10000 + x]
  end

  --- Draw the map. With the four tile bounds only what is inside is drawn.
  function group.draw(x0, y0, x1, y1)
    local function show(list)
      for i,item in ipairs(list) do
        if not x0 or (item.x >= x0 and item.x <= x1 and item.y >= y0 and item.y <= y1) then
          item.draw()
        end
      end
    end
    show(group.drawable)
    show(group.collider)
    show(group.updater)
    for i,item in ipairs(group.arrow) do item.draw() end
  end

  function group.collide_pair(spriteA, spriteB)
    if spriteA.x + spriteA.dx == spriteB.x and spriteA.y + spriteA.dy == spriteB.y then
      return true
    else return false end
  end

  function group.collide_any(sprite, group, skyp)
    for i,item in ipairs(group) do
      if not (item.name == skyp) then
        if item.x == sprite.x and item.y == sprite.y then
          return true
        end
      end
    end
  end

  function group.collide(sprite)
    for i,item in ipairs(group.collider) do
      if sprite.x + sprite.dx == item.x and sprite.y + sprite.dy == item.y then
        if item.name == "door" then maps.change_map(item.door_prop) end
        return true
      end
    end
    for i,item in ipairs(group.updater) do
      if sprite.x + sprite.dx == item.x and sprite.y + sprite.dy == item.y then
        return true end
    end
    return false
  end

  -- Bring every enemy of the map back to life at its starting tile.
  function group.respawn()
    for _,enemy in ipairs(group.enemies) do
      local listed = false
      for _,item in ipairs(group.updater) do
        if item == enemy then listed = true end
      end
      if not listed then table.insert(group.updater, enemy) end
      enemy.reset()
    end
    group.arrow = {}
  end

  function group.update(dt)
    -- group.time_scale slows the enemies down (perfect dodge), nothing else
    local enemy_dt = dt * (group.time_scale or 1)
    for i,item in ipairs(group.updater) do
      item.update(item.name == "enemy" and enemy_dt or dt)
    end
    -- si scorre all'indietro: rimuovere un elemento non fa saltare il successivo
    for i = #group.arrow, 1, -1 do
      local item = group.arrow[i]
      if item.x < 0 or item.y < 0 or item.x > group.width or item.y > group.height then
        table.remove(group.arrow, i)
      else item.update(dt) end
    end

    -- arrow collide obstacle: enemies take damage, everything solid stops it
    for i = #group.arrow, 1, -1 do
      local arrow = group.arrow[i]
      local stopped = group.collide_any(arrow, group.collider)
      for _,item in ipairs(group.updater) do
        if item.name ~= "water" and item.x == arrow.x and item.y == arrow.y
          and not (item.absent and item.absent()) then
          if item.name == "enemy" then
            -- each enemy is hit once; a piercing arrow keeps flying
            arrow.struck = arrow.struck or {}
            if not arrow.struck[item] then
              arrow.struck[item] = true
              item.hit(arrow.damage)
              if arrow.on_hit then arrow.on_hit(); arrow.on_hit = nil end
            end
            if not arrow.pierce then stopped = true end
          else
            stopped = true
          end
        end
      end
      if stopped then table.remove(group.arrow, i) end
    end

    -- dead enemies leave the map (group.respawn brings them back)
    for i = #group.updater, 1, -1 do
      if group.updater[i].dead then table.remove(group.updater, i) end
    end
  end

  return group
end
return Group
