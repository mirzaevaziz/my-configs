# End-of-run report

Finish every task with a short report in this exact shape:

- **Changed:** files touched, one line each, and why
- **Verified:** what you ran (build, tests) and the result
- **Not verified / uncertain:** anything you assumed or could not check
- **Needs my decision:** open questions, if any

# Browser

Use `tbx` (the terminal-browser skill, same commands) to show or check web pages. Use Chrome only when I ask for it or when a page needs my Chrome login.

# My config
"my config" / "my-config" = my configuration repo at `~/Projects/my-configs` (dotfiles, editor configs, Brewfile, Claude skills; the README maps each file to its live location). When I say "update my config", pull every live config into a diff against the repo, then ask me about each change one by one before applying it. Don't batch-apply. Commit only after every change has been decided.
The repo is shared by two Macs with different usernames, so every path in it must resolve on the local machine: use `$HOME` / `~`, never `/Users/<name>`. Always `git fetch` and pull before an update, because the other Mac pushes too.
