-- Enemies of the "cave" map.
-- One entry per enemy. `code` is a sprite of img/npc.json; `life`, `damage`,
-- `exp`, `money`, `sight` and `leash` are optional (defaults in sprites/enemy.lua).
-- Enemies are kept out of maps/cave.lua because the map editor rewrites that file.
return {
  -- left room (entrance from the street)
  {code = "60040", coord_x = 11, coord_y = 9, life = 50, damage = 10, exp = 15, money = 2},
  {code = "60040", coord_x = 12, coord_y = 3, life = 50, damage = 10, exp = 15, money = 2},
  -- right room (towards the mine)
  {code = "60040", coord_x = 31, coord_y = 8, life = 70, damage = 15, exp = 25, money = 5},
  {code = "60040", coord_x = 36, coord_y = 2, life = 70, damage = 15, exp = 25, money = 5},
}
