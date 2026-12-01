--- Short lived visual feedback: floating numbers and the red hurt flash.
-- @module effects

local TEXT_TIME = 0.8   -- seconds a floating text lives
local FLASH_TIME = 0.25 -- seconds the hurt flash lasts

local function Effects(boss)
  local grill = boss.grill
  local effects = {}
  local texts = {}
  local flash = 0
  local slow = 0

  --- Show a text rising from a tile, e.g. the damage of a hit.
  -- @param text string What to show.
  -- @param x number Tile x.
  -- @param y number Tile y.
  -- @param color table RGB color with values from 0 to 1.
  function effects.text(text, x, y, color)
    -- texts born on the same tile are stacked instead of overlapping
    for _,item in ipairs(texts) do
      if item.x == x and math.abs(item.y - y) < 0.2 and item.time < 0.3 then y = y - 0.45 end
    end
    table.insert(texts, {text = tostring(text), x = x, y = y, color = color or {1, 1, 1}, time = 0})
  end

  --- Flash the screen red: the player was hurt.
  function effects.hurt()
    flash = FLASH_TIME
  end

  --- Slow the enemies down for a while (perfect dodge).
  function effects.slow(seconds)
    slow = seconds
  end

  --- Return how fast time runs for the enemies: 1 normally.
  function effects.time_scale()
    return slow > 0 and 0.25 or 1
  end

  --- Forget everything (used when the map changes).
  function effects.clear()
    texts = {}
    flash = 0
    slow = 0
  end

  function effects.update(dt)
    flash = math.max(0, flash - dt)
    slow = math.max(0, slow - dt)
    for i = #texts, 1, -1 do
      texts[i].time = texts[i].time + dt
      if texts[i].time >= TEXT_TIME then table.remove(texts, i) end
    end
  end

  function effects.draw()
    local font = love.graphics.getFont()
    for _,item in ipairs(texts) do
      local progress = item.time / TEXT_TIME
      -- drawn through the camera, which already enlarges it
      local px = item.x * grill.tile + (grill.tile - font:getWidth(item.text)) / 2
      local py = item.y * grill.tile - 10 - progress * grill.tile * 0.7
      love.graphics.setColor(0, 0, 0, 1 - progress)
      love.graphics.print(item.text, px + 1, py + 1)
      love.graphics.setColor(item.color[1], item.color[2], item.color[3], 1 - progress)
      love.graphics.print(item.text, px, py)
    end

    love.graphics.setColor(1, 1, 1)
  end

  --- Draw the part that covers the whole screen, outside the camera.
  function effects.draw_screen()
    if slow > 0 then
      -- cold light while time is slowed
      love.graphics.setColor(0.3, 0.6, 1, 0.16 * math.min(1, slow / 0.3))
      love.graphics.rectangle("fill", 0, 0, grill.WIDTH, grill.HEIGHT)
      love.graphics.setColor(1, 1, 1)
    end
    if flash > 0 then
      love.graphics.setColor(0.8, 0, 0, 0.35 * flash / FLASH_TIME)
      love.graphics.rectangle("fill", 0, 0, grill.WIDTH, grill.HEIGHT)
      love.graphics.setColor(1, 1, 1)
    end
  end

  return effects
end

return Effects
