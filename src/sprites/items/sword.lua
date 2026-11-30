-- sowrd.lua

function Sword(boss, code)
  local sword = {code = code}
  local grill = boss.grill
  local spritesheet = boss.images["sword"]

  function sword.draw(x, y)
    spritesheet.draw_image(x*grill.tile, y*grill.tile, spritesheet.quads[sword.code])
  end
  return sword
end

return Sword
