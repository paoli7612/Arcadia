-- group.lua

function Group(maps,grill)
  local group = {
    collider = {},
    updater = {},
    drawable = {},
    arrow = {},
    enemies = {} -- every enemy of the map, dead ones included
  }
  local floor = {} -- tiles that have a floor, keyed y * 1000 + x
  local maps = maps
  local grill = grill

  function group.add(new_sprite)
    if new_sprite.name == "wall" then table.insert(group.collider, new_sprite)
    elseif new_sprite.name == "npc" then table.insert(group.updater, new_sprite)
    elseif new_sprite.name == "door" then table.insert(group.collider, new_sprite)
    elseif new_sprite.name == "floor" then
      table.insert(group.drawable, new_sprite)
      floor[new_sprite.y * 1000 + new_sprite.x] = true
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
    return floor[y * 1000 + x] == true
  end

  function group.get_position(x,y)
    for i,element in ipairs(group.updater) do
        if element.x == x and element.y == y then
          return element
        end
    end
    for i,element in ipairs(group.collider) do
        if element.x == x and element.y == y then
          return element
        end
    end
  end

  function group.draw()
    for i,item in ipairs(group.drawable) do item.draw() end
    for i,item in ipairs(group.collider) do item.draw() end
    for i,item in ipairs(group.updater) do item.draw() end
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
      if item.x < 0 or item.y < 0 or item.x > grill.tile_w or item.y > grill.tile_h then
        table.remove(group.arrow, i)
      else item.update(dt) end
    end

    -- arrow collide obstacle: enemies take damage, everything solid stops it
    for i = #group.arrow, 1, -1 do
      local arrow = group.arrow[i]
      local stopped = group.collide_any(arrow, group.collider)
      for _,item in ipairs(group.updater) do
        if item.name ~= "water" and item.x == arrow.x and item.y == arrow.y then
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
