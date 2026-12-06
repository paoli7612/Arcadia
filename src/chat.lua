--- Dialog and message state.
-- Rendering is delegated to the shared interface manager.
--
-- Three ways to open a dialog:
-- * `chat.write(title, lines)` + `chat.show()`: the old pair, still used by
--   cartels and chests;
-- * `chat.say(title, lines, after)`: open the dialog; `after` is called when
--   the player has read the last line;
-- * `chat.ask(title, lines, options, on_choice)`: after the last line the
--   player picks one of `options` (a list of labels) with the arrows and
--   `on_choice(index)` is called.
-- @module chat

local function Chat(interface)
  local chat = {activate = false, choosing = false}
  local frame = 1
  local current_lines = {}
  local current_title = ""
  local options = nil    -- labels of the question being asked, if any
  local selected = 1
  local callback = nil   -- `after` or `on_choice` of the open dialog

  --- Draw the active dialog panel.
  function chat.draw()
    if not chat.activate then return end
    if chat.choosing then
      interface.draw_choice(current_title, current_lines[#current_lines], options, selected)
    else
      interface.draw_dialog(current_title, current_lines[frame])
    end
  end

  --- Replace the current dialog content.
  -- @param title string Dialog title.
  -- @param lines table Dialog lines.
  function chat.write(title,lines)
    current_lines = lines
    current_title = title
    frame = 1
    options, callback = nil, nil
    chat.choosing = false
  end

  --- Toggle dialog visibility.
  function chat.show()
    chat.activate = not chat.activate
  end

  --- Open a dialog.
  -- @param after function Optional, called when the dialog is closed.
  function chat.say(title, lines, after)
    chat.write(title, lines)
    callback = after
    chat.activate = true
  end

  --- Open a dialog that ends with a question.
  -- @param labels table The answers the player can pick.
  -- @param on_choice function Called with the index of the picked answer.
  function chat.ask(title, lines, labels, on_choice)
    chat.write(title, lines)
    options, callback = labels, on_choice
    selected = 1
    chat.activate = true
    chat.choosing = #lines <= 1
  end

  -- The callback may open another dialog, so this one is closed first.
  local function close(argument)
    local done = callback
    chat.activate, chat.choosing = false, false
    options, callback = nil, nil
    frame = 1
    if done then done(argument) end
  end

  --- Advance to the next dialog line.
  function chat.next()
    if not chat.activate or chat.choosing then return end
    frame = frame + 1
    if options and frame >= #current_lines then
      -- the last line stays on screen as the question
      frame = #current_lines
      chat.choosing = true
    elseif frame > #current_lines then
      close()
    end
  end

  --- Keys of the question: arrows to move, space or return to confirm.
  function chat.key(key)
    if not chat.choosing then return end
    if key == "up" then
      selected = (selected - 2) % #options + 1
    elseif key == "down" then
      selected = selected % #options + 1
    elseif key == "space" or key == "return" or key == "kpenter" then
      close(selected)
    end
  end

  --- Kept for main.lua: the dialog has no timers any more.
  function chat.update(dt) end

  return chat
end
return Chat
