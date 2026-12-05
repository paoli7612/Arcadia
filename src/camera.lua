--- Camera that follows the player.
-- The camera shows the map enlarged, so only a part is visible and the view
-- scrolls with the player; it never shows anything outside the map, whatever
-- its size (the old maps are 40 x 25 tiles, the drawn ones can be larger).
-- @module camera

local ZOOM = 2      -- 2 means 20 x 12.5 tiles on screen
local FOLLOW = 8    -- higher follows the player more tightly

local function clamp(value, low, high)
  return math.max(low, math.min(high, value))
end

local function Camera(boss)
  local grill = boss.grill
  local camera = {zoom = ZOOM}
  local x, y = 0, 0 -- top left corner of the view, in world pixels

  local function target()
    local view_w, view_h = grill.WIDTH / camera.zoom, grill.HEIGHT / camera.zoom
    local px, py = boss.player.pixel()
    local map_w = (boss.group and boss.group.width or grill.tile_w) * grill.tile
    local map_h = (boss.group and boss.group.height or grill.tile_h) * grill.tile
    return clamp(px - view_w / 2, 0, math.max(0, map_w - view_w)),
      clamp(py - view_h / 2, 0, math.max(0, map_h - view_h))
  end

  --- Tiles the camera can see, with one of margin: x0, y0, x1, y1.
  function camera.bounds()
    local view_w, view_h = grill.WIDTH / camera.zoom, grill.HEIGHT / camera.zoom
    return math.floor(x / grill.tile) - 1, math.floor(y / grill.tile) - 1,
      math.floor((x + view_w) / grill.tile) + 1, math.floor((y + view_h) / grill.tile) + 1
  end

  --- Jump on the player (after a door or a load).
  function camera.snap()
    x, y = target()
  end

  function camera.update(dt)
    local tx, ty = target()
    local k = math.min(1, dt * FOLLOW)
    x, y = x + (tx - x) * k, y + (ty - y) * k
  end

  --- Start drawing the world: everything drawn until `detach` is seen through
  -- the camera.
  function camera.attach()
    love.graphics.push()
    love.graphics.scale(camera.zoom)
    -- whole screen pixels, or the tiles show seams while scrolling
    love.graphics.translate(-math.floor(x * camera.zoom + 0.5) / camera.zoom,
      -math.floor(y * camera.zoom + 0.5) / camera.zoom)
  end

  --- Go back to screen coordinates (hud, dialogs, menus).
  function camera.detach()
    love.graphics.pop()
  end

  return camera
end

return Camera
