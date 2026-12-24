-- Prefix ctrl+t, migrated from herdr [keys] (~/.config/herdr/config.toml).
-- herdr defaults that config.toml leaves commented out are migrated too.
rex.bind("ctrl+t>shift+/", "client.palette.toggle") -- help
rex.bind("ctrl+t>,", "client.settings")
rex.bind("ctrl+t>shift+r", "client.config.reload")
rex.bind("ctrl+t>t", "client.toolbar.reveal")

-- Workspaces map to sessions
rex.bind("ctrl+t>w", "session.switch")
rex.bind("ctrl+t>ctrl+w", "session.switch")
-- goto; pane.go_to is a no-op unless Settings > Developer > Experimental >
-- New Quick Switcher is on (an app setting, not stored in this file)
rex.bind("ctrl+t>s", "pane.go_to")
rex.bind("ctrl+t>shift+n", "session.new")
rex.bind("ctrl+t>shift+4", "session.rename")
-- herdr confirm_close = true
rex.action{
  name  = "close_session",
  title = "Close Session (confirm)",
  run   = function(ctx, args)
    local v = rex.session.view{}
    local answer = rex.ui.pick{
      title = "Close session " .. (v and v.label or "") .. "?",
      items = {
        { id = "cancel", title = "Cancel" },
        { id = "close", title = "Close session" },
      },
    }
    if answer == "close" then rex.client.queue("session.close") end
  end,
}
rex.bind("ctrl+t>shift+d", "close_session")

-- Tabs
rex.bind("ctrl+t>c", "client.tab.new")
rex.bind("ctrl+t>shift+a", "client.tab.rename")
rex.bind("ctrl+t>p", "client.tab.previous")
rex.bind("ctrl+t>n", "client.tab.next")
for i = 1, 9 do
  rex.bind("ctrl+t>" .. i, "client.tab.goto", { index = i })
end
rex.bind("ctrl+t>shift+x", "client.tab.close")
rex.bind("ctrl+t>shift+,", "client.tab.move.backward") -- was move-tab.sh left
rex.bind("ctrl+t>shift+.", "client.tab.move.forward") -- was move-tab.sh right

-- Panes
rex.bind("ctrl+t>shift+p", "pane.rename")
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("ctrl+t>" .. key, "pane.focus", { direction = dir })
  rex.bind("ctrl+t>ctrl+" .. key, "pane.focus", { direction = dir })
  -- herdr swaps with the neighbour; rex moves the pane past it
  rex.bind("ctrl+t>shift+" .. key, "pane.move", { direction = dir })
end
rex.bind("ctrl+t>tab", "pane.focus_next")
rex.bind("ctrl+t>shift+tab", "pane.focus_previous")
rex.bind("ctrl+t>;", "pane.split", { direction = "right" })
rex.bind("ctrl+t>-", "pane.split", { direction = "down" })
rex.bind("ctrl+t>x", "pane.close")
rex.bind("ctrl+t>z", "pane.zoom")
rex.bind("ctrl+t>r", "client.mode.enter", { name = "resize" })
rex.bind("ctrl+t>ctrl+r", "client.mode.enter", { name = "resize" })
rex.bind("ctrl+t>b", "client.sidebar.toggle")
rex.bind("ctrl+t>a", "client.sidebar.activity.toggle")
-- With a single tab pane.move_to_tab is unavailable and the key falls
-- through to the terminal, where ctrl+m is Enter; swallow it instead.
rex.action{
  name  = "move_pane_to_tab",
  title = "Move Pane to Tab (guarded)",
  run   = function(ctx, args)
    local v = rex.session.view{}
    if v and v.windows and #v.windows > 1 then
      rex.client.queue("pane.move_to_tab")
    end
  end,
}
rex.bind("ctrl+t>m", "move_pane_to_tab") -- was move-pane-to-tab.sh
rex.bind("ctrl+t>ctrl+m", "move_pane_to_tab")

local shell = "com.superlogical.terminal.shell"

local function focused_cwd(ctx)
  local proc = rex.block.call("com.superlogical.terminal", "process",
    { block_id = ctx.block_id })
  return proc and proc.foreground and proc.foreground.cwd
end

-- herdr [[keys.command]] type = "pane": a full-window overlay that closes
-- when lazygit exits
rex.action{
  name  = "lazygit",
  title = "Open lazygit",
  run   = function(ctx, args)
    local _, err = rex.session.new_layer{
      bounds = { 0, 0, 1, 1 },
      focus  = true,
      layout = rex.layout.block{
        flavor  = shell,
        options = { command = { "lazygit" }, cwd = focused_cwd(ctx) },
      },
    }
    if err ~= nil then error(err, 0) end
  end,
}
rex.bind("ctrl+t>g", "lazygit")
rex.bind("ctrl+t>ctrl+g", "lazygit")

-- Let programs that use ctrl+t still receive it
rex.bind("ctrl+t>ctrl+t", "pane.send_key", { key = "ctrl+t" })

-- Herdr resize mode
rex.mode("resize", { exclusive = true })
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/escape", "client.mode.exit")
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("resize/" .. key, "pane.resize", { direction = dir })
  rex.bind("resize/" .. dir, "pane.resize", { direction = dir })
end

-- Migrated from Ghostty (~/.config/ghostty/config)
rex.bind("cmd+v", "pane.paste")
rex.bind("cmd+c", "pane.copy")
rex.bind("ctrl+shift+v", "pane.paste")
rex.bind("ctrl+shift+c", "pane.copy")
rex.bind("cmd+.", "client.config.reload")
rex.bind("ctrl+shift+.", "client.config.reload")
rex.bind("cmd+n", "session.new")
rex.bind("ctrl+shift+n", "session.new")
