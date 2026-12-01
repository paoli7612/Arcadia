-- chest.lua

local Items = require("items")

function Chest(boss,properties, name_map)

	local grill = boss.grill
	local spritesheet = boss.images["chest"]

	local time = 0
	local frame = 1
	local speed = 0.05
	local dframe = 1
	local activate = false -- locale: ogni cassa ha la propria animazione

	local chest = {
    name = "chest",
		x = properties.coord_x,
		y = properties.coord_y
	}

	local function get_data_sheet(name_map)
		local data_list = require("datasheets/" .. name_map)
		for i,datasheet in ipairs(data_list) do
			if datasheet.name == properties.datasheet
			then return datasheet end
		end
	end

	local datasheet = get_data_sheet(name_map)

	function chest.draw()
		spritesheet.draw_image(chest.x*grill.tile,chest.y*grill.tile,spritesheet.quads[properties.code][frame])
	end

	function chest.touch()
		if not datasheet.unlocked then
			boss.chat.write("Cassa",datasheet.message.lock)
			boss.chat.show()
			return
		end

		activate = true
		dframe = 1

		-- the content (item codes in `contenent`) is given only once
		local inventory = boss.player.inventory
		local content = datasheet.contenent or {}
		local lines = datasheet.message.open
		if #content > 0 then
			if inventory.is_opened(name_map, datasheet.name) then
				lines = {"La cassa e' vuota."}
			else
				lines = {}
				for _,code in ipairs(content) do
					if boss.player.give(code) then
						table.insert(lines, "Hai trovato: " .. Items.get(code).name)
					end
				end
				table.insert(lines, "Premi I per aprire lo zaino.")
				inventory.set_opened(name_map, datasheet.name)
			end
		end
		boss.chat.write("Cassa",lines)
		boss.chat.show()
	end

  function chest.update(dt)
		if activate then
			time = time + dt
			if time > speed then
				frame = (frame + dframe)
	      if frame == 3 then dframe = -1 end
				if frame == 0 then
					activate = false
					frame = 1
				end
				time = 0
			end
		end
	end

	return chest
end

return Chest
