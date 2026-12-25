# Instructions for agents

This repo sets up a Mac: Ghostty, AeroSpace, tmux, Neovim, Claude skills, Codex and k-stack. Everything you need is here. Each guide in `docs/` has the exact commands, and `config/` has the files they install.

## When the user asks you to install this

1. Run `./check.sh`. It changes nothing and lists what is missing. Skip what is already there.
2. Ask the user once, in one message:
   - Which parts do they want? Default: all of them.
   - Do they use Claude Code, Codex or both?
   - Do they want the optional tools: Helium, Azure CLI, and language servers for Neovim?
   - If `check.sh` says a file differs from this repo: may you replace it? The guides back it up first.
3. Follow the guides in this order, from the root of this repo. Run the commands as written, and read each guide to the end before you start it.
   1. [docs/ghostty.md](docs/ghostty.md)
   2. [docs/aerospace.md](docs/aerospace.md)
   3. [docs/tmux.md](docs/tmux.md)
   4. [docs/nvim.md](docs/nvim.md)
   5. [docs/claude-skills.md](docs/claude-skills.md), for Claude Code
   6. [docs/codex.md](docs/codex.md), for Codex
   7. [docs/k-stack.md](docs/k-stack.md)
   8. codebase-memory, from [docs/claude-skills.md](docs/claude-skills.md#codebase-memory). Skip it in steps 5 and 6. Its installer stops running codebase-memory sessions, which may include yours, so it goes last.
4. Run `./check.sh` again, with only the parts they wanted, such as `./check.sh tmux nvim`. Fix what is missing.
5. Tell the user what you installed, what you skipped, where the backups are, and which of the steps below are left.

## Do not get stuck

- **Neovim's first start:** run `nvim --headless +qa` to download the plugins without opening a window.
- **Do not run `tmux`, `nvim`, `claude` or `codex` without arguments.** They take over the terminal. Leave that to the user.
- **With both Claude Code and Codex,** install all four skills from `docs/claude-skills.md`, running the Codex commands there too, and skip step 2 of `docs/codex.md` except trusting the hooks. Leave ponytail out of Codex: k-stack finds the Claude Code copy.
- **Signing in can wait.** Plugins and skills install without it, so carry on and leave sign-in to the end.
- **Repeating a step is safe.** The guides back up what they replace.
- **`~/.zshrc`:** add the `~/.local/bin` line once, not once per guide. For your own commands, run `export PATH="$HOME/.local/bin:$PATH"`.
- If a command fails, say so and show the error. Do not work around a permission or a password prompt.

## Only the user can do these

| Step | When |
|---|---|
| Install [Homebrew](https://brew.sh) if it is missing. It asks for their password | First |
| Run `claude` once and sign in | At the end |
| Run `codex` once and sign in, then trust the hooks in `/hooks` | At the end |
| Allow AeroSpace under Privacy & Security, Accessibility | When AeroSpace first opens |
| Run `az login` | Only for `/k-pr` |
| Set `macos-option-as-alt` in Ghostty | Only if their keyboard is not a U.S. layout |
| Restart Claude Code and Codex, inside tmux | At the end |

## When you change this repo

The files in `config/` are copies of the live files. Keep both the same. Never commit secrets, personal paths or company names: this repo is public.
