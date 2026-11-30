--- Shared interface drawing helpers for Arcadia.
-- This module centralizes the visual language used by menus, dialogs,
-- messages, and inventory panels.
-- @module interface

--- Create the interface manager.
-- @param boss table Main game context.
-- @return table Interface manager.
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

    --- Draw the inventory panel and its item slots.
    -- @param attr table Player attributes object.
    -- @param bag table Inventory item list.
    -- @param equip table Currently equipped item.
    function interface.draw_inventory(attr, bag, equip)
        interface.draw_panel(50, 50, 200, grill.tile * 3 + 50, {0, 0, 0}, colors.border)

        attr.draw(60, 65)

        for i, item in ipairs(bag) do
            item.draw(i + 4, 2)
        end

        if equip then
            equip.draw(grill.tile_w - 1, 0)
        end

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

    --- Keys of the game, shown in the main menu and in the pause menu.
    interface.controls = {
        {"Frecce", "muovi"},
        {"Q", "parla, leggi, apri"},
        {"Spazio", "avanza nei dialoghi"},
        {"W", "tira una freccia"},
        {"E", "colpisci con la spada"},
        {"F", "mangia (recupera vita)"},
        {"I", "inventario"},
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
