--- A person of the world: talks, gives quests, asks to choose, sells things.
--
-- What a person says is in descriptions/<nickname>.lua:
-- * `quests`: offered in order. A quest with `requires` waits for that quest
--   (or flag) to be completed. Kinds of quest:
--     - normal: `chat.start` when given, `chat.state` while its `purpose` is
--       not done, `chat.quit` and the `reward` at the end;
--     - `instant = true`: nothing to do, start and end in one conversation;
--     - `choice = {{label, flag, chat, reward, fight}, ...}`: after
--       `chat.start` the player picks an answer. Its `flag` is remembered
--       (flags are saved with the completed quests), `fight = true` wakes the
--       enemies that were waiting for that flag;
--     - `finale = {title, lines}`: closing screen shown after the last line.
-- * `shop = {{code, price}, ...}`: things sold when there is no quest to
--   talk about;
-- * `speak`: random lines;
-- * `only_if` / `unless`: the person exists only with / without that flag
--   (the map can say the same in the npc entry).
-- @module sprites/npc

local Items = require("items")

function Npc(boss,properties,name_map)
	local grill = boss.grill
	local spritesheet = boss.images["npc"]
	local time = 0
	local direction = "down"

	local allow_x = {max = properties.coord_x + (properties.allow_x or 0),
									min = properties.coord_x - (properties.allow_x or 0)}
	local allow_y = {max = properties.coord_y + (properties.allow_y or 0),
									min = properties.coord_y - (properties.allow_y or 0)}

	local npc = {
    name = "npc",
		name_map = name_map,
		x = properties.coord_x,
		y = properties.coord_y,
		nickname = properties.nickname,
		current_quest = false,
		chat_random = true
	}
	local ix = npc.x * grill.tile
	local iy = npc.y * grill.tile
	local speed = grill.tile * 5.5 -- pixels per second
	npc.description = require("../descriptions/" .. properties.nickname)
	-- name shown in dialogs and in the quest log
	npc.display = npc.description.display or npc.nickname

	local only_if = properties.only_if or npc.description.only_if
	local unless = properties.unless or npc.description.unless

	local function quest_list() return boss.player.inventory.quest_list end

	--- Tell whether the story has taken this person away from the map.
	function npc.absent()
		if not boss.player then return false end
		if only_if and not quest_list().is_completed(only_if) then return true end
		if unless and quest_list().is_completed(unless) then return true end
		return false
	end

	function npc.draw()
		if npc.absent() then return end
		spritesheet.draw_image(ix,iy,spritesheet.quads[properties.code][direction]["stand"][1])
	end

	--- Give money, experience and items.
	local function give_reward(reward)
		if not reward then return end
		local attr = boss.player.inventory.attr
		if reward.exp then attr.add_exp(reward.exp) end
		if reward.money then
			attr.add_money(reward.money)
			boss.effects.text("+ " .. reward.money .. " monete", boss.player.x, boss.player.y - 2, {1, 0.9, 0.3})
		end
		if reward.food then boss.player.add_food(reward.food) end
		-- `items`: list of item codes (weapons or food)
		for _,code in ipairs(reward.items or {}) do
			boss.player.give(code)
			boss.effects.text("+ " .. Items.get(code).name, boss.player.x, boss.player.y - 1, {0.6, 1, 0.6})
		end
	end

	local function mark_completed(quest)
		for _,other in ipairs(npc.description.quests) do
			if other.name == quest.name then other.completed = true end
		end
	end

	--- Close a quest: last words, reward and, if it has one, the finale.
	-- @param before table Optional lines said before the closing ones.
	local function finish(quest, before)
		local lines = {}
		for _,line in ipairs(before or {}) do table.insert(lines, line) end
		for _,line in ipairs(quest.chat.quit) do table.insert(lines, line) end
		mark_completed(quest)
		quest_list().del(quest.name)
		give_reward(quest.reward)
		npc.current_quest = false
		boss.chat.say(npc.display, lines, function()
			if quest.finale then boss.finale = quest.finale end
		end)
	end

	local function is_done(quest)
		for _,mission in ipairs(quest.purpose.mission) do
			if quest_list().is_completed(mission.quest) then mission.completed = true end
			if not mission.completed then return false end
		end
		for _,talk in ipairs(quest.purpose.talk) do
			if not talk.completed then return false end
		end
		for _,kill in ipairs(quest.purpose.kill or {}) do
			if not kill.completed then return false end
		end
		return true
	end

	--- Ask the question of a choice quest and apply the answer.
	local function ask(quest)
		local labels = {}
		for _,option in ipairs(quest.choice) do table.insert(labels, option.label) end
		boss.chat.ask(npc.display, quest.chat.start, labels, function(index)
			local option = quest.choice[index]
			mark_completed(quest)
			quest_list().del(quest.name)
			if option.flag then quest_list().set_flag(option.flag) end
			give_reward(option.reward)
			boss.chat.say(npc.display, option.chat, function()
				-- whoever was waiting for this answer steps in
				if option.fight then boss.group.respawn() end
			end)
		end)
	end

	--- Offer the things on sale; the greeting is one of the random lines.
	local function open_shop()
		local shop = npc.description.shop
		local attr = boss.player.inventory.attr
		local labels = {}
		for _,entry in ipairs(shop) do
			table.insert(labels, Items.get(entry.code).name .. "  -  " .. entry.price .. " monete")
		end
		table.insert(labels, "Niente, grazie")
		local greeting = {}
		local speak = npc.description.speak
		for _,line in ipairs(speak[math.random(1, #speak)]) do table.insert(greeting, line) end
		table.insert(greeting, "Cosa ti serve? Hai " .. attr.money .. " monete.")
		boss.chat.ask(npc.display, greeting, labels, function(index)
			local entry = shop[index]
			if not entry then return end
			local item = Items.get(entry.code)
			if attr.money < entry.price then
				boss.chat.say(npc.display, {"Ti mancano " .. (entry.price - attr.money) .. " monete. Torna quando le avrai."})
			elseif not boss.player.give(entry.code) then
				boss.chat.say(npc.display, {"Hai lo zaino pieno: liberati di qualcosa e torna."})
			else
				attr.add_money(-entry.price)
				boss.effects.text("+ " .. item.name, boss.player.x, boss.player.y - 1, {0.6, 1, 0.6})
				boss.chat.say(npc.display, {"Ecco: " .. item.name .. ". Premi I per aprire lo zaino."})
			end
		end)
	end

	function npc.speak(text)
		-- lines of a talk objective of some active quest
		if not (text == nil) then
			boss.chat.say(npc.display,text)
			return
		end

		-- a quest of this person is active: closed if done, else a reminder
		if not(npc.current_quest == false) then
			if is_done(npc.current_quest) then
				finish(npc.current_quest)
			else
				boss.chat.say(npc.display,npc.current_quest.chat.state)
			end
			return
		end

		-- the next quest this person can give
		for i,quest in ipairs(npc.description.quests) do
			-- a quest with `requires` is offered only after that quest is completed
			local unlocked = quest.requires == nil or quest_list().is_completed(quest.requires)
			if quest.completed == false and quest_list().is_completed(quest.name) then
				quest.completed = true -- done in a previous session
			end
			if quest.completed == false and unlocked then
				if quest.choice then
					ask(quest)
				elseif quest.instant then
					finish(quest, quest.chat.start)
				else
					npc.current_quest = quest
					quest_list().add(npc, quest)
					boss.chat.say(npc.display,quest.chat.start)
				end
				return
			end
		end

		if npc.description.shop then
			open_shop()
			return
		end

		-- Chat random
		local speak = npc.description.speak
		boss.chat.say(npc.display, speak[math.random(1, #speak)])
	end

	function npc.update(dt)
		if npc.absent() then return end
		if not boss.chat.activate then
			npc.dx, npc.dy = 0,0
			time = time + dt
			if time > (1 + math.random()) then
				local p = love.math.random(6) -- 1 stop 2 right 3 left 4 up 5 down 6 stop
				if p == 2 and npc.x + 1 <= allow_x.max then
						npc.dx = 1
						direction = "right"
				elseif p == 3 and npc.x - 1 >= allow_x.min then
						npc.dx = -1
						direction = "left"
				elseif p == 4 and npc.y + 1 <= allow_y.max then
						npc.dy = 1
						direction = "down"
				elseif p == 5 and npc.y - 1 >= allow_y.min then
						npc.dy = -1
						direction = "up"
				end

				if not boss.player.occupies(npc.x + npc.dx, npc.y + npc.dy) then
					npc.x = npc.x + npc.dx
					npc.y = npc.y + npc.dy
				end

				time = 0
			end

			local mx = npc.x*grill.tile
			local my = npc.y*grill.tile
			local step = speed * dt
			if (math.abs(mx-ix) < step) then ix = mx end
			if (math.abs(my-iy) < step) then iy = my end
			if ix < mx then	ix = ix + step	end
			if ix > mx then	ix = ix - step	end
			if iy < my then	iy = iy + step	end
			if iy > my then	iy = iy - step	end
		end
	end

	return npc
end

return Npc
