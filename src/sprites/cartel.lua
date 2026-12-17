-- cartel.lua

function Cartel(boss,properties)
	local spritesheet = boss.images["cartel"]

	local cartel = {
    name = "cartel",
		activate = false,
		x=properties.coord_x,
		y=properties.coord_y,
	}

	function cartel.draw()
		spritesheet.draw_image(cartel.x*boss.grill.tile,cartel.y*boss.grill.tile,spritesheet.quads[properties.code])
	end

	function cartel.touch()
		-- `text` is one line or a list of lines; `title` is optional
		local text = properties.text
		if type(text) ~= "table" then text = {text} end
		boss.chat.say(properties.title or "Cartello", text)
	end

	return cartel
end

return Cartel
