# Dev setup

How to set up my terminal, window manager, editor and Claude skills on a Mac. The guides are in `docs/`, and the files they install are in `config/`.

You need [Homebrew](https://brew.sh). Clone this repo and run every command from its root folder.

```bash
git clone https://github.com/K1mmyn/dev-setup.git
cd dev-setup
```

**Let an agent do it:** open Claude Code or Codex in this folder and type `Install this setup`. It follows [AGENTS.md](AGENTS.md), and tells you which steps only you can do.

Follow the guides in this order, because later ones use earlier ones:

1. [Ghostty](docs/ghostty.md): the terminal
2. [AeroSpace](docs/aerospace.md): windows and workspaces
3. [tmux](docs/tmux.md): panes, windows and sessions
4. [Neovim](docs/nvim.md): the editor
5. [Claude skills](docs/claude-skills.md): pstack, ponytail, codebase-memory and grill-me
6. [Codex](docs/codex.md): the same skills and commands in Codex. Skip it if you only use Claude Code.
7. [k-stack](docs/k-stack.md): my own `/k-*` commands, which use all four skills

Check what is installed at any time:

```bash
./check.sh
```

The files in `config/` are copies. After you change a live file, copy it back here.
