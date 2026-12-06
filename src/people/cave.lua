-- People the story adds to the "cave" map (see sprites/npc.lua).
-- Kept out of maps/cave.lua because the map editor rewrites that file.
return {
  -- the bandit left behind: he appears when the cave has been cleared
  {code = "60043", coord_x = 36, coord_y = 8, allow_x = 0, allow_y = 0, nickname = "bandito", only_if = "eroe"},
}
