--- Hostile creature that chases and attacks the player.
-- An enemy lives in the `updater` list of its map group, so it blocks the
-- player and stops arrows like every other solid sprite.
-- @module sprites/enemy

local STEP_TIME = 0.45   -- seconds between two steps
local ATTACK_TIME = 1.0  -- seconds between two attacks
local FLASH_TIME = 0.15  -- seconds the sprite stays red after a hit

local function sign(n)
	if n > 0 then return 1 elseif n < 0 then return -1 end
	return 0
end

--- Create one enemy.
-- @param boss table Main game context.
-- @param properties table Entry of `enemies/<map>.lua`: `code`, `coord_x`,
-- `coord_y` and the optional `life`, `damage`, `exp`, `money`, `sight`, `leash`.
-- @return table The enemy sprite.
local function Enemy(boss, properties)
	local grill = boss.grill
	local spritesheet = boss.images["npc"]

	local home_x, home_y = properties.coord_x, properties.coord_y
	local sight = properties.sight or 6   -- tiles: how far it notices the player
	local leash = properties.leash or 8   -- tiles: how far it leaves its home
	local damage = properties.damage or 10
	local speed = grill.tile * 4          -- pixels per second

	local enemy = {
		name = "enemy",
		life_max = properties.life or 30,
		exp = properties.exp or 15,
		money = properties.money or 0
	}

	local direction, ix, iy
	local step_timer, attack_timer, flash

	--- Bring the enemy back to its starting tile with full life.
	function enemy.reset()
		enemy.x, enemy.y = home_x, home_y
		enemy.life = enemy.life_max
		enemy.dead = false
		direction = "down"
		ix, iy = enemy.x * grill.tile, enemy.y * grill.tile
		step_timer, attack_timer, flash = 0, ATTACK_TIME, 0
	end
	enemy.reset()

	local function face(dx, dy)
		if dx > 0 then direction = "right"
		elseif dx < 0 then direction = "left"
		elseif dy > 0 then direction = "down"
		elseif dy < 0 then direction = "up" end
	end

	local function free(x, y)
		if x < 0 or y < 0 or x >= grill.tile_w or y >= grill.tile_h then return false end
		if math.abs(x - home_x) > leash or math.abs(y - home_y) > leash then return false end
		if boss.player.x == x and boss.player.y == y then return false end
		return enemy.group.get_position(x, y) == nil
	end

	local function try_step(dx, dy)
		if dx == 0 and dy == 0 then return false end
		face(dx, dy)
		if not free(enemy.x + dx, enemy.y + dy) then return false end
		enemy.x, enemy.y = enemy.x + dx, enemy.y + dy
		return true
	end

	--- Decide what to do on a step tick: attack, chase or wander.
	local function think()
		local dx = boss.player.x - enemy.x
		local dy = boss.player.y - enemy.y
		local distance = math.abs(dx) + math.abs(dy)

		if distance == 1 then
			face(dx, dy)
			if attack_timer >= ATTACK_TIME then
				attack_timer = 0
				boss.player.hurt(damage)
			end
		elseif distance <= sight then
			-- close the longer gap first, fall back to the other axis
			if math.abs(dx) >= math.abs(dy) then
				if not try_step(sign(dx), 0) then try_step(0, sign(dy)) end
			else
				if not try_step(0, sign(dy)) then try_step(sign(dx), 0) end
			end
		elseif love.math.random(3) == 1 then
			local steps = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}}
			local step = steps[love.math.random(4)]
			try_step(step[1], step[2])
		end
	end

	--- Take damage; the player is rewarded when the enemy dies.
	-- @param amount number Life points to remove.
	function enemy.hit(amount)
		if enemy.dead then return end
		enemy.life = enemy.life - amount
		flash = FLASH_TIME
		if enemy.life <= 0 then
			enemy.dead = true
			local attr = boss.player.inventory.attr
			attr.add_exp(enemy.exp)
			attr.add_money(enemy.money)
			-- one enemy out of three drops something to eat
			if love.math.random(3) == 1 then boss.player.add_food(properties.food or "A0001") end
		end
	end

	function enemy.update(dt)
		flash = math.max(0, flash - dt)
		if boss.chat.activate then return end

		attack_timer = attack_timer + dt
		step_timer = step_timer + dt
		if step_timer >= STEP_TIME then
			step_timer = 0
			think()
		end

		-- slide the drawn position towards the logical tile
		local mx, my = enemy.x * grill.tile, enemy.y * grill.tile
		local move = speed * dt
		if math.abs(mx - ix) <= move then ix = mx else ix = ix + sign(mx - ix) * move end
		if math.abs(my - iy) <= move then iy = my else iy = iy + sign(my - iy) * move end
	end

	function enemy.draw()
		if flash > 0 then love.graphics.setColor(1, 0.3, 0.3) end
		spritesheet.draw_image(ix, iy, spritesheet.quads[properties.code][direction]["stand"][1])
		love.graphics.setColor(1, 1, 1)

		if enemy.life < enemy.life_max then
			local width = grill.tile - 4
			love.graphics.setColor(0, 0, 0)
			love.graphics.rectangle("fill", ix + 2, iy - 6, width, 4)
			love.graphics.setColor(0.9, 0.15, 0.15)
			love.graphics.rectangle("fill", ix + 2, iy - 6, width * enemy.life / enemy.life_max, 4)
			love.graphics.setColor(1, 1, 1)
		end
	end

	return enemy
end

return Enemy
