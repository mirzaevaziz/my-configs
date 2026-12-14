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
