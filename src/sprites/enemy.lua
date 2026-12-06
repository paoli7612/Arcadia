--- Hostile creature that chases and attacks the player.
-- An enemy lives in the `updater` list of its map group, so it blocks the
-- player and stops arrows like every other solid sprite.
--
-- How a fight works:
-- * next to the player the enemy winds up its attack: it turns yellow and
--   shows a "!" for WINDUP_TIME, then strikes if the player is still there.
--   Stepping away in time dodges the blow;
-- * a hit stuns the enemy for a moment; the strongest blows also push it back;
-- * an enemy that is already winding up cannot be stunned or pushed.
-- @module sprites/enemy

local STEP_TIME = 0.45    -- seconds between two steps
local ATTACK_TIME = 1.0   -- seconds between two attacks
local WINDUP_TIME = 0.4   -- warning before the blow lands
local STUN_TIME = 0.25    -- pause after being hit
local REACT_TIME = 0.15   -- pause between reaching the player and winding up
local FLASH_TIME = 0.15   -- seconds the sprite stays red after a hit

local RAGE_STEP_TIME = 0.28 -- a boss in a rage walks faster

local met = {} -- bosses that already said their intro in this session

local function sign(n)
	if n > 0 then return 1 elseif n < 0 then return -1 end
	return 0
end

--- Create one enemy.
-- @param boss table Main game context.
-- @param properties table Entry of `enemies/<map>.lua`: `code`, `coord_x`,
-- `coord_y` and the optional `life`, `damage`, `exp`, `money`, `sight`,
-- `leash` and `food` (code of the item it may drop). For the enemies of the
-- story: `nickname` (name), `boss` (life bar on screen), `rage` (faster
-- under half life), `intro` (lines said when it first sees the player),
-- `outro` (lines said when defeated), `choice` (question asked after the
-- outro: a list of `{label, flag, chat, money, items}`), `once` (flag set
-- when defeated: it never comes back), `only_if` / `unless` (it exists only
-- with / without that flag).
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
		boss = properties.boss,
		display = properties.nickname or "Nemico",
		life_max = properties.life or 30,
		exp = properties.exp or 15,
		money = properties.money or 0
	}

	local direction, ix, iy
	local state, state_timer           -- "idle", "windup" or "stun"
	local step_timer, attack_timer, flash
	local step_time = STEP_TIME

	local function quest_list() return boss.player.inventory.quest_list end

	--- Tell whether the story keeps this enemy out of the map.
	function enemy.absent()
		if not boss.player then return false end
		local done = quest_list().is_completed
		if properties.only_if and not done(properties.only_if) then return true end
		if properties.unless and done(properties.unless) then return true end
		if properties.once and done(properties.once) then return true end
		return false
	end

	--- Bring the enemy back to its starting tile with full life.
	function enemy.reset()
		enemy.x, enemy.y = home_x, home_y
		enemy.life = enemy.life_max
		enemy.dead = false
		direction = "down"
		ix, iy = enemy.x * grill.tile, enemy.y * grill.tile
		state, state_timer = "idle", 0
		step_timer, attack_timer, flash = 0, ATTACK_TIME, 0
		step_time = STEP_TIME
		enemy.awake = false -- true once it has noticed the player
		enemy.raging = false
	end
	enemy.reset()

	local function face(dx, dy)
		if dx > 0 then direction = "right"
		elseif dx < 0 then direction = "left"
		elseif dy > 0 then direction = "down"
		elseif dy < 0 then direction = "up" end
	end

	local function free(x, y)
		if not enemy.group.walkable(x, y) then return false end
		if math.abs(x - home_x) > leash or math.abs(y - home_y) > leash then return false end
		if boss.player.occupies(x, y) then return false end
		return enemy.group.get_position(x, y) == nil
	end

	local function distance()
		return math.abs(boss.player.x - enemy.x) + math.abs(boss.player.y - enemy.y)
	end

	local function try_step(dx, dy)
		if dx == 0 and dy == 0 then return false end
		face(dx, dy)
		if not free(enemy.x + dx, enemy.y + dy) then return false end
		enemy.x, enemy.y = enemy.x + dx, enemy.y + dy
		return true
	end

	--- Decide what to do on a step tick: wind up, chase or wander.
	local function think()
		local dx = boss.player.x - enemy.x
		local dy = boss.player.y - enemy.y
		local gap = math.abs(dx) + math.abs(dy)

		if gap == 1 then
			face(dx, dy)
			if attack_timer >= ATTACK_TIME then
				state, state_timer = "windup", WINDUP_TIME
			end
		elseif gap <= sight then
			-- close the longer gap first, fall back to the other axis
			if math.abs(dx) >= math.abs(dy) then
				if not try_step(sign(dx), 0) then try_step(0, sign(dy)) end
			else
				if not try_step(0, sign(dy)) then try_step(sign(dx), 0) end
			end
			-- just reached the player: react quickly instead of waiting a full step
			if distance() == 1 then step_timer = step_time - REACT_TIME end
		elseif love.math.random(3) == 1 then
			local steps = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}}
			local step = steps[love.math.random(4)]
			try_step(step[1], step[2])
		end
	end

	--- Take damage; the player is rewarded when the enemy dies.
	-- @param amount number Life points to remove.
	-- @param push_x number Optional knockback direction (sword hits).
	-- @param push_y number Optional knockback direction (sword hits).
	-- @param force number Tiles of knockback (default 1, 0 only stuns).
	function enemy.hit(amount, push_x, push_y, force)
		if enemy.dead then return end
		enemy.life = enemy.life - amount
		flash = FLASH_TIME
		boss.effects.text("-" .. amount, enemy.x, enemy.y, {1, 0.9, 0.3})

		if enemy.life <= 0 then
			enemy.dead = true
			local attr = boss.player.inventory.attr
			attr.add_exp(enemy.exp)
			attr.add_money(enemy.money)
			boss.effects.text("+" .. enemy.exp .. " exp", enemy.x, enemy.y - 1, {0.75, 0.5, 1})
			boss.player.inventory.quest_list.kill(boss.name_map)
			-- one enemy out of three drops something to eat
			if love.math.random(3) == 1 then boss.player.give(properties.food or "A0015") end
			if properties.once then quest_list().set_flag(properties.once) end
			enemy.farewell()
			return
		end

		if properties.rage and not enemy.raging and enemy.life <= enemy.life_max / 2 then
			enemy.raging = true
			step_time = RAGE_STEP_TIME
			boss.effects.text("Furia!", enemy.x, enemy.y - 1, {1, 0.4, 0.2})
		end

		-- an enemy that is already striking holds its ground, unless the blow
		-- is a strong one (the fendente and the lunge break its guard)
		if state == "windup" and (force or 1) < 2 then return end
		state, state_timer = "stun", STUN_TIME
		if push_x then
			for _ = 1, force or 1 do
				if not free(enemy.x + push_x, enemy.y + push_y) then break end
				enemy.x, enemy.y = enemy.x + push_x, enemy.y + push_y
			end
		end
	end

	--- Last words of a defeated enemy of the story, and its question if any.
	function enemy.farewell()
		local choice = properties.choice
		local function answer(index)
			local option = choice[index]
			if option.flag then quest_list().set_flag(option.flag) end
			if option.money then boss.player.inventory.attr.add_money(option.money) end
			for _,code in ipairs(option.items or {}) do boss.player.give(code) end
			boss.chat.say(enemy.display, option.chat)
		end
		if choice then
			local labels = {}
			for _,option in ipairs(choice) do table.insert(labels, option.label) end
			boss.chat.ask(enemy.display, properties.outro or {}, labels, answer)
		elseif properties.outro then
			boss.chat.say(enemy.display, properties.outro)
		end
	end

	--- Make the blow being prepared miss (the player dodged it perfectly).
	function enemy.whiff()
		if state ~= "windup" then return end
		state = "idle"
		attack_timer = 0
		step_timer = 0
		boss.effects.text("mancato", enemy.x, enemy.y, {0.8, 0.8, 0.8})
	end

	--- Tell whether the enemy is about to strike (the yellow warning).
	function enemy.winding()
		return state == "windup"
	end

	function enemy.update(dt)
		flash = math.max(0, flash - dt)
		if enemy.absent() then
			enemy.dead = true -- leaves the map; group.respawn asks again
			return
		end
		if boss.chat.activate then return end

		if not enemy.awake and distance() <= sight then
			enemy.awake = true
			if properties.intro and not met[properties] then
				met[properties] = true
				boss.chat.say(enemy.display, properties.intro)
				return
			end
		end

		attack_timer = attack_timer + dt

		if state == "windup" then
			state_timer = state_timer - dt
			if state_timer <= 0 then
				state = "idle"
				attack_timer = 0
				step_timer = 0
				if distance() == 1 then
					boss.player.hurt(damage)
				else
					boss.effects.text("mancato", enemy.x, enemy.y, {0.8, 0.8, 0.8})
				end
			end
		elseif state == "stun" then
			state_timer = state_timer - dt
			if state_timer <= 0 then
				state = "idle"
				step_timer = step_time -- move again right away
			end
		else
			step_timer = step_timer + dt
			if step_timer >= step_time then
				step_timer = 0
				think()
			end
		end

		-- slide the drawn position towards the logical tile
		local mx, my = enemy.x * grill.tile, enemy.y * grill.tile
		local move = speed * dt
		if state == "stun" then move = move * 2 end -- knockback is quick
		if math.abs(mx - ix) <= move then ix = mx else ix = ix + sign(mx - ix) * move end
		if math.abs(my - iy) <= move then iy = my else iy = iy + sign(my - iy) * move end
	end

	function enemy.draw()
		if enemy.absent() then return end
		if flash > 0 then love.graphics.setColor(1, 0.3, 0.3)
		elseif state == "windup" then love.graphics.setColor(1, 0.9, 0.35) end
		spritesheet.draw_image(ix, iy, spritesheet.quads[properties.code][direction]["stand"][1])
		love.graphics.setColor(1, 1, 1)

		if state == "windup" then
			love.graphics.setColor(0, 0, 0)
			love.graphics.print("!", ix + grill.tile / 2 - 1, iy - 19, 0, 1.3, 1.3)
			love.graphics.setColor(1, 0.85, 0.2)
			love.graphics.print("!", ix + grill.tile / 2 - 2, iy - 20, 0, 1.3, 1.3)
			love.graphics.setColor(1, 1, 1)
		end

		if enemy.life < enemy.life_max then
			local width = grill.tile - 4
			love.graphics.setColor(0, 0, 0)
			love.graphics.rectangle("fill", ix + 2, iy - 6, width, 4)
			love.graphics.setColor(0.9, 0.15, 0.15)
			love.graphics.rectangle("fill", ix + 2, iy - 6, width * math.max(0, enemy.life) / enemy.life_max, 4)
			love.graphics.setColor(1, 1, 1)
		end
	end

	return enemy
end

return Enemy
