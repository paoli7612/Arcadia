<table width="100%">
 <tr>
  <td><img src="doc/loco.png" width="100px"></td>
  <td><h1>  The world of ARCADIA </h1></td>
   <td><img src="doc/loco.png" width="100px"></td>
  </tr>
 </table>

![](doc/img/014.png)
## - Install LOVE2d

- **WINDOWS**:
 Installation isn't required, LOVE is in love2d folder.
- **LINUX**:
```shell
  $ sudo add-apt-repository ppa:bartbes/love-stable
  $ sudo apt-get update
  $ sudo apt-get install love
 ```

## - Play

- **WINDOWS**:
  run run_win.bat
- LINUX:
  if you have love2d, run run_linx.sh

## - Game
- press i key to open the inventory: arrows choose an item, enter eats it or equips it
- arrow keys move the player freely, also in diagonal; space is a dash that avoids blows
- the camera follows the player (zoom in `src/camera.lua`)
- press q key to acion with another things (npc, cartel, doors...)
- press e key to attack with the weapon in hand: three presses in rhythm for the sword combo, hold and release to draw the bow
- press w key to change weapon; with slancio (earned by fighting well) the change is a special attack
- dash (space) right when an enemy is about to strike for a perfect dodge: time slows down and the next hit is critical
- press f key to eat food and recover life (life also comes back slowly out of combat)
- press j key to see the quest log
- press esc key to open the pause menu (list of keys, save and quit)
- enemies live in `src/enemies/<map>.lua` (one file per map, optional)
- items (food, swords, bows) are listed in `src/items.lua`; chests give the codes in `contenent` of `src/datasheets/<map>.lua`

## - Story
"L'ombra del Corvo": who pays the bandits of the cave, and what happened to the old captain of the guards? The story has a boss in the mine, a traitor, a choice and two endings.
- what people say and the quests they give are in `src/descriptions/<nickname>.lua`; the rules are at the top of `src/sprites/npc.lua`
- a quest can ask to `choice` between answers: the answer is remembered as a flag, and people, enemies and quests can wait for a flag (`requires`, `only_if`, `unless`)
- merchants sell the items listed in `shop` of their description
- people and enemies added by the story live in `src/people/<map>.lua` and `src/enemies/<map>.lua`; a boss has `boss`, `intro`, `outro` and `once` (see `src/sprites/enemy.lua`)
- a map can stay closed until a flag is set (`chiusa` in `src/maps/mine.lua`)

## - Drawn maps
A map can be drawn with characters instead of listing every tile: see `src/maps/borgo.lua` for an example and `src/blueprint.lua` for the rules.
- each character is a tile, the `legenda` says which one, using the names of `src/img/names.json`
- big objects (oak, fountain, stalls) and houses are drawn by filling their shape with one letter
- the map can be larger than a screen; doors reach a named point (`punto`) of another map
- `prova_mappa.bat borgo` (or `love2d/love.exe src borgo`) opens a map directly at its point `inizio`, without saving
- the medieval tiles are drawn by `python tools/make_tiles.py`, which also rewrites the names (Pillow required)

![drawn map](doc/borgo_prova.png)

## SCREEN
<a href="screen"> Screen Folder </a>

# MAP_EDITOR - PYTHON
This simply program allow you to create or change all game map. All game map saved in maps folder. If you give this program a name of a exists map, the program allow you to change this. Else the program create a new map with this new name. [pygame is required]
## run
in map_editor folder there is main.py.
WINDOWS: use run_win.bat in map_editor folder for give name of map to create/change
LINUX: type `python main.py` in map_editor folder to see help of argparse

![alt text](doc/img/013.png)
