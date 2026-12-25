# Claude skills

These are the skills that [k-stack](k-stack.md) builds on.

| Tool | What it is for |
|---|---|
| [pstack](#pstack) | Ways of working for agents: plan, delegate, review and prove the result. |
| [ponytail](#ponytail) | Keeps every change as small as it can be. |
| [codebase-memory](#codebase-memory) | A map of your code that agents can search. |
| [grill-me](#grill-me) | Interviews you about a plan until nothing is left open. |

Run the `claude`, `codex` and `npx` commands in a terminal. Type the commands that start with `/` inside Claude Code, and the ones that start with `$` inside Codex.

## Before you start

You need [Homebrew](https://brew.sh), Git and Node. Ponytail's hooks run on Node.

```bash
brew install git node
```

### Claude Code

You need a paid Claude plan or a Console account.

```bash
curl -fsSL https://claude.ai/install.sh | bash
```

This downloads Claude Code, checks its checksum and puts `claude` in `~/.local/bin`. It updates itself. You can [read the script](https://claude.ai/install.sh) first, or see the [setup guide](https://code.claude.com/docs/en/setup).

Open a new terminal and check it. pstack needs 2.1.292 or later.

```bash
claude --version
```

If `claude` is not found, add its folder to your PATH and open a new terminal:

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc
```

Run `claude` once and sign in.

### Codex (optional)

Skip this, and every Codex step below, if you only use Claude Code.

```bash
npm install -g @openai/codex
```

Run `codex` once and sign in. See the [Codex README](https://github.com/openai/codex) for other ways to install it.

## pstack

pstack is a set of skills for planning, delegating, reviewing and checking work. It also adds a hook that points each new session at its main skill, `poteto-mode`. Source: [michael-denyer/pstack-claude](https://github.com/michael-denyer/pstack-claude).

### Install

```bash
claude plugin marketplace add michael-denyer/pstack-claude
claude plugin install pstack@pstack-claude
```

For Codex:

```bash
codex plugin marketplace add michael-denyer/pstack-claude
codex plugin add pstack@pstack-claude
```

Start a new session after installing.

### Check

The list of skills should include `in-your-own-words` and `setup-pstack`.

```bash
claude plugin details pstack@pstack-claude
```

For Codex, `pstack@pstack-claude` should say `installed, enabled`:

```bash
codex plugin list
```

### Use

| Type | What it does |
|---|---|
| `/pstack:in-your-own-words` | Claude says what it thinks you want and what problem you are solving. Use it before work starts, to catch a misunderstanding early. |
| `/pstack:poteto-mode <task>` | Runs a task the full pstack way. |
| `/pstack:setup-pstack` | Optional. Chooses the model for each kind of work, and turns the session hook on or off. Without it, pstack uses its defaults. |

In Codex, type `$` and the skill name, such as `$in-your-own-words`, and pick it from the list.

### Update

```bash
claude plugin marketplace update pstack-claude
claude plugin update pstack@pstack-claude
```

For Codex, refresh the marketplace and add the plugin again:

```bash
codex plugin marketplace upgrade pstack-claude
codex plugin add pstack@pstack-claude
```

## ponytail

ponytail makes the agent write the smallest change that fully solves the task. It is on in every session once installed. Source: [DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail).

### Install

```bash
claude plugin marketplace add DietrichGebert/ponytail
claude plugin install ponytail@ponytail
```

The installer may say that some options are not set. They are optional.

In Codex, k-stack reads ponytail's rules from the Claude Code install, so you need nothing more for k-stack. To have ponytail on in every Codex session as well:

```bash
codex plugin marketplace add DietrichGebert/ponytail
codex plugin add ponytail@ponytail
```

Then run `codex`, open `/hooks`, trust ponytail's two hooks and start a new thread.

### Check

`ponytail@ponytail` should say `enabled`:

```bash
claude plugin list
```

Then type `/ponytail-help` in a new session. It shows the levels and commands.

### Use

| Type | What it does |
|---|---|
| `/ponytail lite`, `/ponytail full`, `/ponytail ultra` | Changes how strict it is. `full` is the default. |
| `/ponytail-review` | Reviews your current change for bugs, risks and code you do not need. |
| `/ponytail off` | Turns it off for this session. |

If a short name is not found, add the plugin name, such as `/ponytail:ponytail-review`.

### Update

```bash
claude plugin marketplace update ponytail
claude plugin update ponytail@ponytail
```

Start a new session afterwards. If you added it to Codex:

```bash
codex plugin marketplace upgrade ponytail
codex plugin add ponytail@ponytail
```

## codebase-memory

codebase-memory-mcp builds a graph of your code on your own machine. Agents use it to find where something is defined, what calls it and what a change affects. Source: [DeusData/codebase-memory-mcp](https://github.com/DeusData/codebase-memory-mcp).

### Install

For Claude Code only:

```bash
curl -fsSL https://raw.githubusercontent.com/DeusData/codebase-memory-mcp/main/install.sh | bash -s -- --clients=claude
```

For Claude Code and Codex:

```bash
curl -fsSL https://raw.githubusercontent.com/DeusData/codebase-memory-mcp/main/install.sh | bash -s -- --clients=claude,codex
```

Keep `--clients`. Without it, the installer sets up every supported coding tool it finds on your Mac. You can [read the script](https://github.com/DeusData/codebase-memory-mcp/blob/main/install.sh) first. It checks the download's checksum, then changes these:

| Where | What it adds |
|---|---|
| `~/.local/bin` | `codebase-memory-mcp`, and `install.sh` for updates |
| `~/.zshrc` | `~/.local/bin` on your PATH |
| `~/.claude.json` | the MCP server |
| `~/.claude/settings.json` | hooks that add graph context to searches, file reads and new sessions. They never block a tool. |
| `~/.claude/skills` and `~/.claude/agents` | one skill and three read-only agents |
| `~/.codex/config.toml`, `~/.codex/AGENTS.md` and `~/.codex/agents` | the same server, hooks and agents for Codex |
| `~/.agents/skills` | the skill for Codex |

Restart Claude Code. In Codex, open `/hooks` and trust the new hooks.

### Check

The second command should say `Connected`.

```bash
codebase-memory-mcp --version
claude mcp get codebase-memory-mcp
```

For Codex:

```bash
codex mcp get codebase-memory-mcp
```

### Use

Each project must be indexed once. Open Claude Code in the project and type:

```text
Index this project
```

Or do it from a terminal, in the project folder:

```bash
codebase-memory-mcp cli index_repository --repo-path "$PWD"
```

Then ask normal questions:

```text
What calls the function that saves an invoice?
```

```text
What could my current changes break?
```

See which projects are indexed:

```bash
codebase-memory-mcp cli list_projects
```

### Update

`codebase-memory-mcp update` only prints the update command. This is the one that updates. Use `--clients=claude` if you do not use Codex. It stops running codebase-memory sessions, so restart Claude Code and Codex afterwards.

```bash
bash ~/.local/bin/install.sh --clients=claude,codex
```

## grill-me

`grill-me` interviews you about a plan, a few questions at a time, each with a recommended answer. It starts nothing until you agree that the plan is clear. It is a small skill that only calls a second one, `grilling`, so install both. Source: [mattpocock/skills](https://github.com/mattpocock/skills/tree/main/skills/productivity).

### Install

For Claude Code only:

```bash
npx -y skills@latest add mattpocock/skills --skill grill-me --skill grilling --agent claude-code --global --yes
```

For Claude Code and Codex:

```bash
npx -y skills@latest add mattpocock/skills --skill grill-me --skill grilling --agent claude-code --agent codex --global --yes
```

This uses the [skills](https://github.com/vercel-labs/skills) installer. For both tools, it puts the files in `~/.agents/skills`, which Codex reads, and links them into `~/.claude/skills`. The installer sends anonymous usage data. Put `DISABLE_TELEMETRY=1` in front of `npx` to stop that.

Do not also install the `mattpocock-skills` plugin. You would get these skills twice.

### Check

Both skills should be listed:

```bash
npx -y skills@latest list --global
```

### Use

| Type | What it does |
|---|---|
| `/grill-me <your plan>` | Starts the interview. |
| `yes` | Accepts a recommended answer. Give the question number if there are several. |
| `grill me on this` | Starts the interview in the middle of a chat. |

In Codex, type `$grill-me`.

### Update

```bash
npx -y skills@latest update grill-me grilling --global --yes
```
