-- attr.lua

function Attr(boss)
  local grill = boss.grill
  local attr = {
      life = 100,
      life_max = 100,
      level = 1,
      money = 0,
      exp = 0,
      exp_max = 50
    }


  function attr.draw(x, y)
    love.graphics.setColor(1, 1, 0)
    love.graphics.print("Money " .. attr.money, x, y)

    love.graphics.setColor(1, 0, 1)
    love.graphics.print("Exp " .. attr.exp .. "/" .. attr.exp_max, x, y+grill.tile*2)

    love.graphics.setColor(1, 1, 1)
    love.graphics.print("Level " .. attr.level, x, y+grill.tile*3)

    love.graphics.setColor(1, 0, 0)
    love.graphics.print("Life " .. attr.life .. "/" .. attr.life_max, x, y+grill.tile*1)

    love.graphics.setColor(1, 1, 1)
  end

  function attr.add_life(life)
    attr.life = attr.life + life
    if attr.life > attr.life_max then
      attr.life = attr.life_max end
    if attr.life < 0 then
      attr.life = 0 end -- main.lua shows the game over screen at zero
  end

  function attr.add_money(money)
    attr.money = attr.money + money
  end

  function attr.add_exp(exp)
    attr.exp = attr.exp + exp
    if attr.exp >= attr.exp_max then
      -- level up
      attr.exp = attr.exp - attr.exp_max
      attr.exp_max = attr.exp_max * 2
      attr.level = attr.level + 1
      attr.life_max = attr.life_max + 10
      attr.life = attr.life_max
      print("new level")
    end
  end


  return attr
end

return Attr
