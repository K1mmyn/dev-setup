#!/usr/bin/env bash
# Hide a tmux pane in its own window, and bring back the last one hidden in this session.
# Usage: tmux-hide.sh hide|show <pane id>
set -u
pane=$2
get() { tmux display-message -p -t "$1" "$2"; }
say() { tmux display-message -t "$pane" "$1"; }
order() { tmux list-panes -t "$1" -F '#{pane_id}' | tr '\n' ' '; }

case "$1" in
hide)
  [ "$(get "$pane" '#{window_panes}')" -gt 1 ] || { say "This is the only pane in the window"; exit 0; }
  layout=$(get "$pane" '#{window_layout}'); panes=$(order "$pane")
  last=$(tmux list-panes -s -t "$pane" -F '#{@hide_number}' | sort -n | tail -1)
  tmux break-pane -d -n hidden -s "$pane" || exit 0
  tmux set -p -t "$pane" @hide_number $((${last:-0} + 1)) \; set -p -t "$pane" @hide_layout "$layout" \; \
    set -p -t "$pane" @hide_panes "$panes" \; set -p -t "$pane" @hide_window "$(get "$pane" '#{window_id}')"
  # A bright tab in the status bar. It goes away with the window when the pane comes back.
  tab='#[fg=#11111b,bg=#f9e2af,bold]  HIDDEN: #{?@name,#{@name},#{pane_current_command}}  #[default]'
  tmux set -w -t "$pane" window-status-format "$tab" \; set -w -t "$pane" window-status-current-format "$tab"
  ;;
show)
  # Skip panes that were already moved out of their hidden window by hand.
  id=$(tmux list-panes -s -t "$pane" -F '#{?#{==:#{@hide_window},#{window_id}},#{@hide_number} #{pane_id},}' | sort -n | tail -1 | cut -d' ' -f2)
  [ -n "$id" ] || { say "No hidden panes"; exit 0; }
  [ "$id" != "$pane" ] || { say "This is the hidden pane. Go to the window you want it in first"; exit 0; }
  layout=$(get "$id" '#{@hide_layout}'); panes=$(get "$id" '#{@hide_panes}')
  tmux join-pane -v -s "$id" -t "$pane" || exit 0
  for option in number layout panes window; do tmux set -pu -t "$id" "@hide_$option"; done
  # Same panes as when it was hidden: put everything back where it was.
  if [ "$(order "$pane" | xargs -n1 | sort)" = "$(xargs -n1 <<<"$panes" | sort)" ]; then
    i=0
    for want in $panes; do
      now=($(order "$pane"))
      [ "${now[i]}" = "$want" ] || tmux swap-pane -d -s "$want" -t "${now[i]}"
      i=$((i + 1))
    done
    tmux select-layout -t "$pane" "$layout" \; select-pane -t "$id"
  fi
  ;;
esac
