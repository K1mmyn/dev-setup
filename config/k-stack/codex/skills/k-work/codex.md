# Running the k commands in Codex

The instructions in `~/.claude/commands` are written for Claude Code and shared with it. They apply here with these differences. Where they disagree, this file wins.

## All commands

- The user types `$k-review-1` here instead of `/k-review-1`. Write the names with `$` in your replies.
- "Run the `<name>` skill with the Skill tool" means: read `~/.codex/skills/<name>/SKILL.md` and follow it with those arguments.
- When a command says to follow `~/.claude/k-stack/rules.md`, its "In Codex" part says where each skill is.
- Ignore `allowed-tools` and the other settings at the top of the files.
- The scripts in `~/.local/bin` (`k-work.sh`, `k-git.sh`, `k-show.py`, `k-pr.py`) need tmux, git's own folder, `~/.cache` or the network, which the sandbox blocks. Run them, and `git switch`, `git commit`, `git fetch`, `git merge` and `git push`, with escalated permissions from the start, and give a short reason. Run each one as its own command, starting with the script's path, so the user can allow that script. If the user says no, stop and say what could not be done. Never work around it.
- "Operation not permitted" or "error connecting" from tmux means the command ran inside the sandbox. It does not mean that tmux is missing.

## k-work

You are the lead, but you cannot start Claude teammates. Every task goes to a Codex agent in its own pane, so:

- Skip choosing between Claude and Codex, the Agent tool, its prompt, and `-a` in the grid command. If the user asked for Claude on a task, tell them to run `/k-work` in Claude Code for that.
- Still give every file to one task only. A task that shares files with another, or needs its result, waits until that one is finished and checked. The handoff text goes in its `codex-send` message.
- Write `codex` for every task in `k-work.sh begin`. Then run `codex-open` for each task, place the panes with `grid <count> -p <pane id> '<name>' ...`, and send each task when it can start, as "Working with Codex" says.
- A task that starts with `/` names a skill. Pass it on with `$` instead.
- Nothing calls you back when an agent finishes. Run `codex-wait <task number>` yourself, in the foreground with the longest wait you can, and keep waiting for it until it ends. With several agents working, wait for one after the other. A finished one keeps its reply until you ask for it. Do not end your turn while an agent is still working, unless you need the user.

## k-work-complete

There are no Claude teammates to ask to shut down. Everything else is the same.
