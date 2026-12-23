# my-configs

Reference copies of my personal editor configs and agent skills. These are snapshots synced from my machine — not symlinked, so they may lag the live versions. Take whatever's useful.

**Paths must resolve on the local Mac.** Two Macs with different usernames sync this repo, so never hardcode `/Users/<name>`. Use `$HOME` or `~` instead, and check that the tool expands them (Zed's netcoredbg `binary` uses `~`, not yet verified in a debug session; and the Claude hook runs through a shell, so `$HOME` works there). Always `git pull` before syncing, because the other Mac pushes too.

## `Brewfile` / `MANUAL_APPS.md`

The full inventory of what's installed on this Mac.

`Brewfile` is a `brew bundle dump` — taps, formulae and casks. Restore on a new machine with `brew bundle install`. VS Code extensions are deliberately excluded (`--no-vscode`): Settings Sync already carries them, and a second list just drifts.

`MANUAL_APPS.md` covers the rest: apps in `/Applications` that Homebrew doesn't own, split into ones with a cask available (adopt with `brew install --cask --adopt <token>`), ones with no cask, MDM-managed work apps, and macOS built-ins.

Refresh both with `./dump-packages.sh` — it rewrites `Brewfile` and prints the current manual list to reconcile against the notes in `MANUAL_APPS.md` by hand.

Language runtimes are not in the `Brewfile`; [mise](#miseglobaltoml) owns them. Brew keeps everything else. [`upd-pkg`](#functions) keeps all of it up to date.

## `mise/global.toml`

Global [mise](https://mise.jdx.dev) config, goes to `~/.config/mise/config.toml`. Named `global.toml` here because mise reads a `mise/config.toml` in any project dir as that project's config, which would make this repo an untrusted mise project. **The rule: mise owns language runtimes and the tools their package managers install; brew keeps everything else** (fd, fzf, gh, ripgrep, lazygit, neovim, …). Unpinned everyday CLIs gain nothing from mise, and `config.fish` runs `zoxide`/`fzf` before mise activates.

- **Runtimes:** .NET SDK 10, node LTS, python 3.14, uv, rust stable, and pwsh (Microsoft's self-contained tarball via aqua; brew's `powershell` formula would pull in the brew `dotnet` formula). Rust goes through rustup underneath and reuses `~/.rustup` and `~/.cargo`. Brew's `python@3.14` stays only as `azure-cli`'s dependency; azure-cli stays on brew, the install path Microsoft supports. Homebrew moved it from a formula to a cask (`cask "azure-cli"`); a leftover formula install stops upgrading, so replace it with `brew uninstall --formula azure-cli && brew install --cask azure-cli` (extensions and login in `~/.azure` survive).
- **.NET:** mise's SDKs share one root, `~/.local/share/mise/dotnet-root`, so a project needing another SDK pins it in its own `mise.toml` and the `dotnet` host picks by `global.json`, else the newest. Nothing lives in `/usr/local/share/dotnet`. Installing any SDK rewrites the shared `dotnet` host in place, after which macOS kills it on launch (exit 137); `cp -p dotnet dotnet.new && mv -f dotnet.new dotnet` in that root fixes it, and `upd-pkg` does this after `mise upgrade`.
- **dotnet tools** are `dotnet:` entries, not `dotnet tool -g`: `dotnet-ef` held to `10`, `roslyn-language-server` with `prerelease = true` (it ships prereleases only). mise has no `--ignore-failed-sources`, so `upd-pkg` runs `mise upgrade` from `~`: inside the work repos their `NuGet.config` clears sources and maps `*` to the corporate feed, so nuget.org tools fail there; installed tools keep working.
- **npm globals** are `npm:` entries (`confluence-cli`), not `npm -g`.

- **Secrets** live next to it in `~/.config/mise/config.local.toml` (`[env]`, `chmod 600`, not mirrored): the ADO PAT (`ADNOC_FEED_TOKEN`, with `AZURE_DEVOPS_EXT_PAT` mapped to it), the Confluence PAT, and dev client secrets. mise merges it over `config.toml`, so they reach every shell, `fish -c` and agent. Create it by hand on a new machine.

Restore on a new machine: `brew install mise`, copy the file, `mise install`, then load the [LaunchAgent](#launchdlocalmise-envplist).

## `launchd/local.mise-env.plist`

Goes to `~/Library/LaunchAgents/`. Apps started from the Dock, Finder or Raycast never run `config.fish`, so they would see no mise tools. At login this sets the launchd `PATH` with mise's shims first, plus `DOTNET_ROOT` to mise's .NET root (framework-dependent tools look there, not in `/usr/local/share/dotnet`). It runs through `/bin/sh` so `$HOME` expands and the plist holds no username. Load it without logging out with `launchctl load ~/Library/LaunchAgents/local.mise-env.plist`; apps already running keep their old environment until relaunched.

## `nvim/`

Neovim configuration — a [`kickstart.nvim`](https://github.com/nvim-lua/kickstart.nvim) fork, mainly standalone. Under `vscode-neovim` (`vim.g.vscode`), `init.lua` stops after options, keymaps and `flash.lua`: VS Code owns completion, LSP and UI, and a plugin like blink.cmp in the embedded instance only adds ways to break (a `brew upgrade` mid-session deletes the runtime it lazy-loads from). Plugins come from Neovim's built-in `vim.pack`, not `lazy.nvim`. Snapshot covers `init.lua`, the `lua/custom/plugins/` files, and the one kickstart plugin overridden (`neo-tree.lua`).

**Language servers:** `ts_ls`, `eslint`, `basedpyright`, `ruff`, and `lua_ls`, installed via Mason. C# uses [`roslyn.nvim`](https://github.com/seblyng/roslyn.nvim) rather than the `servers` table — the Roslyn server speaks LSP extensions for solution loading that plain lspconfig cannot handle, and it needs the `roslyn-language-server` dotnet global tool on `$PATH`. OmniSharp is discontinued.

**Formatting** (conform): `stylua` for Lua, `ruff_organize_imports` + `ruff_format` for Python, `prettierd` (falling back to `prettier`) for JS/TS/React, `csharpier` for C#.

**Custom plugins** — these replace the VS Code panels:

- `git.lua` — `<leader>gg` opens lazygit in the repo of the *current file*, not Neovim's cwd, so a workspace holding several repos works unconfigured. Also `<leader>gr`/`gs`/`gc`/`gb`. Gutter and per-hunk actions come from gitsigns.
- `repo_diff.lua` — the Source Control panel across *several* repos, which no git TUI does. `:RepoDiff [dir]`, `<leader>gd` (or the `repos-review` fish function) lists every dirty repo under the cwd at depth 1 — the cwd itself if it is a repo, otherwise its direct children — as a lazygit-style file tree: single-child directories squash into one row (`f` toggles), green = fully staged, red = work tree still differs. Keymaps follow diffview.nvim's file panel: `<CR>`/`l` open the working copy against `HEAD` in a native side-by-side diff and hide the tree, `o` previews without leaving it, `<Tab>`/`<S-Tab>` step files, `h`/`za`/`zR`/`zM` fold, `-`/`s` stage or unstage, `S`/`U` stage/unstage the whole repo, `X` discards a file (asks first), `R` rescans, `g?` help. `<leader>e` refocuses the tree on the row you left, `<leader>gt`/`<leader>b` toggle it. Committing stays in lazygit (`<leader>gg`), hunk actions in gitsigns.
- `diffview.lua` — [diffview.nvim](https://github.com/sindrets/diffview.nvim) for the two things the multi-repo tree does not do: `<leader>gD` diffs the whole branch against `origin/main`, `<leader>gh` shows the current file's history. Single-repo only, so both first `tcd` to the repo of the current buffer. File-panel keys match `repo_diff.lua` (`<CR>`/`l` focus the diff, `o` previews).
- `docker.lua` — `<leader>d*` docker compose commands, scoped the same way (nearest `compose.yaml` at or above the current file).
- `flash.lua` — `f`/`F` jump and treesitter-node motions, `r`/`R` operators, `<C-s>` toggle in search. Char mode stays off so `t`/`T` remain stock vim.
- `lists.lua` — `<leader>x` / `<leader>X` toggle the quickfix and location lists, which are separate and do not share commands.
- `scrolling.lua` — `<C-d>`/`<C-u>` and `n`/`N` re-centre the cursor after moving.
- `markdown.lua` — markdown reading. Buffers open as plain source; `<leader>mv` toggles the rendered view (render-markdown.nvim plus snacks.nvim inline images, which draw in the buffer on a terminal that speaks the kitty graphics protocol), and `<leader>mp` opens markdown-preview.nvim in a browser for what the terminal cannot draw, i.e. mermaid and math. markdown-preview runs from its bundled node app, built once with `cd .../markdown-preview.nvim/app && npx yarn install`; the upstream prebuilt binary is unsigned and macOS refuses to exec it (`E903: Unknown system error -88`), so do not let `mkdp#util#install()` restore an `app/bin/` — it takes priority over the node path.

**Other changes from stock kickstart:** relative line numbers; telescope `find_files` and `live_grep` show hidden files but exclude `.git/`; blink.cmp uses the `super-tab` preset plus `<CR>` to accept; neo-tree gets vim-style `h`/`l` folder navigation (stock leaves `h` unmapped and binds `l` to `focus_preview`).

**Not snapshotted:** `nvim-pack-lock.json` (gitignored upstream) and the rest of the kickstart tree, which is unmodified.

## `vs_code/keybindings.json`

VS Code keybinding overrides. Vim-flavored, with native VS Code commands (not dependent on `vscode-neovim`).

**Vim-style list and editor navigation:**

- `j` / `k` — move down / up in any list when focus is on a list (not an input)
**Editor navigation and layout — `hjkl` across four modifiers:**

| keys | action |
| --- | --- |
| `cmd+j` / `cmd+k` | previous / next editor |
| `cmd+h` / `cmd+l` | previous / next group (cycles by group order, wraps) |
| `cmd+shift+hjkl` | move the active editor to the group left / below / above / right, splitting one if it doesn't exist |
| `cmd+opt+hjkl` | focus the group left / below / above / right (spatial) |
| `cmd+ctrl+h` / `cmd+ctrl+l` | shrink / grow the focused view — sidebar or editor group |
| `cmd+ctrl+j` / `cmd+ctrl+k` | reorder the active editor tab left / right *within* its group |

**Focus modes:**

| keys | action |
| --- | --- |
| `cmd+opt+f` | maximize the focused editor group — hides sidebar and panel, keeps tabs, no OS fullscreen |
| `cmd+opt+z` | Zen Mode — hides all chrome and goes OS fullscreen (`esc esc` to exit) |

`cmd+opt+f` is scoped `!findWidgetVisible` so the default `toggleFindReplace` keeps the key while the find widget is open. Trade-off: no maximizing until the widget is closed with `esc`. `cmd+opt+z` is additive — the default `cmd+k z` still works. Zen's OS-fullscreen half is a setting, not a binding: `"zenMode.fullScreen": false` in `settings.json` keeps it in-window (settings aren't synced by this repo).

`cmd+j` / `cmd+k` also cycle the suggestion widget, Quick Open results, and terminal panes when those have focus — those `when`-scoped bindings sit *below* in the file, so they win in their own context.

Defaults that had to be displaced: `cmd+shift+k` (`deleteLines`), `cmd+shift+l` (select all occurrences), `cmd+l` (expand line selection — needs an explicit `-expandLineSelection` entry). Extension bindings on `alt+cmd+j/k` (`rest-client`, `claude-code.insertAtMentioned`, `insertSnippet`) are unbound so spatial focus reaches them.

`cmd+h` only reaches VS Code once macOS "Hide" is reassigned. Per machine, not synced by this repo:

```sh
defaults write com.microsoft.VSCode NSUserKeyEquivalents \
  -dict-add "Hide Visual Studio Code" '@~^$h'
```

Then fully quit VS Code (`cmd+Q`) and reopen. Equivalent to System Settings → Keyboard → Keyboard Shortcuts → App Shortcuts. The menu title must match exactly — Insiders needs `Hide Visual Studio Code - Insiders`.

**Terminal:**

- `cmd+enter` — toggle terminal panel
- `shift+cmd+enter` — open a terminal in an editor tab
- `cmd+ctrl+enter` — toggle maximized panel
- `cmd+d` (terminal focused) — new terminal in active workspace
- `cmd+w` (terminal focused) — kill terminal; in a terminal editor tab, close the tab
- `cmd+]` / `cmd+[` — focus next / previous terminal
- `shift+enter` (terminal) — send `Esc`+`Enter` (useful for shells that bind alt+enter)
- `ctrl+escape` — return focus from terminal to the editor
- `cmd+r` (terminal focused) — rename the terminal tab (`workbench.action.terminal.rename`, no default binding)

**Freed keys:**

- `shift+cmd+[` / `shift+cmd+]` — unbound from `previousEditor` / `nextEditor`, originally freed for herdr's `previous_tab` / `next_tab` (herdr is gone); now used only inside diff editors, see below

**Diff editor** (`isInDiffEditor`):

- `cmd+]` / `cmd+[` — next / previous change
- `shift+cmd+]` / `shift+cmd+[` — next / previous file in the Source Control list. No built-in command, so a `runCommands` chain focuses the SCM view, steps the list, opens the row and refocuses the editor

**Views:**

- `cmd+e` — focus Explorer (overrides default `shift+cmd+e`)
- `cmd+m` — focus Source Control (overrides default `ctrl+shift+g`)

**Other:**

- `shift+cmd+d` — duplicate selection
- `ctrl+shift+p` — trigger parameter hints (overrides command palette default in editor)
- `cmd+; cmd+l` — rerun last test (replaces default debug-last-run binding)
- `ctrl+shift+alt+w` — close panel

## `rex/`

### `init.lua`

Rex terminal config. Mirror of `~/.config/rex/init.lua`. Rex's default key bindings, plus one:

| keys | action |
| --- | --- |
| `cmd+shift+b` | open `tbx` in a new tab, see [`terminal-browser/`](#terminal-browser) |

Validate edits with `rex config check`, apply them with `rex config reload`.

### `com.superlogical.rex.plist`

Rex.app settings, from the `com.superlogical.rex` defaults domain: dark appearance with the Merino themes, compact panes, 15 pt terminal font, padding, activity grouped by priority, automatic updates. Machine-local keys are stripped: window frames, last session, activity history, host and sync state, update and onboarding bookkeeping. Remote control and tailnet access are left out too, so a restore never opens a new Mac to remote connections; turn them on in Rex's settings.

Restore on a new machine with Rex quit. `defaults import` replaces the whole domain, so only run it on a fresh install:

```sh
defaults import com.superlogical.rex rex/com.superlogical.rex.plist
```

### Agent skill and hook

`rex skill setup` installs the `rex` skill into `~/.claude/skills` and `~/.agents/skills`, and the `SessionStart` hook into `~/.claude/settings.json`. The skill is a stub that reads its guide from the installed CLI, so it is not copied here. Safe to re-run; check with `rex skill status`.

## `fish/`

[Fish shell](https://fishshell.com) config. Mirror of `~/.config/fish/` (excludes `fish_variables`, history, and auto-generated completions).

The `club2` and `abha` ssh aliases in the live `config.fish` are host-specific and deliberately not mirrored. `ca` launches `claude --permission-mode auto` (classifier-gated, not skip-all), `co` launches `copilot` with `--no-ask-user`, session sync off and built-in MCPs disabled (no approval-mode flag); the bare commands stay stock. `mr` is `mise run`. Secrets live in the machine-local [`~/.config/mise/config.local.toml`](#miseglobaltoml), never in `config.fish`.

### `config.fish`

Locale, PATH, `zoxide`/`fzf` init, aliases, a static copy of `brew shellenv fish` (saves a process per shell; re-check it after Homebrew changes what that command prints), mise activation (`mise activate` in interactive shells so tools follow `cd`, `--shims` for `fish -c` and scripts). Commands live in `functions/` (fish autoloads each on first call).

### `functions/`

- **`repos-syncall [dir]`** — fetch + safe-pull every git repo under `dir`, at any depth (skips `node_modules`/`bin`/`obj`). Default `dir`: walk up from cwd to the outermost repo (repos can nest) and take its parent, so from `ws/team/repos/svc/src` it syncs all of `ws/`; no repo above = cwd. Fetches all repos **in parallel** (network is the bottleneck) with a live braille spinner and `N/M` progress counter; SSH runs in `BatchMode` + `ConnectTimeout=10` so an unloaded key or dead connection fails fast instead of hanging. Per repo: skips diverged/ahead, fast-forwards clean-and-behind, and for dirty-and-behind prompts `[y/N/a/q]` to stash → pull → pop (`a` = yes-to-all, `q` = quit); keeps the stash on conflict and lists them at the end. Only tracked changes count as dirty and the stash is plain `git stash`, never `-u`: untracked files stay put (the fast-forward refuses on its own if it would overwrite one), and `stash -u` is suspected of wiping every tracked file of a nested repo under an ignored `repos/` dir.
- **`repos-info [dir]`** — VS Code-style status list for every repo under `dir` (default cwd): branch, dirty count, ahead/behind arrows.
- **`repos-diff [dir] [--full|-f]`** — review unmerged work across every repo under `dir` (default cwd), straight to the terminal. Per repo it diffs from the merge-base with `origin/HEAD`, so you see everything the branch added, committed or not — the same range a reviewer sees on the PR page — falling back to `HEAD` (uncommitted only) where there is no default branch. Clean repos and `_tmp` scratch dirs are skipped. Default output is a `--stat` summary; `--full` prints the whole diff.
- **`repos-review [dir]`** — opens the Neovim panel above (`repo_diff.lua`) on `dir` (default cwd) in its own instance, so the scope is the shell's cwd rather than an editing session's. Pairs with **`repos-diff`**, which dumps the same changes to the terminal instead.
- **`cs`** / **`cs-update-all`** — codebase-search helpers.
- **`upd-pkg`** — update everything installed, in this order: `brew update` + `brew upgrade --greedy` (mise itself included), `mise upgrade` for every global mise tool (SDK, runtimes, pwsh, `dotnet:` and `npm:` tools), Claude Code and Copilot CLI plugins (marketplace catalogs first; each skipped when its CLI is not installed; restart open sessions to load them), az CLI extensions (skipped when `az` is not installed), `sudo mas upgrade` for App Store apps (mas 7+ needs root; the App Store app must be signed in), then `sudo softwareupdate -i -a` for macOS updates (no `-R`, so it never reboots mid-run; `-a` skips major OS upgrades). Repo-local tools in `.config/dotnet-tools.json` are left to each repo. Each step prints a cyan banner and closes with `✓ <step> done` or a red `✗ <step> failed: <what>` (an extension, or which command failed); the run ends with `✓ all done` or `✗ finished with failures: …` and exit status 1.
- **`fish_title`** — the terminal tab label: a colored dot plus the shortened cwd. The dot is the point — `~/Projects/adnoc` is blue, `epam` green, `self` purple, `skills` yellow, `~/learn-terminal` orange, anything else white, and a shell with `SSH_TTY` set is red. Fish re-runs `fish_title` every prompt, so the dot follows `cd` with nothing to trigger by hand.
- **`ssh`** — wraps `ssh` to set the tab title to a red dot plus the host argument before handing off, so a tab sitting on a remote host is obvious at a glance. Titles set by the remote shell take over from there; the next local prompt restores `fish_title`.
- **`repos-tomain`** — switch every repo under cwd to its default branch (stashes dirty ones on confirm). Run inside a repo and it acts on that repo instead of its children.
- **`repos-revert [dir] [--dry-run]`** — VS Code "Discard All Changes" across every repo under `dir` (default cwd). Commits and branches are never touched. Per repo it prompts separately for staged (`git restore --staged --worktree`), working tree (`git restore --worktree` + `git clean -fdx`), and — only once something was actually reverted there — stashes (`git stash clear`). Keys are `[y/N/a/i/q]`: `a` = yes to the rest of *this* repo, `i` = list the affected files then re-ask, `q` = quit the run. **`clean -fdx` also deletes gitignored files** (`bin/`, `obj/`, `.env`, …) with no git-side recovery — `--dry-run` previews exactly what each repo would lose. Paths in `$repos_revert_keep` (default `.codesearch.db`) are excluded; override with `set -g repos_revert_keep a b c`.

### `conf.d/`

- **`shell.fish`** — sets `MISE_FISH_AUTO_ACTIVATE=0` so Homebrew's `vendor_conf.d/mise-activate.fish` does not activate mise a second time on top of `config.fish`. Also exports `SHELL=/opt/homebrew/bin/fish`. Fish does not set `$SHELL` itself, so tools that spawn "your shell" (Raycast, Zed's `"shell": "system"` terminal) would otherwise get the login default.
- **`secrets.fish`** — gitignored, not in this repo, and now empty: secrets moved to mise's [`config.local.toml`](#miseglobaltoml). Kept only as a placeholder for fish-only secrets.

## `karabiner/karabiner.json`

[Karabiner-Elements](https://karabiner-elements.pqrs.org) config. Three complex-modification rules in the default profile:

- **caps_lock → hyper / escape** — held, it's `ctrl+opt+shift`; tapped alone, `escape`.
- **hyper+`hjkl` → arrow keys** — `ctrl+opt+shift+hjkl` sends left / down / up / right, so vim motions work in any app.
- **home row mods** (currently `"enabled": false`) — `f`/`d`/`s` held are left `cmd`/`opt`/`ctrl`, `j`/`k`/`l` the right-hand ones; tapped, the letter. Held means 150 ms (`basic.to_if_held_down_threshold_milliseconds`); another key inside that window cancels the hold and types the letter (`to_delayed_action.to_if_canceled`), so fast rolls stay letters. Listed after the hyper rule so `hyper+jkl` still reaches the arrows — Karabiner takes the first match.

Trade-offs, accepted: the letter lands on key-up, holding a home-row key never auto-repeats it (scroll with `hyper+j`/`k`), and only one home-row modifier at a time — `f+d` does not stack into `cmd+opt`. Karabiner has no real hold-tap engine (no permissive-hold or roll detection); if misfires pile up, [kanata](https://github.com/jtroo/kanata)'s `tap-hold-release` with `tap-hold-require-prior-idle` is the upgrade path, but it replaces Karabiner-Elements entirely rather than running beside it.

A third rule disabling `cmd+h` was deleted rather than kept as a switch. `cmd+H` is not a system hotkey — it's a **Hide** menu item in each app's own App menu, so a Karabiner rule can only swallow the key globally, which would also block the `cmd+h` binding VS Code needs. Freeing it per app is [`NSUserKeyEquivalents`](#vs_codekeybindingsjson) instead. If you ever do want it dead everywhere *except* VS Code, enable the rule and scope it:

```json
"conditions": [
    {
        "type": "frontmost_application_unless",
        "bundle_identifiers": ["^com\\.microsoft\\.VSCode$"]
    }
]
```

## `zed/`

[Zed](https://zed.dev) `settings.json` and `keymap.json`, from `~/.config/zed/`. Vim mode on a VS Code base keymap; the keymap ports `vs_code/keybindings.json` (hjkl pane/tab movement, `cmd-enter` terminal toggle) and says in its header comment how Zed's precedence differs from VS Code's.

Git Panel is a tree grouped by staging state (`git_panel.group_by: "staging"`); diffs are unified (`diff_view_style: "unified"`). `cli_default_open_behavior: "new_window"` makes `zed <path>` open its own window instead of joining the last one. In the terminal, `cmd-n` is a new file rather than a new terminal.

The `ssh_connections` block in the live `settings.json` is host-specific and deliberately not mirrored, same as the fish `club2` / `abha` aliases.

## SSH to the VPS over Tailscale (not versioned)

The VPS accepts SSH only on its `tailscale0` interface; public port 22 is closed by ufw. `~/.ssh/config` and `~/.ssh/known_hosts` stay out of this public repo, so set up each Mac by hand:

1. Install Tailscale (`cask "tailscale-app"` in the `Brewfile`), open it, approve the VPN prompt, and sign in to the same tailnet.
2. In `~/.ssh/config`, set the VPS host block's `HostName` to the server's Tailscale IP (`tailscale ip -4` on the server, or `tailscale status` on any Mac in the tailnet).
3. `known_hosts`: SSH stores host keys per name/IP, so the new Tailscale address is unknown and SSH asks to trust it. Don't type `yes` blindly. Get the known-good fingerprint from an entry already trusted: `ssh-keygen -lF <public-ip>` on this Mac (it trusted the old address), or `ssh-keygen -lF <tailscale-ip>` on a Mac already set up. Accept only if the prompt shows the same `ED25519 SHA256:…` value. The old public-IP entry can be removed with `ssh-keygen -R <public-ip>`.
4. Test with `ssh <host-alias> hostname`.

The server's node has Tailscale key expiry disabled in the admin console; otherwise it drops off the tailnet after 180 days and SSH is only reachable through the provider's web console.

### Rex on the VPS

The VPS runs a Rex server for the login user only, installed from a Mac without sudo. It connects over the SSH alias above, so nothing new listens on the network. To set it up again, or to add another Mac:

1. `rex server install --label vps ssh://<host-alias>` installs the server (skip it if the server exists) and adds the host for the CLI. On another Mac, `rex hosts add vps ssh://<host-alias>` is enough. Check with `rex hosts check`.
2. In Rex.app, run **Add Remote Host…** and enter `ssh://<host-alias>`. The app does not read the CLI's host list.
3. On the VPS, `rex skill setup` installs the Claude Code hook, so conversations resume after the server restarts.

Rex has no `tmux attach`: a live session opens only in a Rex app, never in Zed's terminal or plain SSH. With Zed, edit over its SSH connection and keep the terminals in Rex.app. Without an app, use `rex ls`, `rex capture -s <session>` and `rex send`.

The always-on Claude agents are `claude-rc@<project>.service` user units on the VPS, each in a Rex session named `claude-<project>`. Restarting `rex.service` interrupts all of them; they come back by themselves and continue their last conversation. `upd` on the VPS updates Rex but never restarts its server.

## Raycast (not versioned)

Nothing to commit — Raycast keeps its state in an encrypted `raycast-enc.sqlite` plus a `com.raycast.macos` plist that's mostly machine-local noise (per-monitor window position caches, analytics IDs, migration dates). None of it diffs or transplants.

To move it to a new machine: **Raycast Settings → Advanced → Export Settings & Data**, which writes a binary `.rayconfig`. Import through the same panel. Deliberately kept out of this repo: it's opaque to review, silently rots against reality, and if password-encrypted it's useless without the password anyway.

Worth recording since it's invisible in the export:

- Global hotkey — `cmd+space` (stored as `raycastGlobalHotkey = "Command-49"`).
- Store extensions (from `~/.config/raycast/extensions/*/package.json`): Ollama AI, Google Translate, Oxford Collocation Dictionary, Iconify, UUID Generator, Svgl, DevUtils, Visual Studio Code, Kill Process, Google Chrome, Change Case, Pomodoro, Password Generator.
- Per-command hotkeys live in the encrypted sqlite. When a keybinding elsewhere mysteriously stops firing, check Raycast Settings → Extensions and sort by the hotkey column — window-management commands like to sit on `cmd+ctrl` and `cmd+opt`, which is exactly where [the VS Code `hjkl` layers](#vs_codekeybindingsjson) live.

## `macos/defaults.sh`

macOS settings changed from stock, as `defaults write` commands. Run it on a fresh Mac, then log out and back in. It is safe to re-run.

- **Look:** Dark mode, scroll bars always shown, font smoothing off, tighter menu-bar icon spacing (`NSStatusItemSpacing` 6) so more fit beside the notch.
- **Keyboard:** F1–F12 are standard function keys. No popup when switching input source.
- **Trackpad:** tap to click, natural scrolling off, no two-finger swipe back/forward.
- **Windows:** double-clicking a title bar does not minimize, tiled windows have no margins, desktop icons hidden (`WindowManager HideDesktop`).
- **Dock:** auto-hide, on the left, icon size 47. Finder opens in list view.
- **App Shortcuts:** "Hide Visual Studio Code" is moved to `cmd+opt+ctrl+shift+h`, which frees `cmd+h` (see [VS Code](#vs_codekeybindingsjson)).
- **System shortcuts:** Spotlight `cmd+space` is off because Raycast owns it. The screenshot shortcuts are off because Vorssaint owns them. Previous input source is moved to `shift+ctrl+opt+p` and next input source is off. Show Desktop (F11), Quick Note (`fn+q`) and a few others are off. Entries are written as raw `AppleSymbolicHotKeys` XML so number and bool types survive; the old-style `{ enabled = 0; }` form stores them as strings.

Not scripted, set these by hand:

- **Input sources:** ABC, Russian – PC, Uzbek (Cyrillic). `defaults` cannot reliably add keyboard layouts.
- **Dock apps:** stored as file bookmarks that only work on this Mac.
- **Text replacements:** come through iCloud.
- **Language and region:** English (Uzbekistan), then Russian and Uzbek Cyrillic.

To re-sync, read each key back with `defaults read` (or `defaults -currentHost read` for per-host keys) and regenerate the `hk` lines from `defaults export com.apple.symbolichotkeys -`.

## `claude/settings.json`

Global Claude Code settings, copied from `~/.claude/settings.json`.

- **Model:** Opus at `high` effort, `latest` update channel, `dark-ansi` theme. `modelSettings` gives every model a 500k-token `autoCompactWindow`, Fable 5.2 `xhigh` effort and Sonnet 5.6 `high`.
- **Permissions:** `auto` default mode, with the permission prompts for auto and dangerous mode skipped. Auto mode always allows edits under `.claude/skills/` plus `dotnet build`/`dotnet test`, and soft-denies `az * delete`. The live `autoMode.environment` block (work org context), `additionalDirectories` (work repos path) and the `PreToolUse` hook are work-only and not mirrored. Tools denied: plan mode, `AskUserQuestion`, cron, `SendMessage`, notebooks and a few others.
- **Bash output:** `BASH_MAX_OUTPUT_LENGTH` is 12000 characters; longer output goes to a file and Claude sees a short preview, which keeps logs out of the context.
- **Off:** claude.ai connectors, bundled skills, workflows, artifacts, and AI attribution in commits and PRs (`attribution` texts are empty).
- **Manual-only skills:** `skillOverrides` sets the `anthropic-skills` for office files, widgets, browser and computer use, and a few others to `user-invocable-only`: Claude never starts them itself, but they still run when called by name.
- **Plugins:** `caveman`, `ponytail` and [`claude-hud`](#claude-hud), each with its GitHub marketplace listed so a fresh machine can install them, plus `mattpocock-skills` from the built-in `claude-plugins-official` marketplace.
- **Status line:** points at the claude-hud wrapper below.

`settings.local.json` (one-off `Bash` allows) and the `settings.json.bak*` files are not mirrored. The `SessionStart` hook tells Claude which [Rex](#rex) pane it runs in, and does nothing where Rex is not installed.

## `claude/CLAUDE.md`

Global instructions for Claude Code, goes to `~/.claude/CLAUDE.md`. It makes every session finish a task with a fixed-shape report, use [`tbx`](#terminal-browser) instead of Chrome, and follow the rules for syncing this repo: pull first, then decide each change one by one. Merge it into an existing file, do not overwrite: the live file also has a work-only section on compacting, not mirrored.

## `claude-hud/`

[claude-hud](https://github.com/jarrodwatts/claude-hud) status line for Claude Code. Install the plugin (`/plugin marketplace add jarrodwatts/claude-hud`, then enable `claude-hud@claude-hud`), then:

- `config.json` goes to `~/.claude/plugins/claude-hud/config.json`. Expanded layout with two fixed rows under the model/project line, context + cache timer and RAM + usage limits (`mergeGroups`, `elementOrder`); agents and todos appear only when there are some. The tools, config counts and session tokens lines are off. `sevenDayThreshold: 0` shows the Weekly bar always; the default 80 hides it until 80% of the weekly limit is used.
- `hud-statusline.sh` goes to `~/.claude/hud-statusline.sh`, with `"statusLine": {"type": "command", "command": "bash \"${CLAUDE_CONFIG_DIR:-$HOME/.claude}/hud-statusline.sh\"", "refreshInterval": 30}` in `~/.claude/settings.json`. It wraps the plugin's latest cached `dist/index.js`: Claude Code gives the status line no `/dev/tty`, so it reads the width from the parent process's terminal. When RAM and usage don't fit one row, it joins them with their bars removed. It also drops the Context, RAM, Usage and Weekly labels, shortens `(resets in X)` to `X`, and turns the cache expiry time into a countdown (`refreshInterval` keeps it moving). RAM is recalculated as app + wired + compressed, as in Activity Monitor and Vorssaint, because claude-hud skips compressed memory. Pass a column count (`hud-statusline.sh 100`) to test a width. Node is the newest mise-installed one, read from `~/.local/share/mise/installs` rather than the shim, which would resolve the cwd project's mise config and need it trusted; falls back to `node` on `PATH`.

## `terminal-browser/`

`tbx` is my fork of [terminal-browser](https://github.com/zenbu-labs/terminal-browser), a browser inside the terminal. The `extensions` branch adds Chrome extensions, private certificate authorities, and the `tbx` / `tbx-update` scripts. It is built from source, so it needs node and rust from [mise](#miseglobaltoml). Do not use the Homebrew or `curl` build: it has none of these.

`settings.json` goes to `~/.config/terminal-browser/settings.json`: telemetry off, toolbar on, four extensions. `tbx` copies the extensions (Vimium, Dark Reader, Unhook, Stands AdBlocker) from Chrome's Default profile, so install them in Chrome first.

Install on a new Mac, from this repo's folder:

```sh
mkdir -p ~/.local/bin ~/.config/terminal-browser ~/.claude/skills
cp -n terminal-browser/settings.json ~/.config/terminal-browser/settings.json
git clone -b extensions https://github.com/mirzaevaziz/terminal-browser.git ~/Projects/self/terminal-browser
cd ~/Projects/self/terminal-browser
git remote add upstream https://github.com/zenbu-labs/terminal-browser.git
ln -sfn "$PWD/scripts/tbx" ~/.local/bin/tbx
ln -sfn "$PWD/scripts/tbx-update" ~/.local/bin/tbx-update
tbx-update
ln -sfn ~/.local/share/terminal-browser/app/skills/default/terminal-browser ~/.claude/skills/terminal-browser
```

`tbx-update` merges the newest upstream release, builds, tests and installs; run it again to update. Check with `tbx --version` (prints `local-<commit>`).

Not mirrored: the `certificates.authorities` setting and its `.pem` in `~/.config/terminal-browser/certificates/` (work-only), and sign-ins. Copy the certificate by hand and sign in again on each Mac.

## `vorssaint/com.vorssaint.utils.plist`

Vorssaint menu-bar utility settings — the `com.vorssaint.utils` defaults domain, with machine-local keys stripped: status-item positions, update and what's-new bookkeeping, `*Migrated` flags, onboarding state, last-used screenshot tool, settings window size, DDC brightness paths (they name this Mac's `IOService` display tree), fan-helper hash, the command-bar habit key and the shelf contents. What's left is the feature toggles (`featureAvailable.*`), menu-bar metrics, monitor alerts, notch layout, auto-quit exceptions, screenshot/recorder shortcuts and keep-awake.

Restore on a new machine with Vorssaint quit:

```sh
defaults import com.vorssaint.utils vorssaint/com.vorssaint.utils.plist
```

`defaults import` replaces the whole domain, so only run it on a fresh install. Re-sync by re-exporting the domain (`plistlib` load, drop the keys above, dump sorted) — the diff then shows only real setting changes.

## `handy/settings_store.json`

[Handy](https://handy.computer) speech-to-text settings (`brew install --cask handy`). Whisper Large v3 (Q8), push-to-talk, language `auto` (transcribes English and Russian) with spoken languages `en`, `ru`, filler-word removal on, and **Translate to English off**. With it on, Whisper outputs English for Russian speech. The toggle is hard to find in the UI, so this file is the reliable place to set it. Machine-local keys are stripped: post-processing API keys, onboarding and what's-new state, and microphone, output-device and GPU picks.

Restore with Handy quit:

```sh
cp handy/settings_store.json ~/Library/Application\ Support/com.pais.handy/settings_store.json
```

Handy fills the stripped keys with defaults. Download the model from Handy's Models screen after the first launch.

## `skills/`

Personal agent skills, packaged as `SKILL.md` files with frontmatter (`name`, `description`, etc.) — the format is agent-agnostic and works with any tool that loads SKILL files.

- **[`engineering/cleanup-branches`](skills/engineering/cleanup-branches/SKILL.md)** — Delete unwanted local branches from every git repo under the current working directory. Protects `main` / `master` / `develop` and the currently checked-out branch; confirms the full list before deleting.
- **[`engineering/create-branch`](skills/engineering/create-branch/SKILL.md)** — Create the same logically-named branch across one or more selected repos under the current working directory. Each repo resolves its own naming template via `git config branch.naming.template` (with a sensible default); branches are created locally from a freshly-fetched `origin/main`.
- **[`engineering/review-bundle`](skills/engineering/review-bundle/SKILL.md)** — Run three reviews (code-review, security-review, simplify) over the current diff, collect every finding into one markdown file, then hand it to `/grill-with-docs`.
- **[`engineering/writing-great-skills`](skills/engineering/writing-great-skills/SKILL.md)** — Reference for writing and editing skills: the vocabulary and principles that make a skill predictable. Manual-only (`disable-model-invocation`), with a `GLOSSARY.md` of its terms.

Not mirrored from `~/.claude/skills`: the `rcm-*` skills (work-only), `connect-gpu-server` (names a private host), `rex` (installed by [`rex skill setup`](#agent-skill-and-hook)), and `caveman`, `find-skills`, `herdr`, `socratic-tutor` (third-party).

## Third-party skills (not versioned)

Installed on each Mac, not copied into this repo.

- **mattpocock skills** come from the `mattpocock-skills@claude-plugins-official` plugin (`/plugin install mattpocock-skills@claude-plugins-official`), not the `npx skills` CLI. The plugin only reaches Claude Code. Copilot and the other agents read `~/.agents/skills`, so link the plugin's skills there through one pointer at the versioned plugin cache:

  ```sh
  P=$(ls -d ~/.claude/plugins/cache/claude-plugins-official/mattpocock-skills/*/ | sort -V | tail -1)
  mkdir -p ~/.agents/plugins && ln -sfn "${P%/}" ~/.agents/plugins/mattpocock-skills
  cd ~/.agents/skills && jq -r '.skills[] | ltrimstr("./")' ~/.agents/plugins/mattpocock-skills/.claude-plugin/plugin.json |
    while read -r s; do [ -e "$(basename "$s")" ] || ln -s "../plugins/mattpocock-skills/$s" "$(basename "$s")"; done
  ```

  The cache path changes on each plugin update. `upd-pkg` re-points the one link; re-run the block to add any new skills. Do not link them into `~/.claude/skills`, since Claude already loads them from the plugin.
- **`socratic-tutor`**: `npx skills add janestreet/agent_skills --skill socratic-tutor -g -y`. It installs to `~/.agents/skills` and symlinks into `~/.claude/skills`.
