-- Enemies of the "street" map (see sprites/enemy.lua).
return {
  -- Captain Bruno draws his sword only if the player refuses his gold
  {
    code = "60038", coord_x = 14, coord_y = 1, nickname = "Capitano Bruno", boss = true, rage = true,
    life = 280, damage = 20, exp = 200, money = 60, sight = 14, leash = 16, food = "A0026",
    only_if = "sfida_bruno", once = "bruno_sconfitto",
    outro = {
      "Basta... basta. Getto la spada.",
      "Vent'anni di guardia sotto la pioggia per quattro monete. Volevo solo la mia parte.",
      "Le chiavi della cella sono alla mia cintura. Vai, liberalo. E di' ad Anna... no. Non dirle niente."
    }
  },
}
