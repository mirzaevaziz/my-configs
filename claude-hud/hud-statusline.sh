#!/bin/bash
# claude-hud wrapper: bars stay while RAM + usage fit one row; dropped when they would wrap.
# Usage: hud-statusline.sh [columns]   (columns overrides stty, for testing)
# No /dev/tty under Claude Code's statusline, so read the size from the parent's terminal.
tty=$(ps -o tty= -p $PPID | tr -d ' ')
cols=${1:-$(stty size 2>/dev/null <"/dev/$tty" | awk '{print $2}')}
cols=${cols:-${COLUMNS:-120}}
export COLUMNS=$(( cols > 4 ? cols - 4 : 1 ))
plugin_dir=$(ls -d "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"/plugins/cache/*/claude-hud/*/ 2>/dev/null | awk -F/ '{ print $(NF-1) "\t" $(0) }' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+[[:space:]]' | sort -t. -k1,1n -k2,2n -k3,3n -k4,4n | tail -1 | cut -f2-)

# newest mise-installed node, not the shim: a shim would resolve the cwd project's mise config (and need it trusted)
node=$(ls -d "$HOME"/.local/share/mise/installs/node/*/bin/node 2>/dev/null | sort -V | tail -1)
[ -x "$node" ] || node=$(command -v node)

input=$(cat)  # read once: the hud and the cache countdown both need it

# prompt cache countdown: the hud can only print "until 08:32 AM"
left=''  # no expiry found: keep the hud's own text
if [[ $input =~ \"prompt_cache\":[[:space:]]*\{[^}]*\"expires_at\":[[:space:]]*([0-9]+) ]]; then
  secs=$(( BASH_REMATCH[1] - $(date +%s) ))
  if (( secs < 60 )); then left='<1m'; else left="$(( secs / 60 ))m"; fi
fi
esc=$'\033'

# RAM as Activity Monitor counts it (app + wired + compressed); the hud skips compressed memory.
# "used_gb total_gb percent", or empty: then the hud's own numbers stay
ram=$({ sysctl -n hw.memsize; vm_stat; } 2>/dev/null | LC_ALL=C awk '
  NR == 1 { total = $1 }
  /page size of/ { for (i = 1; i < NF; i++) if ($i == "of") page = $(i + 1) }
  /^Anonymous pages:/ { n += $NF; seen++ }
  /^Pages purgeable:/ { n -= $NF; seen++ }
  /^Pages wired down:/ { n += $NF; seen++ }
  /^Pages occupied by compressor:/ { n += $NF; seen++ }
  END { if (total && page && seen == 4) printf "%.1f %.0f %.0f", n * page / 2^30, total / 2^30, n * page / total * 100 }
')

printf '%s' "$input" | "$node" "${plugin_dir}dist/index.js" | awk -v ram="$ram" '
  # redraw the RAM bar and numbers from ram, with the hud colours for 75% and 90%
  function fixram(s,   r, seg, w, full, c, bar, i) {
    if (split(ram, r, " ") != 3 || !match(s, /Approx RAM *\033\[0m \033\[[0-9;]*m(█)*\033\[2m(░)*\033\[0m [0-9.]+ GB \/ [0-9.]+ GB \(\033\[[0-9;]*m[0-9]+%/)) return s
    seg = substr(s, RSTART, RLENGTH); w = gsub(/█|░/, "", seg); full = int(r[3] * w / 100 + 0.5)
    c = r[3] >= 90 ? "\033[31m" : r[3] >= 75 ? "\033[95m" : "\033[94m"
    for (i = 1; i <= w; i++) bar = bar (i == full + 1 ? "\033[2m" : "") (i <= full ? "█" : "░")
    if (full >= w) bar = bar "\033[2m"  # nobar() expects the dim code even with no empty cells
    return substr(s, 1, RSTART - 1) "Approx RAM\033[0m " c bar "\033[0m " r[1] " GB / " r[2] " GB (" c r[3] "%" substr(s, RSTART + RLENGTH)
  }
  function nobar(s) { gsub(/\033\[[0-9;]*m(█)*\033\[2m(░)*\033\[0m /, "", s); return s }
  function flush() { if (held != "") print held; held = ""; joined = 0 }
  /\033\[2mApprox RAM/ { $0 = fixram($0) }
  /\033\[2mApprox RAM/ && !/\033\[2mUsage/ { flush(); held = $0; next }
  held != "" && /\033\[2mUsage/ { held = nobar(held) " │ " nobar($0); joined = 1; next }
  joined && /\033\[2mWeekly/ { held = held " | " nobar($0); next }
  { flush(); print }
  END { flush() }
' | sed -E 's/[(]resets in ([^)]*)[)]/\1/g; s/.[[]2m(Context|Approx RAM|Usage|Weekly) *.[[]0m //g; s#([0-9.]+) GB / ([0-9.]+) GB [(](.[[][0-9;]*m)([0-9]+%)(.[[]0m)[)]#\3\4 (\1/\2 GB)\5#' |
  if [ -z "$left" ]; then cat; else sed -E "s/(Cache$esc[[]0m $esc[[][0-9;]*m[^ ]* )until [^$esc]*/\1$left/"; fi

