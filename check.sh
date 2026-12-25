#!/bin/bash
# Check what this repo has installed. Changes nothing. Exits 1 if something is missing.
# Usage: ./check.sh [ghostty|aerospace|tmux|nvim|claude|codex|k-stack]...   (default: all)
cd "$(dirname "$0")" || exit 1
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
bad=0
ok() { printf '  ok       %s\n' "$1"; }
no() { printf '  %-8s %s\n' "$1" "$2"; bad=1; }
has() { if command -v "$1" >/dev/null; then ok "$1"; else no MISSING "$1"; fi; }
there() { if [ -e "$2" ]; then ok "$1"; else no MISSING "$1"; fi; }
same() { # <file or folder in this repo> <installed>
  if [ ! -e "$2" ]; then no MISSING "$2"; elif diff -rq -x .git -x .DS_Store "$1" "$2" >/dev/null; then ok "$2"; else no DIFFERS "$2"; fi
}
says() { # <name> <text to find> <command>...
  local name=$1 text=$2; shift 2
  if "$@" 2>/dev/null </dev/null | grep -q -- "$text"; then ok "$name"; else no MISSING "$name"; fi
}
skill() { # <name> <folder>...
  local name=$1 dir; shift
  for dir in "$@"; do [ ! -e "$dir/$name/SKILL.md" ] || { ok "skill $name"; return; }; done
  no MISSING "skill $name"
}

[ $# -gt 0 ] || set -- ghostty aerospace tmux nvim claude codex k-stack
for part in "$@"; do
  echo "$part"
  case "$part" in
    ghostty)
      there Ghostty.app /Applications/Ghostty.app
      config="$HOME/Library/Application Support/com.mitchellh.ghostty/config.ghostty"
      settings() { grep -vE '^[[:space:]]*(#|$)' "$1"; }
      if [ ! -e "$config" ]; then no MISSING "$config"; elif [ "$(settings "$config")" = "$(settings config/ghostty/config.ghostty)" ]; then ok "$config"; else no DIFFERS "$config"; fi ;;
    aerospace) there AeroSpace.app /Applications/AeroSpace.app; same config/aerospace/aerospace.toml ~/.aerospace.toml ;;
    tmux)
      has tmux; has fzf
      same config/tmux/tmux.conf ~/.tmux.conf
      same config/tmux/bin/tmux-hide.sh ~/.local/bin/tmux-hide.sh
      same config/tmux/bin/cheat ~/.local/bin/cheat
      same config/tmux/cheat/sheet.tsv ~/.config/cheat/sheet.tsv
      for plugin in $(sed -n "s|^set -g @plugin '.*/\(.*\)'|\1|p" config/tmux/tmux.conf); do there "plugin $plugin" ~/.tmux/plugins/"$plugin"; done
      there "tmux-thumbs is built" ~/.tmux/plugins/tmux-thumbs/target/release/thumbs ;;
    nvim)
      has nvim; has rg; same config/nvim ~/.config/nvim
      for plugin in $(sed -n 's|^ *{* *"[^"/]*/\([^"]*\)".*|\1|p' config/nvim/lua/plugin-list.lua | sort -u); do there "plugin $plugin" ~/.local/share/nvim/plugins/"$plugin"; done ;;
    claude)
      has claude; has node; has jq
      for plugin in pstack@pstack-claude ponytail@ponytail; do says "plugin $plugin" true jq ".enabledPlugins[\"$plugin\"]" ~/.claude/settings.json; done
      has codebase-memory-mcp
      says "codebase-memory in Claude Code" codebase-memory-mcp grep -o codebase-memory-mcp ~/.claude.json
      for name in codebase-memory grill-me grilling; do skill $name ~/.claude/skills; done ;;
    codex)
      has codex
      says "plugin pstack" 'pstack@pstack-claude' grep -o '^\[plugins."pstack@pstack-claude"' ~/.codex/config.toml
      if grep -q '^\[plugins."ponytail@ponytail"' ~/.codex/config.toml 2>/dev/null || [ -e ~/.claude/plugins/marketplaces/ponytail/skills/ponytail/SKILL.md ]; then ok ponytail; else no MISSING ponytail; fi
      has codebase-memory-mcp
      says "codebase-memory in Codex" codebase-memory-mcp grep -o '^\[mcp_servers.codebase-memory-mcp\]' ~/.codex/config.toml
      for name in codebase-memory grill-me grilling; do skill $name ~/.agents/skills ~/.codex/skills; done
      for dir in config/k-stack/codex/skills/*; do same "$dir" ~/.codex/skills/"$(basename "$dir")"; done ;;
    k-stack)
      has git; has python3; has jq; has tmux
      there "Google Chrome" "/Applications/Google Chrome.app"
      for file in config/k-stack/bin/*; do same "$file" ~/.local/bin/"$(basename "$file")"; done
      for file in config/k-stack/claude/commands/*; do same "$file" ~/.claude/commands/"$(basename "$file")"; done
      same config/k-stack/claude/k-stack/rules.md ~/.claude/k-stack/rules.md
      if command -v claude >/dev/null; then says "agent teams are on" 1 jq -r '.env.CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS' ~/.claude/settings.json; fi ;;
    *) echo "  unknown part: $part" >&2; exit 2 ;;
  esac
done
[ $bad = 0 ] && echo "Everything is installed." || echo "Some things are missing or differ. See the guide in docs/ for each part."
exit $bad
