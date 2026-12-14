-- Ported from Zed's keymap.json (~/.config/zed/keymap.json).

-- hjkl on four modifiers, as in Zed:
--   cmd        j/k traverse tabs, l cycles panes (macOS owns cmd+h)
--   cmd+shift  move the pane in that direction
--   cmd+alt    focus the pane in that direction
--   cmd+ctrl   h/l resize the pane, j/k reorder the tab
rex.bind("cmd+j", "client.tab.previous")
rex.bind("cmd+k", "client.tab.next")
rex.bind("cmd+l", "pane.focus_next")

rex.bind("shift+cmd+h", "pane.move", { direction = "left" })
rex.bind("shift+cmd+j", "pane.move", { direction = "down" })
rex.bind("shift+cmd+k", "pane.move", { direction = "up" })
rex.bind("shift+cmd+l", "pane.move", { direction = "right" })

rex.bind("alt+cmd+h", "pane.focus", { direction = "left" })
rex.bind("alt+cmd+j", "pane.focus", { direction = "down" })
rex.bind("alt+cmd+k", "pane.focus", { direction = "up" })
rex.bind("alt+cmd+l", "pane.focus", { direction = "right" })

rex.bind("ctrl+cmd+h", "pane.resize", { direction = "left" })
rex.bind("ctrl+cmd+l", "pane.resize", { direction = "right" })
rex.bind("ctrl+cmd+j", "client.tab.move", { direction = "backward" })
rex.bind("ctrl+cmd+k", "client.tab.move", { direction = "forward" })

rex.bind("alt+cmd+f", "pane.zoom")
rex.bind("ctrl+cmd+enter", "pane.zoom")
rex.bind("shift+cmd+enter", "client.tab.new")

-- From Zed's Terminal context
rex.bind("cmd+[", "client.tab.previous")
rex.bind("cmd+]", "client.tab.next")
rex.bind("cmd+r", "client.tab.rename")
-- Zed sends ESC CR here, which is alt+enter
rex.bind("shift+enter", "pane.send_key", { key = "alt+enter" })

-- Session picker, moved off cmd+k
rex.bind("ctrl+cmd+p", "session.switch")

-- tbx (terminal-browser) in a new tab
rex.action{
  name = "open_tbx",
  title = "Open Browser in New Tab",
  keywords = "tbx terminal-browser web",
  run = function(ctx)
    local _, err = rex.session.new_window{
      focus = true,
      layout = rex.layout.block{
        flavor = "com.superlogical.terminal.shell",
        options = { command = { os.getenv("HOME") .. "/.local/bin/tbx", "open" } },
      },
    }
    if err ~= nil then error(err, 0) end
  end,
}

rex.bind("cmd+shift+b", "open_tbx")
