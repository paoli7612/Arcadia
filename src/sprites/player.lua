--- The player: movement on the tile grid, combat and interaction.
--
-- Movement rules:
-- * the last arrow key pressed wins, so changing direction is immediate;
-- * a short tap on an arrow turns the player without moving, which is how
--   you aim the sword or the bow at something next to you;
-- * only floor tiles can be walked on.
-- @module sprites/player

local Inventory = require("inventory")
local Arrow = require("sprites/arrow")

local VECTORS = {
	right = {1, 0},
	left = {-1, 0},
	up = {0, -1},
	down = {0, 1}
}

local TURN_TIME = 0.09    -- seconds an arrow must be held before walking after a turn
local STEP_ANIM = 0.14    -- seconds between two walk frames
local SHOT_TIME = 0.4     -- between two arrows
local SWORD_TIME = 0.45   -- between two sword swings
local SWING_TIME = 0.15   -- how long the swing stays on screen
local SAFE_TIME = 0.8     -- invulnerability after a hit
local REST_TIME = 5       -- seconds without hits before life starts to recover
local REGEN_TIME = 1      -- seconds for each recovered life point

local function Player(boss)
	local grill = boss.grill
	local spritesheet = boss.images["npc"]
	local speed = grill.tile * 6 -- pixels per second

	local player = {
		name = "player",
		x = 0, y = 0,
		dx = 0, dy = 0,
		inventory = Inventory(boss)
	}

	local direction = "down"
	local position = "stand"
	local frame = 1
	local ix, iy = 0, 0       -- drawn position in pixels
	local moving = false      -- sliding towards the tile (player.x, player.y)
	local held = {}           -- arrow keys held down, most recent last
	local turn_timer = 0
	local anim_timer = 0
	local shot_timer, sword_timer, swing_timer, safe_timer = SHOT_TIME, SWORD_TIME, 0, 0
	local rest_timer, regen_timer = 0, 0

	--- Put the player on a tile, standing still.
	function player.reset_coord(x,y)
		player.x = x
		player.y = y
		ix = player.x * grill.tile
		iy = player.y * grill.tile
		moving = false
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

	-- movement -----------------------------------------------------------------

	--- Tell the player that a key was pressed (called by love.keypressed).
	function player.keypressed(key)
		if not VECTORS[key] then return end
		for i = #held, 1, -1 do
			if held[i] == key then table.remove(held, i) end
		end
		table.insert(held, key)
	end

	--- Return the arrow key that decides the direction: the last one pressed
	-- that is still held down.
	local function wanted()
		for i = #held, 1, -1 do
			if not love.keyboard.isDown(held[i]) then table.remove(held, i) end
		end
		-- keys pressed while a dialog or a menu had the keyboard
		for key in pairs(VECTORS) do
			if love.keyboard.isDown(key) then
				local known = false
				for _,name in ipairs(held) do
					if name == key then known = true end
				end
				if not known then table.insert(held, key) end
			end
		end
		return held[#held]
	end

	--- Try to start a step in a direction.
	-- @return boolean Whether the player started moving.
	local function step(want)
		local vector = VECTORS[want]
		direction = want
		player.dx, player.dy = vector[1], vector[2]

		-- collide also walks through doors: the map may change here
		local map = boss.name_map
		if boss.group.collide(player) or boss.name_map ~= map then return false end
		if not boss.group.walkable(player.x + player.dx, player.y + player.dy) then return false end

		player.x = player.x + player.dx
		player.y = player.y + player.dy
		moving = true
		return true
	end

	local function move(dt)
		local budget = speed * dt
		local arrived = false

		-- two passes: finish the current step, then start the next one with the
		-- distance left over, so holding a key gives a smooth walk
		for _ = 1, 2 do
			if moving then
				local mx, my = player.x * grill.tile, player.y * grill.tile
				local distance = math.abs(mx - ix) + math.abs(my - iy)
				if distance > budget then
					if ix < mx then ix = ix + budget elseif ix > mx then ix = ix - budget end
					if iy < my then iy = iy + budget elseif iy > my then iy = iy - budget end
					return
				end
				ix, iy = mx, my
				budget = budget - distance
				moving = false
				arrived = true
			end

			local want = wanted()
			if not want then return end

			-- standing still and facing elsewhere: turn first, walk only if the
			-- key stays down
			if not arrived and want ~= direction then
				direction = want
				turn_timer = TURN_TIME
				return
			end
			if turn_timer > 0 then return end
			if not step(want) then return end
		end
	end

	function player.update(dt)
		shot_timer = shot_timer + dt
		sword_timer = sword_timer + dt
		swing_timer = math.max(0, swing_timer - dt)
		safe_timer = math.max(0, safe_timer - dt)
		turn_timer = math.max(0, turn_timer - dt)

		rest_timer = rest_timer + dt
		if rest_timer >= REST_TIME then
			regen_timer = regen_timer + dt
			if regen_timer >= REGEN_TIME then
				regen_timer = 0
				player.inventory.attr.add_life(1)
			end
		end

		if boss.chat.activate then
			position, frame = "stand", 1
			return
		end

		move(dt)

		if moving then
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

	-- combat -------------------------------------------------------------------

	--- Take damage from an enemy, unless a hit was taken a moment ago.
	function player.hurt(damage)
		if safe_timer > 0 then return end
		safe_timer = SAFE_TIME
		rest_timer = 0
		player.inventory.attr.add_life(-damage)
		boss.effects.text("-" .. damage, player.x, player.y, {1, 0.3, 0.3})
		boss.effects.hurt()
	end

	--- Swing the sword: hits the enemy on the tile in front of the player and
	-- pushes it one tile back.
	function player.attack()
		if boss.chat.activate or sword_timer < SWORD_TIME then return end
		sword_timer = 0
		swing_timer = SWING_TIME
		local element = boss.group.get_position(player.front())
		if element and element.name == "enemy" then
			local vector = VECTORS[direction]
			element.hit(player.inventory.damage("sword"), vector[1], vector[2])
		end
	end

	--- Shoot an arrow with the equipped bow.
	function player.shot()
		if boss.chat.activate or shot_timer < SHOT_TIME then return end
		shot_timer = 0
		local arrow = Arrow(boss, "D0001", player.x, player.y, direction)
		arrow.damage = player.inventory.damage("bow")
		boss.group.add(arrow)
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

	function player.draw()
		-- blink red while invulnerable after a hit
		if safe_timer > 0 and math.floor(safe_timer * 10) % 2 == 0 then
			love.graphics.setColor(1, 0.3, 0.3)
		end
		spritesheet.draw_image(ix,iy, spritesheet.quads["60048"][direction][position][frame])
		love.graphics.setColor(1, 1, 1)

		if swing_timer > 0 then
			local x, y = player.front()
			local sword = player.inventory.weapon("sword")
			local sheet = boss.images[sword.sheet]
			sheet.draw_image(x * grill.tile, y * grill.tile, sheet.quads[sword.code])
		end
	end

	return player
end

return Player
