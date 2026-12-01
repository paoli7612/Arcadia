--- Catalog of every item the player can own.
-- An item is identified by its `code`, which is also the code of its icon in
-- img/food.json, img/sword.json or img/bow.json.
--
-- Fields: `kind` ("food", "sword" or "bow"), `name`, `text` (one line shown in
-- the inventory) and `heal` (food) or `damage` (weapons).
-- To add an item, add a line here: nothing else is needed.
-- @module items

local catalog = {
  -- food: eaten to recover life
  A0001 = {kind = "food", name = "Biscotto", heal = 20, text = "Uno dei famosi biscotti di Jeff."},
  A0015 = {kind = "food", name = "Mela", heal = 25, text = "Un po' ammaccata, ma buona."},
  A0031 = {kind = "food", name = "Formaggio", heal = 30, text = "Stagionato nelle cantine del villaggio."},
  A0033 = {kind = "food", name = "Pane", heal = 35, text = "Ancora caldo."},
  A0029 = {kind = "food", name = "Coscia di pollo", heal = 45, text = "Un pasto vero."},
  A0026 = {kind = "food", name = "Bistecca", heal = 60, text = "Rimette in piedi chiunque."},

  -- swords: hit the tile in front of the player
  B0004 = {kind = "sword", name = "Pugnale", damage = 10, text = "Piccolo e leggero. Meglio di niente."},
  B0002 = {kind = "sword", name = "Spada di ferro", damage = 16, text = "Una lama onesta, ben bilanciata."},
  B0001 = {kind = "sword", name = "Spada del capitano", damage = 22, text = "L'elsa dorata delle guardie di Arcadia."},
  B0009 = {kind = "sword", name = "Lama di fuoco", damage = 30, text = "Scotta anche a tenerla nel fodero."},

  -- bows: shoot arrows in the direction the player is facing
  C0003 = {kind = "bow", name = "Arco corto", damage = 8, text = "Un arco da caccia."},
  C0002 = {kind = "bow", name = "Arco lungo", damage = 12, text = "Tira piu' forte e piu' preciso."},
  C0001 = {kind = "bow", name = "Balestra", damage = 16, text = "Lenta da caricare, difficile da fermare."},
}

local items = {
  -- what a new character owns
  starter = {sword = "B0004", bow = "C0003"}
}

--- Return the definition of an item.
-- Codes missing from the catalog still work, so an old save or a typo in a
-- reward never crashes the game: the kind is guessed from the first letter.
-- @param code string Item code.
-- @return table The item definition, with `code` and `sheet` filled in.
function items.get(code)
  local item = catalog[code]
  if not item then
    local letter = string.sub(code, 1, 1)
    if letter == "B" then item = {kind = "sword", name = "Spada", damage = 10, text = ""}
    elseif letter == "C" then item = {kind = "bow", name = "Arco", damage = 8, text = ""}
    else item = {kind = "food", name = "Cibo", heal = 30, text = ""} end
    catalog[code] = item
  end
  item.code = code
  item.sheet = item.kind -- spritesheet name in boss.images
  return item
end

return items
