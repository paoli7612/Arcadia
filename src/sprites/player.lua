--- The player: free movement, combat and interaction.
--
-- MOVEMENT. The player moves freely, in eight directions, and is not tied to
-- the tile grid: its position (`fx`, `fy`) is a fractional tile coordinate.
-- The rest of the game still thinks in tiles, so `player.x` / `player.y`
-- always hold the tile under the player's centre, and `player.occupies` tells
-- which tiles its body touches.
--
-- COMBAT: THE "SLANCIO" SYSTEM. One weapon is in hand at a time.
-- * Sword: three presses in rhythm make a combo; the third blow (the
--   "fendente") is wider, hits twice as hard and throws enemies back.
-- * Bow: hold the attack key to draw. A full draw hits much harder and the
--   arrow goes through enemies. Drawing slows the player down.
-- * Dash: avoids blows. Dashing while a nearby enemy is about to strike is a
--   perfect dodge: time slows down and the next attack is a critical hit.
-- * Slancio: playing well (a fendente that lands, a full draw that lands, a
--   perfect dodge) earns up to three points of slancio. With slancio, changing
--   weapon is itself an attack: drawing the sword becomes a lunge through the
--   enemies, taking up the bow becomes a leap back with a volley of arrows.
-- @module sprites/player

local Inventory = require("inventory")
local Arrow = require("sprites/arrow")

local VECTORS = {
	right = {1, 0},
	left = {-1, 0},
	up = {0, -1},
	down = {0, 1}
}

-- body of the player inside its tile, in tile units: narrower than a tile and
-- limited to the lower part of the sprite, so it slips through one-tile gaps
local BOX = {left = 0.22, right = 0.78, top = 0.40, bottom = 0.95}

local SPEED = 5.5         -- tiles per second
local DRAW_SLOWDOWN = 0.45 -- speed factor while drawing the bow
local DASH_SPEED = 16     -- tiles per second while dashing
local DASH_TIME = 0.16    -- seconds a dash lasts (about two tiles and a half)
local DASH_COOLDOWN = 0.7 -- seconds between two dashes
local MAX_STEP = 0.2      -- tiles moved per collision check
local STEP_ANIM = 0.14    -- seconds between two walk frames
local SAFE_TIME = 0.8     -- invulnerability after a hit
local REST_TIME = 5       -- seconds without hits before life starts to recover
local REGEN_TIME = 1      -- seconds for each recovered life point

local SWORD_TIME = 0.28   -- between two blows of a combo
local FINISH_TIME = 0.55  -- recovery after the third blow
local COMBO_WINDOW = 0.65 -- time to press again and continue the combo
local SWING_TIME = 0.15   -- how long a blow stays on screen
local SHOT_TIME = 0.35    -- between two arrows
local CHARGE_TIME = 0.9   -- seconds for a full draw
local CHARGE_BONUS = 1.5  -- a full draw deals 1 + this times the damage
local SWAP_TIME = 0.3     -- between two weapon changes
local SLANCIO_MAX = 3
local PERFECT_RANGE = 2   -- tiles: how close the striking enemy must be
local SLOW_TIME = 1.6     -- seconds of slow motion after a perfect dodge
local CRIT_TIME = 2.5     -- seconds the critical hit stays ready

local function Player(boss)
	local grill = boss.grill
	local spritesheet = boss.images["npc"]

	local player = {
		name = "player",
		x = 0, y = 0,
		slancio = 0,
		inventory = Inventory(boss)
	}

	local fx, fy = 0, 0       -- position in tiles, fractional
	local direction = "down"
	local position = "stand"
	local frame = 1
	local held = {}           -- arrow keys held down, most recent last
	local anim_timer = 0
	local dash_timer, dash_cooldown = 0, DASH_COOLDOWN
	local dash_x, dash_y = 0, 0
	local lunge = nil         -- set while the dash is a sword lunge
	local trail = {}          -- recent positions drawn behind a dash
	local safe_timer = 0
	local rest_timer, regen_timer = 0, 0

	local sword_timer, sword_recovery = SWORD_TIME, SWORD_TIME
	local combo, combo_timer = 0, 0
	local swing_timer, swing_wide = 0, false
	local shot_timer = SHOT_TIME
	local charging, charge = false, 0
	local swap_timer = SWAP_TIME
	local crit_timer = 0

	local function sync_tile()
		player.x = math.floor(fx + 0.5)
		player.y = math.floor(fy + 0.5)
	end

	--- Put the player on a tile, standing still.
	function player.reset_coord(x,y)
		fx, fy = x, y
		dash_timer = 0
		lunge = nil
		charging = false
		trail = {}
		sync_tile()
	end

	--- Return the direction the player is facing.
	function player.facing()
		return direction
	end

	--- Return the tile in front of the player.
	function player.front()
		local vector = VECTORS[direction]
		return player.x + vector[1], player.y + vector[2]
	end

	--- Return the centre of the player in pixels (used by the camera).
	function player.pixel()
		return (fx + 0.5) * grill.tile, (fy + 0.5) * grill.tile
	end

	-- movement -----------------------------------------------------------------

	--- Tell whether the body at position (px, py) touches the tile (tx, ty).
	local function touches(px, py, tx, ty)
		return px + BOX.left < tx + 1 and px + BOX.right > tx
			and py + BOX.top < ty + 1 and py + BOX.bottom > ty
	end

	--- Tell whether the player's body touches a tile. Enemies and npcs use it
	-- to avoid walking into the player.
	function player.occupies(tx, ty)
		return touches(fx, fy, tx, ty)
	end

	--- Check whether the body can be at (nx, ny).
	-- A tile the body already touches never blocks, so the player cannot get
	-- stuck inside something that moved next to it.
	-- @return boolean blocked
	-- @return table|nil the door that blocks, if it is a door
	local function blocked(nx, ny)
		for ty = math.floor(ny + BOX.top), math.floor(ny + BOX.bottom - 0.0001) do
			for tx = math.floor(nx + BOX.left), math.floor(nx + BOX.right - 0.0001) do
				if not touches(fx, fy, tx, ty) then
					local element = boss.group.get_position(tx, ty)
					if element and element.name == "door" then return true, element end
					if element or not boss.group.walkable(tx, ty) then return true end
				end
			end
		end
		return false
	end

	--- Tell the player that a key was pressed (called by love.keypressed).
	function player.keypressed(key)
		if not VECTORS[key] then return end
		for i = #held, 1, -1 do
			if held[i] == key then table.remove(held, i) end
		end
		table.insert(held, key)
	end

	--- Read the arrow keys: movement vector and the last arrow pressed.
	local function input()
		for i = #held, 1, -1 do
			if not love.keyboard.isDown(held[i]) then table.remove(held, i) end
		end
		local vx, vy = 0, 0
		for key, vector in pairs(VECTORS) do
			if love.keyboard.isDown(key) then
				vx, vy = vx + vector[1], vy + vector[2]
				-- keys pressed while a dialog or a menu had the keyboard
				local known = false
				for _,name in ipairs(held) do
					if name == key then known = true end
				end
				if not known then table.insert(held, key) end
			end
		end
		if vx ~= 0 and vy ~= 0 then
			vx, vy = vx * 0.7071, vy * 0.7071 -- same speed in diagonal
		end
		return vx, vy, held[#held]
	end

	--- Move by (mx, my) tiles, one axis at a time so the player slides along
	-- walls. Walking into a door changes map.
	-- @return boolean False when the map changed and the frame must stop.
	local function slide(mx, my)
		local steps = math.max(1, math.ceil(math.max(math.abs(mx), math.abs(my)) / MAX_STEP))
		for _ = 1, steps do
			for _, move in ipairs({{mx / steps, 0}, {0, my / steps}}) do
				if move[1] ~= 0 or move[2] ~= 0 then
					local is_blocked, door = blocked(fx + move[1], fy + move[2])
					if door then
						boss.maps.change_map(door.door_prop)
						return false
					end
					if not is_blocked then
						fx, fy = fx + move[1], fy + move[2]
					end
				end
			end
		end
		return true
	end

	-- slancio --------------------------------------------------------------------

	local function gain_slancio()
		if player.slancio < SLANCIO_MAX then
			player.slancio = player.slancio + 1
			boss.effects.text("+ slancio", player.x, player.y - 1, {0.4, 0.9, 1})
		end
	end

	--- Damage of an attack: a ready critical hit doubles it and is used up.
	local function with_critical(damage)
		if crit_timer > 0 then
			crit_timer = 0
			boss.effects.text("Critico!", player.x, player.y - 1, {1, 0.6, 0.1})
			return damage * 2
		end
		return damage
	end

	--- Return the enemies close to the player that are about to strike.
	local function threats()
		local list = {}
		for _, enemy in ipairs(boss.group.enemies) do
			if not enemy.dead and enemy.winding()
				and math.abs(enemy.x - player.x) + math.abs(enemy.y - player.y) <= PERFECT_RANGE then
				table.insert(list, enemy)
			end
		end
		return list
	end

	--- Start a dash: a short burst of speed that also avoids blows.
	-- Dashing right when a nearby enemy is about to strike is a perfect dodge.
	function player.dash()
		if boss.chat.activate or dash_cooldown < DASH_COOLDOWN then return end
		local vx, vy = input()
		if vx == 0 and vy == 0 then
			vx, vy = VECTORS[direction][1], VECTORS[direction][2]
		end
		dash_x, dash_y = vx, vy
		dash_timer = DASH_TIME
		dash_cooldown = 0
		lunge = nil
		charging = false
		safe_timer = math.max(safe_timer, DASH_TIME + 0.1)

		local dodged = threats()
		if #dodged > 0 then
			-- the blows being prepared miss, wherever the dash ends
			for _, enemy in ipairs(dodged) do enemy.whiff() end
			boss.effects.text("Schivata perfetta!", player.x, player.y - 1, {0.4, 0.9, 1})
			boss.effects.slow(SLOW_TIME)
			crit_timer = CRIT_TIME
			gain_slancio()
		end
	end

	-- sword ----------------------------------------------------------------------

	--- Return the tiles swept by the sword: the one in front and the two beside
	-- it; the fendente also reaches one tile further.
	local function sword_tiles(wide)
		local vector = VECTORS[direction]
		local x, y = player.x + vector[1], player.y + vector[2]
		-- the sideways direction is the facing vector turned by 90 degrees
		local tiles = {{x, y}, {x + vector[2], y + vector[1]}, {x - vector[2], y - vector[1]}}
		if wide then table.insert(tiles, {x + vector[1], y + vector[2]}) end
		return tiles
	end

	--- Hit every enemy on a list of tiles.
	-- @return boolean Whether at least one enemy was hit.
	local function strike(tiles, damage, force, already)
		local vector = VECTORS[direction]
		local landed = false
		for _, tile in ipairs(tiles) do
			local element = boss.group.get_position(tile[1], tile[2])
			if element and element.name == "enemy" and not (already and already[element]) then
				if already then already[element] = true end
				element.hit(damage, vector[1], vector[2], force)
				landed = true
			end
		end
		return landed
	end

	local function swing()
		if sword_timer < sword_recovery then return end
		combo = combo_timer > 0 and combo + 1 or 1
		local finisher = combo == 3

		local damage = player.inventory.damage("sword")
		if finisher then damage = damage * 2 end
		-- ordinary blows stun without pushing, so the combo stays in reach;
		-- the fendente throws the enemy two tiles back
		local landed = strike(sword_tiles(finisher), with_critical(damage), finisher and 2 or 0)

		sword_timer = 0
		swing_timer, swing_wide = SWING_TIME, finisher
		if finisher then
			if landed then gain_slancio() end
			combo, combo_timer = 0, 0
			sword_recovery = FINISH_TIME
		else
			combo_timer = COMBO_WINDOW
			sword_recovery = SWORD_TIME
		end
	end

	-- bow ------------------------------------------------------------------------

	--- Shoot an arrow from a tile.
	-- @param power number 0 to 1, how far the bow was drawn.
	local function shoot(x, y, power)
		local damage = player.inventory.damage("bow") * (1 + CHARGE_BONUS * power)
		local arrow = Arrow(boss, "D0001", x, y, direction)
		arrow.damage = math.floor(with_critical(damage) + 0.5)
		if power >= 1 then
			arrow.pierce = true            -- goes through enemies
			arrow.on_hit = gain_slancio    -- once, on the first enemy
		end
		boss.group.add(arrow)
	end

	local function release_bow()
		if not charging then return end
		charging = false
		shot_timer = 0
		shoot(player.x, player.y, math.min(1, charge / CHARGE_TIME))
	end

	-- attack and weapon change -----------------------------------------------------

	--- The attack key went down: a sword blow, or the bow starts to be drawn.
	function player.attack_pressed()
		if boss.chat.activate or dash_timer > 0 then return end
		if player.inventory.hand == "sword" then
			swing()
		elseif shot_timer >= SHOT_TIME then
			charging, charge = true, 0
		end
	end

	--- The attack key went up: the arrow leaves.
	function player.attack_released()
		release_bow()
	end

	--- Change weapon. With slancio the change is an attack of its own.
	function player.swap()
		if boss.chat.activate or swap_timer < SWAP_TIME or dash_timer > 0 then return end
		swap_timer = 0
		charging = false
		combo, combo_timer = 0, 0
		local hand = player.inventory.swap_hand()

		if player.slancio < 1 then return end
		player.slancio = player.slancio - 1
		local vector = VECTORS[direction]

		if hand == "sword" then
			-- affondo: a lunge that strikes everything on its way
			boss.effects.text("Affondo!", player.x, player.y - 1, {1, 0.6, 0.1})
			dash_x, dash_y = vector[1], vector[2]
			dash_timer = DASH_TIME * 1.3
			safe_timer = math.max(safe_timer, dash_timer + 0.1)
			lunge = {hit = {}, damage = with_critical(math.floor(player.inventory.damage("sword") * 1.5))}
			swing_timer, swing_wide = dash_timer, true
		else
			-- raffica: three arrows side by side, then a leap back
			boss.effects.text("Raffica!", player.x, player.y - 1, {1, 0.6, 0.1})
			shoot(player.x, player.y, 0.4)
			for _, side in ipairs({1, -1}) do
				local x, y = player.x + vector[2] * side, player.y + vector[1] * side
				if boss.group.walkable(x, y) and boss.group.get_position(x, y) == nil then
					shoot(x, y, 0.4)
				end
			end
			dash_x, dash_y = -vector[1], -vector[2]
			dash_timer = DASH_TIME * 0.7
			safe_timer = math.max(safe_timer, dash_timer + 0.1)
			shot_timer = 0
		end
	end

	--- State of the fight for the hud.
	function player.combat()
		return {
			slancio = player.slancio,
			slancio_max = SLANCIO_MAX,
			hand = player.inventory.hand,
			sword = player.inventory.weapon("sword"),
			bow = player.inventory.weapon("bow"),
			combo = combo_timer > 0 and combo or 0,
			critical = crit_timer > 0
		}
	end

	--- Take damage from an enemy, unless a hit was taken a moment ago or the
	-- player is dashing.
	function player.hurt(damage)
		if safe_timer > 0 then return end
		safe_timer = SAFE_TIME
		rest_timer = 0
		combo, combo_timer = 0, 0
		player.inventory.attr.add_life(-damage)
		boss.effects.text("-" .. damage, player.x, player.y, {1, 0.3, 0.3})
		boss.effects.hurt()
	end

	-- update -----------------------------------------------------------------------

	function player.update(dt)
		sword_timer = sword_timer + dt
		shot_timer = shot_timer + dt
		swap_timer = swap_timer + dt
		dash_cooldown = dash_cooldown + dt
		combo_timer = math.max(0, combo_timer - dt)
		crit_timer = math.max(0, crit_timer - dt)
		swing_timer = math.max(0, swing_timer - dt)
		safe_timer = math.max(0, safe_timer - dt)

		rest_timer = rest_timer + dt
		if rest_timer >= REST_TIME then
			regen_timer = regen_timer + dt
			if regen_timer >= REGEN_TIME then
				regen_timer = 0
				player.inventory.attr.add_life(1)
			end
		end

		for i = #trail, 1, -1 do
			trail[i].time = trail[i].time - dt
			if trail[i].time <= 0 then table.remove(trail, i) end
		end

		if boss.chat.activate then
			position, frame = "stand", 1
			charging = false
			return
		end

		if charging then charge = charge + dt end

		local vx, vy, last = input()
		if last and dash_timer <= 0 then direction = last end

		local walking = vx ~= 0 or vy ~= 0
		if dash_timer > 0 then
			dash_timer = dash_timer - dt
			table.insert(trail, {x = fx, y = fy, time = 0.15})
			if not slide(dash_x * DASH_SPEED * dt, dash_y * DASH_SPEED * dt) then return end
			sync_tile()
			if lunge then
				local tiles = sword_tiles(false)
				table.insert(tiles, {player.x, player.y})
				strike(tiles, lunge.damage, 2, lunge.hit)
				if dash_timer <= 0 then lunge = nil end
			end
		elseif walking then
			local speed = charging and SPEED * DRAW_SLOWDOWN or SPEED
			if not slide(vx * speed * dt, vy * speed * dt) then return end
		end
		sync_tile()

		if walking then
			position = "walk"
			anim_timer = anim_timer + dt
			if anim_timer >= STEP_ANIM then
				anim_timer = 0
				frame = frame % 2 + 1
			end
		else
			position, frame, anim_timer = "stand", 1, STEP_ANIM
		end
	end

	-- interaction ----------------------------------------------------------------

	--- Give an item to the player.
	-- @return boolean False when the bag is full.
	function player.give(code, count)
		return player.inventory.add(code, count)
	end

	-- kept for the quests that reward `food`
	function player.add_food(code)
		return player.give(code)
	end

	function player.action()
		local element = boss.group.get_position(player.front())
		if element == nil then return end
		if element.name == "npc" then
			element.speak(player.inventory.quest_list.talk(element))
		elseif element.name == "cartel" or element.name == "door"
			or element.name == "lever" or element.name == "chest" then
			element.touch()
		end
	end

	-- draw -----------------------------------------------------------------------

	local function draw_weapon(kind, tx, ty)
		local item = player.inventory.weapon(kind)
		local sheet = boss.images[item.sheet]
		sheet.draw_image(tx * grill.tile, ty * grill.tile, sheet.quads[item.code])
	end

	function player.draw()
		local quad = spritesheet.quads["60048"][direction][position][frame]
		local vector = VECTORS[direction]

		-- fading copies left behind by a dash
		for _, ghost in ipairs(trail) do
			love.graphics.setColor(1, 1, 1, 0.35 * ghost.time / 0.15)
			spritesheet.draw_image(ghost.x * grill.tile, ghost.y * grill.tile, quad)
		end

		-- blink red while invulnerable after a hit (not during a dash)
		love.graphics.setColor(1, 1, 1)
		if safe_timer > 0 and dash_timer <= 0 and math.floor(safe_timer * 10) % 2 == 0 then
			love.graphics.setColor(1, 0.3, 0.3)
		elseif crit_timer > 0 then
			love.graphics.setColor(1, 0.85, 0.5) -- a critical hit is ready
		end
		spritesheet.draw_image(fx * grill.tile, fy * grill.tile, quad)
		love.graphics.setColor(1, 1, 1)

		if swing_timer > 0 then
			draw_weapon("sword", fx + vector[1] * 0.8, fy + vector[2] * 0.8)
			if swing_wide then
				-- the fendente shows the whole arc
				draw_weapon("sword", fx + vector[1] * 0.8 + vector[2] * 0.8, fy + vector[2] * 0.8 + vector[1] * 0.8)
				draw_weapon("sword", fx + vector[1] * 0.8 - vector[2] * 0.8, fy + vector[2] * 0.8 - vector[1] * 0.8)
			end
		end

		if charging then
			draw_weapon("bow", fx + vector[1] * 0.5, fy + vector[2] * 0.5)
			-- draw bar: white while drawing, gold when full
			local power = math.min(1, charge / CHARGE_TIME)
			local width = grill.tile - 4
			local bx, by = fx * grill.tile + 2, fy * grill.tile - 5
			love.graphics.setColor(0, 0, 0)
			love.graphics.rectangle("fill", bx, by, width, 3)
			if power >= 1 then love.graphics.setColor(1, 0.8, 0.2) else love.graphics.setColor(1, 1, 1) end
			love.graphics.rectangle("fill", bx, by, width * power, 3)
			love.graphics.setColor(1, 1, 1)
		end
	end

	return player
end

return Player
