--- Shared interface drawing helpers for Arcadia.
-- This module centralizes the visual language used by menus, dialogs,
-- messages, and inventory panels.
-- @module interface

--- Create the interface manager.
-- @param boss table Main game context.
-- @return table Interface manager.
local Items = require("items")

local function Interface(boss)
    local interface = {}
    local grill = boss.grill

    local colors = {
        background = {0.08, 0.08, 0.12},
        panel = {0.16, 0.16, 0.22},
        panel_selected = {0.35, 0.32, 0.12},
        border = {0.9, 0.9, 0.9},
        text = {1, 1, 1},
        muted = {0.65, 0.65, 0.65},
        dialog = {0.10, 0.10, 0.15},
        dialog_header = {0.24, 0.22, 0.08},
        dialog_title = {1, 0.95, 0.55},
        dialog_text = {0.95, 0.95, 0.95}
    }

    local function set_color(color)
        love.graphics.setColor(color[1], color[2], color[3])
    end

    --- Draw a filled rectangle with a border.
    -- @param x number Rectangle x coordinate.
    -- @param y number Rectangle y coordinate.
    -- @param width number Rectangle width.
    -- @param height number Rectangle height.
    -- @param fill table RGB fill color with values from 0 to 1.
    -- @param border table RGB border color with values from 0 to 1.
    function interface.draw_panel(x, y, width, height, fill, border)
        set_color(fill or colors.panel)
        love.graphics.rectangle("fill", x, y, width, height)

        set_color(border or colors.border)
        love.graphics.rectangle("line", x, y, width, height)

        set_color(colors.text)
    end

    --- Draw centered text with an optional scale.
    -- @param text string Text to draw.
    -- @param x number Area x coordinate.
    -- @param y number Text y coordinate.
    -- @param width number Area width.
    -- @param scale number Optional text scale.
    -- @param color table Optional RGB text color.
    function interface.draw_centered_text(text, x, y, width, scale, color)
        scale = scale or 1
        local text_width = love.graphics.getFont():getWidth(text) * scale
        local text_x = x + (width - text_width) / 2

        set_color(color or colors.text)
        love.graphics.print(text, text_x, y, 0, scale, scale)
        set_color(colors.text)
    end

    --- Draw one menu button.
    -- @param label string Button label.
    -- @param x number Button x coordinate.
    -- @param y number Button y coordinate.
    -- @param width number Button width.
    -- @param height number Button height.
    -- @param selected boolean Whether the button is currently selected.
    function interface.draw_button(label, x, y, width, height, selected)
        local fill = colors.panel
        if selected then
            fill = colors.panel_selected
        end

        interface.draw_panel(x, y, width, height, fill, colors.border)
        interface.draw_centered_text(label, x, y + 10, width, 1, colors.text)
    end

    --- Draw the main menu background.
    function interface.draw_menu_background()
        set_color(colors.background)
        love.graphics.rectangle("fill", 0, 0, grill.WIDTH, grill.HEIGHT)
        set_color(colors.text)
    end

    --- Draw a dialog or short message panel.
    -- @param title string Dialog title.
    -- @param line string Current dialog line.
    function interface.draw_dialog(title, line)
        local margin = 24
        local panel_height = grill.tile * 4
        local panel_x = margin
        local panel_y = grill.HEIGHT - panel_height - margin
        local panel_width = grill.WIDTH - margin * 2
        local header_height = 28
        local text_x = panel_x + 18
        local text_y = panel_y + header_height + 18
        local text_width = panel_width - 36

        interface.draw_panel(panel_x, panel_y, panel_width, panel_height, colors.dialog, colors.border)

        set_color(colors.dialog_header)
        love.graphics.rectangle("fill", panel_x, panel_y, panel_width, header_height)

        set_color(colors.border)
        love.graphics.rectangle("line", panel_x, panel_y, panel_width, header_height)

        set_color(colors.dialog_title)
        love.graphics.print(title or "", panel_x + 12, panel_y + 6)

        set_color(colors.dialog_text)
        love.graphics.printf(line or "", text_x, text_y, text_width, "left")

        set_color(colors.text)
    end

    --- Draw a dialog that ends with a question and its answers.
    -- @param title string Dialog title.
    -- @param line string The question (last line of the dialog).
    -- @param options table Labels of the answers.
    -- @param selected number Index of the highlighted answer.
    function interface.draw_choice(title, line, options, selected)
        local font = love.graphics.getFont()
        local margin = 24
        local row = font:getHeight() + 8
        local header_height = 28
        local panel_width = grill.WIDTH - margin * 2
        local text_width = panel_width - 36
        local _, wrapped = font:getWrap(line or "", text_width)
        local question_height = math.max(1, #wrapped) * font:getHeight()
        local panel_height = header_height + 18 + question_height + 12 + #options * row + 30
        local panel_x = margin
        local panel_y = grill.HEIGHT - panel_height - margin

        interface.draw_panel(panel_x, panel_y, panel_width, panel_height, colors.dialog, colors.border)
        set_color(colors.dialog_header)
        love.graphics.rectangle("fill", panel_x, panel_y, panel_width, header_height)
        set_color(colors.border)
        love.graphics.rectangle("line", panel_x, panel_y, panel_width, header_height)
        set_color(colors.dialog_title)
        love.graphics.print(title or "", panel_x + 12, panel_y + 6)

        set_color(colors.dialog_text)
        local y = panel_y + header_height + 18
        love.graphics.printf(line or "", panel_x + 18, y, text_width, "left")
        y = y + question_height + 12

        for i, option in ipairs(options) do
            if i == selected then
                set_color(colors.panel_selected)
                love.graphics.rectangle("fill", panel_x + 14, y - 3, text_width + 8, row - 2)
                set_color(colors.dialog_title)
                love.graphics.print("> " .. option, panel_x + 22, y)
            else
                set_color(colors.dialog_text)
                love.graphics.print("  " .. option, panel_x + 22, y)
            end
            y = y + row
        end

        set_color(colors.muted)
        love.graphics.print("Frecce: scegli    Spazio: conferma", panel_x + 18, y + 6)
        set_color(colors.text)
    end

    --- Draw the name and the life of a boss at the top of the screen.
    -- @param name string Name of the boss.
    -- @param ratio number Life left, from 0 to 1.
    -- @param raging boolean True when the boss is in a rage.
    function interface.draw_boss(name, ratio, raging)
        local font = love.graphics.getFont()
        local width, height = 420, 14
        local x = (grill.WIDTH - width) / 2
        local y = 30
        love.graphics.setColor(0, 0, 0, 0.75)
        love.graphics.rectangle("fill", x - 8, y - 22, width + 16, height + 30)
        set_color(colors.dialog_title)
        love.graphics.print(name, x + (width - font:getWidth(name)) / 2, y - 19)
        love.graphics.setColor(0.25, 0.05, 0.05)
        love.graphics.rectangle("fill", x, y, width, height)
        if raging then love.graphics.setColor(1, 0.45, 0.1) else love.graphics.setColor(0.85, 0.12, 0.12) end
        love.graphics.rectangle("fill", x, y, width * math.max(0, math.min(1, ratio)), height)
        set_color(colors.border)
        love.graphics.rectangle("line", x, y, width, height)
        set_color(colors.text)
    end

    --- Draw the closing screen of the story.
    -- @param finale table `{title = string, lines = {string, ...}}`.
    function interface.draw_finale(finale)
        love.graphics.setColor(0, 0, 0, 0.88)
        love.graphics.rectangle("fill", 0, 0, grill.WIDTH, grill.HEIGHT)
        local font = love.graphics.getFont()
        local line = font:getHeight() + 10
        local y = grill.HEIGHT / 2 - (#finale.lines * line) / 2 - 70
        interface.draw_centered_text(finale.title, 0, y, grill.WIDTH, 2.4, colors.dialog_title)
        y = y + 80
        for _, text in ipairs(finale.lines) do
            interface.draw_centered_text(text, 0, y, grill.WIDTH, 1, colors.dialog_text)
            y = y + line
        end
        interface.draw_centered_text("Invio per continuare a esplorare", 0, y + 30, grill.WIDTH, 1, colors.muted)
        set_color(colors.text)
    end

    --- Draw the icon of an item at a pixel position.
    local function draw_icon(item, x, y)
        local sheet = boss.images[item.sheet]
        set_color(colors.text)
        sheet.draw_image(x, y, sheet.quads[item.code])
    end

    --- Draw one inventory slot.
    local function draw_slot(x, y, size, item, count, selected)
        interface.draw_panel(x, y, size, size, selected and colors.panel_selected or colors.panel,
            selected and colors.dialog_title or colors.muted)
        if item then
            draw_icon(item, x + (size - grill.tile) / 2, y + (size - grill.tile) / 2)
            if count and count > 1 then
                local font = love.graphics.getFont()
                local text = tostring(count)
                love.graphics.setColor(0, 0, 0)
                love.graphics.print(text, x + size - font:getWidth(text) - 3, y + size - font:getHeight() - 1)
                set_color(colors.text)
                love.graphics.print(text, x + size - font:getWidth(text) - 4, y + size - font:getHeight() - 2)
            end
        end
    end

    --- Describe what an item does, for the details column.
    local function item_effect(item, life_full)
        if item.kind == "food" then
            return "Recupera " .. item.heal .. " punti vita", life_full and "Sei gia' in piena salute" or "Invio: mangia"
        elseif item.kind == "sword" then
            return "Spada, danno " .. item.damage, "Invio: impugna"
        end
        return "Arco, danno " .. item.damage, "Invio: impugna"
    end

    --- Draw the inventory panel: equipment, bag grid and item details.
    -- @param view table Built by `inventory.draw`: `bag`, `capacity`,
    -- `columns`, `cursor`, `sword`, `bow`, `sword_damage`, `bow_damage`, `attr`.
    function interface.draw_inventory(view)
        local font = love.graphics.getFont()
        local line = font:getHeight() + 6
        local size = grill.tile + 14
        local gap = 6
        local rows = math.ceil(view.capacity / view.columns)
        local grid_width = view.columns * (size + gap) - gap
        local details_width = 280
        local header = line + 8
        local width = grid_width + details_width + 60
        local height = header + 20 + line + size + 24 + line + rows * (size + gap) + 40
        local x = (grill.WIDTH - width) / 2
        local y = (grill.HEIGHT - height) / 2

        love.graphics.setColor(0, 0, 0, 0.6)
        love.graphics.rectangle("fill", 0, 0, grill.WIDTH, grill.HEIGHT)

        interface.draw_panel(x, y, width, height, colors.dialog, colors.border)
        set_color(colors.dialog_header)
        love.graphics.rectangle("fill", x, y, width, header)
        set_color(colors.border)
        love.graphics.rectangle("line", x, y, width, header)
        set_color(colors.dialog_title)
        love.graphics.print("Inventario", x + 12, y + 6)

        -- equipment
        local left = x + 20
        local top = y + header + 16
        set_color(colors.muted)
        love.graphics.print("In uso", left, top)
        top = top + line
        draw_slot(left, top, size, view.sword)
        draw_slot(left + size + gap, top, size, view.bow)
        set_color(colors.text)
        local in_hand = "   << in mano"
        set_color(view.hand == "sword" and colors.dialog_title or colors.text)
        love.graphics.print(view.sword.name .. "  danno " .. view.sword_damage .. (view.hand == "sword" and in_hand or ""), left + 2 * (size + gap) + 6, top + 4)
        set_color(view.hand == "bow" and colors.dialog_title or colors.text)
        love.graphics.print(view.bow.name .. "  danno " .. view.bow_damage .. (view.hand == "bow" and in_hand or ""), left + 2 * (size + gap) + 6, top + 4 + line)
        set_color(colors.text)

        -- bag grid
        top = top + size + 20
        set_color(colors.muted)
        love.graphics.print("Zaino", left, top)
        top = top + line
        for index = 1, view.capacity do
            local column = (index - 1) % view.columns
            local row = math.floor((index - 1) / view.columns)
            local slot = view.bag[index]
            draw_slot(left + column * (size + gap), top + row * (size + gap), size,
                slot and Items.get(slot.code), slot and slot.count, index == view.cursor)
        end

        -- details of the selected slot
        local right = left + grid_width + 24
        local slot = view.bag[view.cursor]
        if slot then
            local item = Items.get(slot.code)
            local effect, action = item_effect(item, view.attr.life >= view.attr.life_max)
            set_color(colors.dialog_title)
            love.graphics.print(item.name, right, top)
            set_color(colors.text)
            love.graphics.print(effect, right, top + line)
            set_color(colors.muted)
            love.graphics.printf(item.text, right, top + line * 2, details_width - 10, "left")
            set_color(colors.dialog_title)
            love.graphics.print(action, right, top + line * 5)
        else
            set_color(colors.muted)
            love.graphics.printf(#view.bag == 0 and "Lo zaino e' vuoto. Cerca nelle casse e sconfiggi i nemici."
                or "Casella vuota.", right, top, details_width - 10, "left")
        end

        -- player summary
        local summary = top + line * 7
        set_color(colors.text)
        love.graphics.print("Vita " .. view.attr.life .. "/" .. view.attr.life_max, right, summary)
        love.graphics.print("Livello " .. view.attr.level .. "   Exp " .. view.attr.exp .. "/" .. view.attr.exp_max, right, summary + line)
        love.graphics.print("Monete " .. view.attr.money, right, summary + line * 2)

        set_color(colors.muted)
        love.graphics.print("Frecce: scegli    Invio: usa    I o Esc: chiudi", left, y + height - line - 6)
        set_color(colors.text)
    end

    --- Draw one horizontal bar with a centered label.
    local function draw_bar(x, y, width, height, ratio, fill, label)
        love.graphics.setColor(0, 0, 0, 0.75)
        love.graphics.rectangle("fill", x, y, width, height)

        set_color(fill)
        love.graphics.rectangle("fill", x, y, width * math.max(0, math.min(1, ratio)), height)

        set_color(colors.border)
        love.graphics.rectangle("line", x, y, width, height)

        local font = love.graphics.getFont()
        interface.draw_centered_text(label, x, y + (height - font:getHeight()) / 2, width)
    end

    --- Draw the always visible status bars: life, experience, level and money.
    -- @param attr table Player attributes object.
    function interface.draw_hud(attr, food)
        local x, y, width = 8, 8, 170

        draw_bar(x, y, width, 18, attr.life / attr.life_max, {0.75, 0.12, 0.12},
            "Vita " .. attr.life .. "/" .. attr.life_max)
        draw_bar(x, y + 22, width, 14, attr.exp / attr.exp_max, {0.45, 0.2, 0.7},
            "Liv. " .. attr.level .. "  Exp " .. attr.exp .. "/" .. attr.exp_max)

        love.graphics.setColor(0, 0, 0, 0.75)
        love.graphics.rectangle("fill", x + width + 6, y, 80, 18)
        set_color(colors.dialog_title)
        love.graphics.print("Monete " .. attr.money, x + width + 12, y + 2)

        love.graphics.setColor(0, 0, 0, 0.75)
        love.graphics.rectangle("fill", x + width + 92, y, 70, 18)
        set_color(colors.text)
        love.graphics.print("Cibo " .. (food or 0), x + width + 98, y + 2)

        -- reminder of where the commands are explained
        local hint = "Esc: pausa e comandi"
        local font = love.graphics.getFont()
        love.graphics.setColor(0, 0, 0, 0.75)
        love.graphics.rectangle("fill", grill.WIDTH - font:getWidth(hint) - 20, y, font:getWidth(hint) + 12, 18)
        set_color(colors.muted)
        love.graphics.print(hint, grill.WIDTH - font:getWidth(hint) - 14, y + 2)
        set_color(colors.text)
    end

    --- Draw the quest reminder under the status bars: the first active quest
    -- and the next thing to do for it.
    -- @param quests table Result of `quest_list.active()`.
    function interface.draw_quest_tracker(quests)
        local quest = quests[1]
        if not quest then return end

        local next_step = "Torna da " .. quest.giver
        for _, objective in ipairs(quest.objectives) do
            if not objective.done then
                next_step = objective.text
                break
            end
        end

        local font = love.graphics.getFont()
        local x, y = 8, 50
        local width = math.max(font:getWidth(quest.title), font:getWidth(next_step)) + 12

        love.graphics.setColor(0, 0, 0, 0.75)
        love.graphics.rectangle("fill", x, y, width, 38)
        set_color(colors.dialog_title)
        love.graphics.print(quest.title, x + 6, y + 3)
        set_color(colors.text)
        love.graphics.print(next_step, x + 6, y + 20)
    end

    --- Draw the quest log panel with every active quest and its objectives.
    -- @param quests table Result of `quest_list.active()`.
    function interface.draw_quests(quests)
        local font = love.graphics.getFont()
        local line = font:getHeight() + 6
        local rows = 2
        for _, quest in ipairs(quests) do
            rows = rows + 2 + #quest.objectives + (quest.ready and 1 or 0)
        end
        if #quests == 0 then rows = rows + 2 end

        local width = 420
        local height = rows * line + 20
        local x = (grill.WIDTH - width) / 2
        local y = (grill.HEIGHT - height) / 2

        interface.draw_panel(x, y, width, height, colors.dialog, colors.border)
        set_color(colors.dialog_header)
        love.graphics.rectangle("fill", x, y, width, line + 8)
        set_color(colors.border)
        love.graphics.rectangle("line", x, y, width, line + 8)
        set_color(colors.dialog_title)
        love.graphics.print("Diario delle missioni", x + 12, y + 6)

        local row_y = y + line * 2
        if #quests == 0 then
            set_color(colors.muted)
            love.graphics.print("Nessuna missione attiva.", x + 12, row_y)
            love.graphics.print("Parla con gli abitanti (Q) per trovarne una.", x + 12, row_y + line)
        end

        for _, quest in ipairs(quests) do
            set_color(colors.dialog_title)
            love.graphics.print(quest.title, x + 12, row_y)
            set_color(colors.muted)
            love.graphics.print("da " .. quest.giver, x + 24 + font:getWidth(quest.title), row_y)
            row_y = row_y + line

            for _, objective in ipairs(quest.objectives) do
                if objective.done then
                    set_color(colors.muted)
                    love.graphics.print("[x] " .. objective.text, x + 24, row_y)
                else
                    set_color(colors.text)
                    love.graphics.print("[ ] " .. objective.text, x + 24, row_y)
                end
                row_y = row_y + line
            end

            if quest.ready then
                set_color(colors.dialog_title)
                love.graphics.print("Torna da " .. quest.giver .. " per la ricompensa", x + 24, row_y)
                row_y = row_y + line
            end
            row_y = row_y + line
        end

        set_color(colors.text)
    end

    --- Draw the fight panel in the bottom left corner: the two weapons (the
    -- one in hand is lit), the slancio points and what is ready.
    -- @param view table Result of `player.combat()`.
    function interface.draw_combat(view)
        local size = grill.tile + 14
        local x, y = 8, grill.HEIGHT - size - 34

        love.graphics.setColor(0, 0, 0, 0.75)
        love.graphics.rectangle("fill", x, y - 4, size * 2 + 150, size + 30)

        for i, kind in ipairs({"sword", "bow"}) do
            local slot_x = x + 6 + (i - 1) * (size + 6)
            local active = view.hand == kind
            draw_slot(slot_x, y, size, view[kind], nil, active)
            if not active then
                love.graphics.setColor(0, 0, 0, 0.55)
                love.graphics.rectangle("fill", slot_x, y, size, size)
            end
        end

        -- slancio points
        local px = x + 2 * (size + 6) + 14
        set_color(colors.muted)
        love.graphics.print("Slancio", px, y)
        for i = 1, view.slancio_max do
            local cx, cy = px + 8 + (i - 1) * 24, y + 30
            if i <= view.slancio then love.graphics.setColor(0.4, 0.9, 1) else love.graphics.setColor(0.25, 0.25, 0.3) end
            love.graphics.polygon("fill", cx, cy - 9, cx + 9, cy, cx, cy + 9, cx - 9, cy)
            set_color(colors.border)
            love.graphics.polygon("line", cx, cy - 9, cx + 9, cy, cx, cy + 9, cx - 9, cy)
        end

        -- one line of advice: what the next key press will do
        local hint = "E: attacca   W: cambia arma"
        if view.critical then hint = "Colpo critico pronto!"
        elseif view.combo == 2 then hint = "E: fendente!"
        elseif view.slancio > 0 then
            hint = view.hand == "sword" and "W: raffica (usa slancio)" or "W: affondo (usa slancio)"
        end
        set_color((view.critical or view.combo == 2) and colors.dialog_title or colors.text)
        love.graphics.print(hint, x + 6, y + size + 5)
        set_color(colors.text)
    end

    --- Keys of the game, shown in the main menu and in the pause menu.
    interface.controls = {
        {"Frecce", "muovi, anche in diagonale"},
        {"Spazio", "scatto: schiva e corri"},
        {"Q", "parla, leggi, apri"},
        {"Spazio", "nei dialoghi: avanti"},
        {"E", "attacca (arco: tieni premuto)"},
        {"W", "cambia arma"},
        {"F", "mangia (recupera vita)"},
        {"I", "inventario: cibo e armi"},
        {"J", "diario delle missioni"},
        {"Esc", "pausa"}
    }

    --- Draw the list of game keys in two columns.
    -- @param y number Top of the list.
    function interface.draw_controls(y)
        local font = love.graphics.getFont()
        local line = font:getHeight() + 6
        local middle = grill.WIDTH / 2

        for i, control in ipairs(interface.controls) do
            local row_y = y + (i - 1) * line
            set_color(colors.dialog_title)
            love.graphics.print(control[1], middle - 12 - font:getWidth(control[1]), row_y)
            set_color(colors.text)
            love.graphics.print(control[2], middle + 12, row_y)
        end
    end

    --- Draw the pause menu on top of the frozen game.
    -- @param items table List of `{label = ...}` menu items.
    -- @param selected number Index of the selected item.
    function interface.draw_pause(items, selected)
        love.graphics.setColor(0, 0, 0, 0.75)
        love.graphics.rectangle("fill", 0, 0, grill.WIDTH, grill.HEIGHT)

        local y = grill.HEIGHT / 2 - 220
        interface.draw_centered_text("Pausa", 0, y, grill.WIDTH, 3, colors.dialog_title)

        local width, height, gap = 260, 42, 14
        for i, item in ipairs(items) do
            interface.draw_button(item.label, (grill.WIDTH - width) / 2,
                y + 80 + (i - 1) * (height + gap), width, height, i == selected)
        end

        interface.draw_controls(y + 80 + #items * (height + gap) + 30)
    end

    --- Draw the game over overlay on top of the frozen game.
    function interface.draw_game_over()
        love.graphics.setColor(0, 0, 0, 0.7)
        love.graphics.rectangle("fill", 0, 0, grill.WIDTH, grill.HEIGHT)

        local y = grill.HEIGHT / 2 - 60
        interface.draw_centered_text("Sei morto", 0, y, grill.WIDTH, 3, {0.9, 0.2, 0.2})
        interface.draw_centered_text("Invio: riprendi dall'ultimo salvataggio", 0, y + 70, grill.WIDTH)
        interface.draw_centered_text("Esc: esci dal gioco", 0, y + 95, grill.WIDTH, 1, colors.muted)
    end

    return interface
end

return Interface
