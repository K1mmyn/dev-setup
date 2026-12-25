#!/usr/bin/env bash
# Run the tmux side of /k-work: the pane grid, Codex panes, and closing everything.
#
#   begin < tasks                  start a run with this pane as the master pane; one line per task:
#                                  number<TAB>pane name<TAB>claude or codex<TAB>instruction
#   codex-open <n> <folder> [--start < task]
#                                  open Codex for task <n> and print its pane id; without --start it waits
#   codex-send <n> < message       send Codex a task or a follow-up
#   codex-wait <n>                 wait until Codex finishes its turn, then print its reply
#                                  exit 2: still working after 9 minutes, 3: it seems to need someone
#   grid <count> [-a <agent>|-p <pane>] <name> ...
#                                  arrange the panes: a Claude teammate, a pane id, or an empty pane
#   check                          list what closing would lose; exit 1 if there is anything
#   finish                         close every pane this run made, except the master pane
set -u

CODEX_MODEL=gpt-6.1-sol
CODEX_EFFORT=medium
CODEX_SKILL='$poteto-mode'

die() { echo "k-work: $*" >&2; exit 1; }
SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"

# Codex calls this when a turn ends: codex-done <file> <json>
if [ "${1:-}" = codex-done ]; then
  python3 -c 'import json, sys; print(json.loads(sys.argv[1]).get("last-assistant-message") or "(no message)")' "$3" > "$2.new" && mv "$2.new" "$2"
  exit
fi

[ -n "${TMUX_PANE:-}" ] || die "must be run inside tmux (TMUX_PANE is not set)"
MASTER="$TMUX_PANE"
STATE=$(git rev-parse --path-format=absolute --git-path k-work 2>/dev/null) || STATE="$HOME/.cache/k-work/$(pwd | cksum | cut -d' ' -f1)"
mkdir -p "$STATE"

need_run() {
  [ -s "$STATE/run" ] || die "no /k-work run here"
  [ "$MASTER" = "$(cat "$STATE/master")" ] || die "run this in the master pane ($(cat "$STATE/master"))"
  RUN=$(cat "$STATE/run")
}
run_panes() { tmux list-panes -a -F "#{?#{==:#{@k_work},$1},#{pane_id},}" | grep .; }
own() { tmux set-option -p -t "$1" @k_work "$RUN"; }
is_shell() { case "$1" in zsh | -zsh | bash | -bash | sh | fish) return 0 ;; esac; return 1; }
# tmux expands #{...} and runs #(...) in titles and paths, so escape every #.
escape() { printf '%s' "${1//\#/##}"; }
number() { [[ "$1" =~ ^[1-9][0-9]*$ ]] || die "not a task number: $1"; }

codex_pane() {
  number "$1"
  PANE=$(cat "$STATE/codex-$1.pane" 2>/dev/null) || die "task $1 has no Codex pane"
  run_panes "$RUN" | grep -qx -- "$PANE" || die "the Codex pane for task $1 is closed"
}
screen() { tmux capture-pane -p -t "$PANE"; }
# tmux reports the shell that started Codex, so look for Codex under it.
codex_running() { pgrep -f codex -P "$(tmux display-message -p -t "$PANE" '#{pane_pid}')" >/dev/null; }

# Codex shows its model under the message box. Dialogs do not, and typing into one could approve something.
codex_ready() {
  local try
  for try in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
    ! screen | grep . | tail -3 | grep -qiE '^ *gpt-.* · ' || return 0
    sleep 1
  done
  screen | grep . | tail -20
  return 1
}

# Claude Code puts --agent-name in the command that starts a teammate's pane.
find_agent() {
  local try
  for try in 1 2 3 4 5 6 7 8 9 10; do
    tmux list-panes -s -t "$MASTER" -F '#{pane_id} #{pane_start_command} ' |
      awk -v a="$1" '{ gsub(/["'\''\\]/, ""); if (index($0, " --agent-name " a " ")) id = $1 } END { print id; exit !id }' && return
    sleep 0.5
  done
  return 1
}

# Names go in @name, which the pane border shows, because Claude and Codex change the pane title.
label() {
  tmux select-pane -t "$1" -T "$(escape "$2")"
  tmux set-option -p -t "$1" @name "$(escape "$2")"
  tmux set-option -pu -t "$1" pane-border-format
}

# place <pane to split> <-h|-v>: put the next pane beside or below it
place() {
  local i=${#ids[@]} id
  id="${panes[i]}"
  if [ -n "$id" ]; then
    tmux join-pane -d "$2" -s "$id" -t "$1"
  else
    id=$(tmux split-window -d "$2" -t "$1" -c "$(escape "$PWD")" -P -F '#{pane_id}') && own "$id"
  fi || {
    tmux select-pane -t "$MASTER"
    die "could not place pane $((i + 1)) (tmux error above); placed $i of $n. Agents not placed are still running in their own windows"
  }
  ids+=("$id")
  label "$id" "$((i + 1)): ${names[i]}"
}

cmd=${1:-}; [ $# -eq 0 ] || shift
case "$cmd" in
  begin)
    if [ -s "$STATE/run" ] && [ -n "$(run_panes "$(cat "$STATE/run")")" ]; then
      die "the last run in this folder still has panes open. Close it with /k-work-complete first"
    fi
    tasks=$(cat)
    ! grep -qvE $'^[1-9][0-9]*\t[^\t]+\t(claude|codex)\t.+$' <<<"$tasks" || die "each line must be: number<TAB>pane name<TAB>claude or codex<TAB>instruction"
    rm -rf "$STATE"; mkdir -p "$STATE"; printf '%s\n' "$tasks" > "$STATE/tasks"
    if git rev-parse --git-dir >/dev/null 2>&1; then
      git for-each-ref --format='delete %(refname)' refs/worktree/k-work/task | git update-ref --stdin
    fi
    echo "$MASTER" > "$STATE/master"
    date +%Y%m%d-%H%M%S-$$ | tee "$STATE/run"
    ;;

  codex-open)
    need_run; { [ $# -eq 2 ] || [ "$3" = --start ]; } || die "usage: codex-open <n> <folder> [--start < task]"; number "$1"
    folder=$(cd "$2" && pwd) || die "no folder $2"
    codex=$(command -v codex) || die "codex not found in PATH"
    done_file="$STATE/codex-$1.done"; rm -f "$done_file" "$STATE/codex-$1.sent"
    notify=$(python3 -c 'import json, sys; print("notify=" + json.dumps(sys.argv[1:]))' "$SELF" codex-done "$done_file")
    # Codex needs the PATH of this shell to find Node.
    line="export PATH=$(printf %q "$PATH"); $(printf '%q ' "$codex" -m "$CODEX_MODEL" -c "model_reasoning_effort=\"$CODEX_EFFORT\"" -c "$notify" -c check_for_update_on_startup=false -C "$folder")"
    if [ $# -eq 3 ]; then
      task=$(cat); [ -n "$task" ] || die "the task is empty"
      printf '%s %s' "$CODEX_SKILL" "$task" > "$STATE/codex-$1.task"
      touch "$STATE/codex-$1.sent"
      line+="\"\$(cat $(printf %q "$STATE/codex-$1.task"))\""
    fi
    PANE=$(tmux new-window -d -n codex -a -t "$(tmux display-message -p -t "$MASTER" '#{window_id}')" -c "$(escape "$folder")" -P -F '#{pane_id}' "$line; exec $(printf %q "${SHELL:-/bin/zsh}") -l") || die "could not open a pane"
    own "$PANE"; echo "$PANE" > "$STATE/codex-$1.pane"; echo "$PANE"
    ;;

  codex-send)
    need_run; [ $# -eq 1 ] || die "usage: codex-send <n> < message"; codex_pane "$1"
    codex_running || die "Codex has exited in $PANE"
    text=$(cat); [ -n "$text" ] || die "the message is empty"
    codex_ready || die "Codex is asking something in $PANE; nothing was sent. The user has to answer it there"
    [ -e "$STATE/codex-$1.sent" ] || text="$CODEX_SKILL $text"
    rm -f "$STATE/codex-$1.done"; touch "$STATE/codex-$1.sent"
    printf '%s' "$text" | tmux load-buffer -b k-work - && tmux paste-buffer -p -d -b k-work -t "$PANE" || die "could not send"
    sleep 1; tmux send-keys -t "$PANE" Enter
    ;;

  codex-wait)
    need_run; [ $# -eq 1 ] || die "usage: codex-wait <n>"; codex_pane "$1"
    [ -e "$STATE/codex-$1.sent" ] || die "Codex has no task yet"
    start=$SECONDS; still=$SECONDS; last=
    while [ $((SECONDS - start)) -lt 540 ]; do
      now=$(screen) || die "the Codex pane for task $1 was closed"
      codex_running || { echo "$now" | tail -20; die "Codex exited"; }
      [ "$now" = "$last" ] || { last=$now; still=$SECONDS; }
      # A helper agent's turn can end first, so the screen has to be quiet too.
      if [ -e "$STATE/codex-$1.done" ] && [ $((SECONDS - still)) -ge 4 ]; then cat "$STATE/codex-$1.done"; exit 0; fi
      # Codex redraws a timer while it works, so a long quiet screen means it is waiting for someone.
      if [ $((SECONDS - still)) -ge 45 ]; then echo "$now" | grep . | tail -25; echo "k-work: Codex has stopped and may need an answer" >&2; exit 3; fi
      sleep 1
    done
    echo "$now" | grep . | tail -15; echo "k-work: Codex is still working" >&2; exit 2
    ;;

  grid)
    need_run
    [[ "${1:-}" =~ ^[1-9][0-9]*$ ]] || die "usage: grid <count> [-a <agent>|-p <pane>] <name> ..."
    want=$1; shift; names=() panes=()
    while [ $# -gt 0 ]; do
      pane=""
      case "$1" in
        -a) [ $# -ge 2 ] || die "-a needs an agent name"
          pane=$(find_agent "$2") || die "no pane found for agent $2; are agent teams on? Restart Claude inside tmux and try again"
          own "$pane"; shift 2 ;;
        -p) [ $# -ge 2 ] || die "-p needs a pane id"
          run_panes "$RUN" | grep -qx -- "$2" || die "pane $2 is not part of this run"; pane=$2; shift 2 ;;
      esac
      panes+=("$pane"); names+=("${1:-agent-${#panes[@]}}")
      [ $# -eq 0 ] || shift
    done
    n=${#names[@]}
    [ "$n" -eq "$want" ] || die "expected $want, got $n; nothing was arranged"

    # Move the agents out first, so the grid is built from the master pane alone.
    for pane in "${panes[@]}"; do
      [ -z "$pane" ] || [ "$(tmux display-message -p -t "$pane" '#{window_panes}')" = 1 ] || tmux break-pane -d -s "$pane" || die "could not move pane $pane"
    done
    label "$MASTER" "0: master"
    ids=()
    place "$MASTER" -h                       # top right
    [ "$n" -lt 2 ] || place "$MASTER" -v     # bottom left
    [ "$n" -lt 3 ] || place "${ids[0]}" -v   # bottom right
    # Pane 4 on: split bottom left, bottom right, top right side by side, then every
    # new pane in turn, switching between stacked and side by side each round.
    if [ "$n" -gt 3 ]; then
      queue=("${ids[1]}" "${ids[2]}" "${ids[0]}"); pos=0 round=3 dir=-h
      for ((t = 3; t < n; t++)); do
        place "${queue[pos]}" "$dir"; queue+=("${ids[t]}"); pos=$((pos + 1))
        if [ "$pos" -eq "$round" ]; then
          pos=0 round=${#queue[@]}
          if [ "$dir" = -h ]; then dir=-v; else dir=-h; fi
        fi
      done
    fi
    tmux select-pane -t "$MASTER"
    echo "0: master  $MASTER"
    for ((i = 0; i < n; i++)); do echo "$((i + 1)): ${names[i]}  ${ids[i]}"; done
    ;;

  check)
    need_run; found=0
    for file in "$STATE"/codex-*.sent; do
      [ -e "$file" ] || continue; name=${file%.sent}
      if [ ! -e "$name.done" ] && run_panes "$RUN" | grep -qx -- "$(cat "$name.pane")"; then echo "Codex is still working on task ${name##*-}"; found=1; fi
    done
    for pane in $(run_panes "$RUN"); do
      IFS='|' read -r program start label <<<"$(tmux display-message -p -t "$pane" '#{pane_current_command}|#{?#{m:*--agent-name*,#{pane_start_command}},agent,}|#{@name}')"
      [ -z "$start" ] && ! grep -qx -- "$pane" "$STATE"/codex-*.pane 2>/dev/null && ! is_shell "$program" || continue
      echo "$program is running in pane $label"; found=1
    done
    if git rev-parse --git-dir >/dev/null 2>&1; then
      copies=$("$(dirname "$SELF")/k-git.sh" copies | sed -n 's/  not pulled$//p')
      [ -z "$copies" ] || { printf 'work not brought into the project: %s\n' $copies; found=1; }
    fi
    exit $found
    ;;

  finish)
    need_run; closed=0
    for pane in $(run_panes "$RUN"); do
      [ "$pane" = "$MASTER" ] || { tmux kill-pane -t "$pane" && closed=$((closed + 1)); }
    done
    [ "$(tmux display-message -p -t "$MASTER" '#{@name}')" != "0: master" ] || tmux set-option -pu -t "$MASTER" @name
    echo "closed $closed panes"
    ;;
  *) sed -n '2,18s/^# \{0,1\}//p' "$0" >&2; exit 1 ;;
esac
