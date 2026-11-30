-- player.lua

Inventory = require("inventory")

Food = require("sprites/items/food")
Sword = require("sprites/items/sword")
Bow = require("sprites/items/bow")
Arrow = require("sprites/arrow")

function Player(boss)
	local spritesheet = boss.images["npc"]

	local direction = "down"
	local position = "stand"
	local frame = 1

	local player = {
		name = "player",
		inventory = Inventory(boss)
	}
	-- posizione in pixel: locale, altrimenti altri moduli possono sovrascriverla
	local ix, iy = 0, 0
	function player.reset_coord(x,y)
		player.x = x
		player.y = y
		ix = player.x * boss.grill.tile
		iy = player.y * boss.grill.tile
	end

	local speed = boss.grill.tile * 7.5 -- pixels per second
	local moving = true

	-- combat timers, in seconds
	local SHOT_TIME = 0.4     -- between two arrows
	local SWORD_TIME = 0.5    -- between two sword swings
	local SWING_TIME = 0.15   -- how long the swing stays on screen
	local SAFE_TIME = 0.8     -- invulnerability after a hit
	local shot_timer, sword_timer, swing_timer, safe_timer = SHOT_TIME, SWORD_TIME, 0, 0
	local sword = Sword(boss, "B0001")

	-- life comes back slowly when no enemy has hit the player for a while
	local REST_TIME = 5       -- seconds without hits before recovering
	local REGEN_TIME = 1      -- seconds for each recovered life point
	local rest_timer, regen_timer = 0, 0

	-- starter bow
	b = Bow(boss,"C0002")
	player.inventory.add(b)
	player.inventory.equip(b)

	function player.add_food(code)
		player.inventory.add(Food(boss,code))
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
			sword.draw(x, y)
		end
		player.inventory.draw()
	end

	--- Return the tile in front of the player.
	function player.front()
		local x, y = player.x, player.y
		if direction == "right" then x = x+1
		elseif direction == "left" then x = x-1
		elseif direction == "up" then y = y-1
		elseif direction == "down" then y = y+1 end
		return x, y
	end

	--- Take damage from an enemy, unless a hit was taken a moment ago.
	function player.hurt(damage)
		if safe_timer > 0 then return end
		safe_timer = SAFE_TIME
		rest_timer = 0
		player.inventory.attr.add_life(-damage)
	end

	--- Swing the sword: hits the enemy on the tile in front of the player.
	function player.attack()
		if boss.chat.activate or sword_timer < SWORD_TIME then return end
		sword_timer = 0
		swing_timer = SWING_TIME
		local element = boss.group.get_position(player.front())
		if element and element.name == "enemy" then element.hit(15) end
	end


	function player.update(dt)
		shot_timer = shot_timer + dt
		sword_timer = sword_timer + dt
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

		local step = speed * dt
		if not boss.chat.activate then
			if moving then
				mx = player.x*boss.grill.tile
				my = player.y*boss.grill.tile
				if (math.abs(mx-ix) < step) then ix = mx end
				if (math.abs(my-iy) < step) then iy = my end
				if ix < mx then	ix = ix + step
				elseif ix > mx  then	ix = ix - step
				elseif iy < my then	iy = iy + step
				elseif iy > my then	iy = iy - step
				else moving = false end
			end
			if not moving then move() end
		end
	end

	function player.shot()
		if boss.chat.activate or shot_timer < SHOT_TIME then return end
		shot_timer = 0
		local a = Arrow(boss, "D0001", player.x, player.y, direction)
		boss.group.add(a)
	end

	function player.action()
		x = player.x
		y = player.y
		if direction == "right" then x = x+1
		elseif direction == "left" then x = x-1
		elseif direction == "up" then y = y-1
		elseif direction == "down" then y = y+1 end
		element = boss.group.get_position(x,y)
		if not(element == nil) then
			if element.name == "npc" then
				text = boss.player.inventory.quest_list.talk(element)
				element.speak(text)
			end
			if element.name == "cartel" then element.touch() end
			if element.name == "door" then element.touch() end
			if element.name == "lever" then element.touch() end
			if element.name == "chest" then element.touch() end
		end
	end

	function move()
		player.dx, player.dy = 0,0
		position = "walk"
		if love.keyboard.isDown("right") then
			player.dx = 1
			direction = "right"
		elseif love.keyboard.isDown("left") then
			player.dx = -1
			direction = "left"
		elseif love.keyboard.isDown("up") then
			player.dy = -1
			direction = "up"
		elseif love.keyboard.isDown("down") then
			player.dy = 1
			direction = "down"
		else
			position = "stand"
		end

		-- control coord for write maps

		if not boss.group.collide(player) then
			player.x = player.x + player.dx
			player.y = player.y + player.dy
			moving = true
		end

		if position == "walk" then
			frame = (frame + 1)
			if frame == 3 then frame = 1 end
		else frame = 1 end
	end

	return player
end

return Player
