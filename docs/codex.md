# Codex

This sets up Codex with the same skills and k-stack commands as Claude Code. It works next to Claude Code or on its own.

Run every command from the root of this repo.

## 1. Install Codex

```bash
brew install node
npm install -g @openai/codex
```

Run `codex` once and sign in.

## 2. Install the skills

[Claude skills](claude-skills.md) says what each one is for.

### pstack

```bash
codex plugin marketplace add michael-denyer/pstack-claude
codex plugin add pstack@pstack-claude
```

### ponytail

If you also use Claude Code and installed ponytail there, k-stack finds it and you can skip this. If you only use Codex, install it:

```bash
codex plugin marketplace add DietrichGebert/ponytail
codex plugin add ponytail@ponytail
```

This also turns ponytail on in every Codex session.

### codebase-memory

Codex only:

```bash
curl -fsSL https://raw.githubusercontent.com/DeusData/codebase-memory-mcp/main/install.sh | bash -s -- --clients=codex
```

If you use both, run it once with `--clients=claude,codex` instead. [What it changes](claude-skills.md#codebase-memory).

### grill-me

Codex only:

```bash
npx -y skills@latest add mattpocock/skills --skill grill-me --skill grilling --agent codex --global --yes
```

If you use both, add `--agent claude-code` too.

### Trust the hooks

Open `codex`, type `/hooks` and trust the hooks from pstack, codebase-memory and ponytail. Codex does not run them until you do. Then start a new session.

## 3. Install the k-stack commands

Follow [Install in the k-stack guide](k-stack.md#install), including the Claude commands and rules, even if you do not use Claude Code. The Codex skills are short files that read those, so both tools always follow the same instructions. Only the last step, agent teams, is for Claude alone.

## Commands

Type `$` instead of `/`. Every command is there:

| Claude Code | Codex | What it does |
|---|---|---|
| `/k-audit <issue>` | `$k-audit <issue>` | Finds the cause, then grills you about what to do |
| `/k-work-start` | `$k-work-start` | Starts the plan you agreed on |
| `/k-work 2 …` | `$k-work 2 …` | Starts tasks at the same time. Add `--async` to run them one after the other |
| `/k-review` | `$k-review` | The big picture of every issue |
| `/k-review 12` | `$k-review 12` | One issue in detail |
| `/k-review-1` to `/k-review-9` | `$k-review-1` to `$k-review-9` | Shortcuts for issues 1 to 9 |
| `/k-review all` | `$k-review all` | Everything uncommitted |
| `/k-next` | `$k-next` | Commits the section you looked at and stages the next |
| `/k-show` | `$k-show` | A before and after page |
| `/k-pr` | `$k-pr` | Opens the Azure DevOps pull request |
| `/k-work-complete` | `$k-work-complete` | Closes the panes and agents |

The skills work the same way: `$grill-me`, `$in-your-own-words`, `$poteto-mode`.

## What is different in Codex

- **Every agent is Codex.** Codex cannot start Claude agents. Use `/k-work` in Claude Code to mix them.
- **Codex asks before it runs the k scripts.** They need tmux, git and the network, which its sandbox blocks. Allow each script when it asks.
- **Start Codex inside tmux** for `$k-work`, `$k-work-start` and the reviews of its tasks.
- **The model** for the agents is `CODEX_MODEL` at the top of `~/.local/bin/k-work.sh`. Change it if your account does not have that one.

The details that Codex follows are in [codex.md](../config/k-stack/codex/skills/k-work/codex.md).

## Check that it works

```bash
./check.sh codex k-stack
```

Then open `codex` in any project and type `$k-audit` with a small issue. The reply should start with the issue in its own words and end with questions.
