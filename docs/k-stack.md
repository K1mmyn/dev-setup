# k-stack

k-stack is a set of `/k-*` commands for Claude Code. They take one issue from "something is wrong" to an open pull request, with several agents working in tmux panes. The same commands work in Codex as `$k-*`.

## The rules every command follows

They are in one file, [rules.md](../config/k-stack/claude/k-stack/rules.md), so change them there and nowhere else.

1. **in-your-own-words**: say what you want and what is about to be made, before creating anything. This always happens.
2. **grill-me**: if a decision is still open, interview you about it and wait. If nothing is open, carry on. `/k-audit` always does this before it gives you a plan.
3. **codebase-memory**: find code, its callers and what a change affects through the code graph.
4. **ponytail**: make the smallest change that fully solves the task.

The agents that `/k-work` starts get the same rules. They send open questions to the lead, not to you.

## Before you start

- Finish [tmux](tmux.md) and [Claude skills](claude-skills.md) first.
- `git`, `python3` and `jq`.
- Google Chrome in `/Applications`. `/k-show` uses it to save pictures for pull requests.
- Azure CLI, only for `/k-pr`, which works with Azure DevOps and not with GitHub:

```bash
brew install azure-cli && az login
```

- Codex, only if you want `/k-work` to give it tasks. The model is set at the top of `k-work.sh`.

## Install

Run these from the root of this repo. They replace files with the same names, so make a copy first if you already have `k-*` commands.

Scripts:

```bash
mkdir -p ~/.local/bin && cp config/k-stack/bin/* ~/.local/bin/ && chmod +x ~/.local/bin/k-*
```

Claude commands and the shared rules:

```bash
mkdir -p ~/.claude/commands ~/.claude/k-stack && cp config/k-stack/claude/commands/*.md ~/.claude/commands/ && cp config/k-stack/claude/k-stack/rules.md ~/.claude/k-stack/
```

Codex skills, only if you use Codex. They read the Claude commands, so install those too:

```bash
mkdir -p ~/.codex/skills && cp -R config/k-stack/codex/skills/* ~/.codex/skills/
```

`/k-work` needs Claude's agent teams. This turns them on and keeps your other settings:

```bash
[ -s ~/.claude/settings.json ] || echo '{}' > ~/.claude/settings.json; cp ~/.claude/settings.json ~/.claude/settings.json.bak && jq '.env.CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS = "1" | .teammateMode = "auto"' ~/.claude/settings.json.bak > ~/.claude/settings.json
```

Then start `claude` again, inside tmux.

## Use

The usual order:

| Command | What it does |
|---|---|
| `/k-audit <issue>` | Finds what is wrong and why, then grills you about what to do. You get the plan only after you agree. Changes nothing. |
| `/k-work-start` | Starts the tasks from the last audit. Add a note to change them, such as `skip 2`. |
| `/k-review` | The big picture: what was done for every issue. |
| `/k-review 1` | Explains one issue in detail, section by section, with before and after pictures. Use any number, such as `/k-review 12`. `/k-review-1` to `/k-review-9` are shortcuts. |
| `/k-next` | Stages one section to look at. Run it again to commit that section and stage the next. |
| `/k-pr` | Opens the Azure DevOps pull request with the pictures. |
| `/k-work-complete` | Closes the panes and agents of the run. |

Useful on their own:

| Command | What it does |
|---|---|
| `/k-work 2 <task> "name 1" <task> "name 2"` | Starts tasks without an audit, all at the same time. Add `--async` to run them one after the other: agent 2 waits until agent 1 is finished and checked. |
| `/k-review all` | Reviews everything uncommitted, including changes the agents did not make. |
| `/k-show` | Shows one change as a before and after page. |

Run `/k-work`, `/k-work-start` and the task reviews in the same tmux pane. That is the master pane.

`/k-next` and `/k-pr` never commit test files. `/k-pr` expects a `develop` branch and `RELEASE-*` branches. If your project works differently, change `k-pr.md` and `k-next.md`.

## Check that it works

The scripts are found and run:

```bash
cd "$(git rev-parse --show-toplevel)" && ~/.local/bin/k-git.sh copies && ~/.local/bin/k-show.py --help
```

Then open `claude` inside tmux in any project and run `/k-audit` with a small issue. The reply should start by saying the issue in its own words.
