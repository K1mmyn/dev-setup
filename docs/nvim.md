# Neovim

This guide installs Neovim and the config in [`config/nvim`](../config/nvim). The config also lives at [K1mmyn/kim-nvim](https://github.com/K1mmyn/kim-nvim). The copy here is newer.

Run every command from the root of this repo.

## Install

```bash
brew install neovim ripgrep git
```

ripgrep powers text search. Git downloads the plugins and drives the diff views.

The config was tested with Neovim 0.12.6. Homebrew installs the newest version, which may be later. If something breaks, look at `:checkhealth` first.

Icons need a Nerd Font. Ghostty has the icons built in. For another terminal, install a font and select it there:

```bash
brew install --cask font-hack-nerd-font
```

### Optional tools

Install these only if you use the key.

| Tool | Used by | Install |
|---|---|---|
| Codex | `Space` `c` `l` | `npm install -g @openai/codex` |
| PHP CS Fixer | `Space` `c` `c` | `brew install php-cs-fixer` |
| make | `Space` `m` `m` | `xcode-select --install` |

`npm` comes with Node (`brew install node`). If Codex is missing, the plugin offers to install it the first time you press its key.

## Copy the config

If you already have a config, move it away first:

```bash
if [ -e ~/.config/nvim ]; then mv ~/.config/nvim ~/.config/nvim.backup-$(date +%Y%m%d-%H%M%S); fi
```

If you used a different config before, move its plugins away too, so they do not load with this one:

```bash
if [ -e ~/.local/share/nvim ]; then mv ~/.local/share/nvim ~/.local/share/nvim.backup-$(date +%Y%m%d-%H%M%S); fi
```

Copy this one in. It does nothing if `~/.config/nvim` still exists, so move that away first.

```bash
mkdir -p ~/.config
[ -e ~/.config/nvim ] || cp -R config/nvim ~/.config/nvim
```

## First start

```bash
nvim
```

The first start needs the internet. [`lua/manage.lua`](../config/nvim/lua/manage.lua) clones each plugin in [`lua/plugin-list.lua`](../config/nvim/lua/plugin-list.lua) into `~/.local/share/nvim/plugins`. Neovim waits until all 19 are there, which takes about 20 seconds. Later starts skip this step.

If a download fails, you see errors such as `module 'telescope.actions' not found`. Fix the connection and start Neovim again. It downloads only what is missing.

Things to know:

- **Versions are not pinned.** You get the newest version of each plugin on the day you install. `nvim-pack-lock.json` is left over from an older setup and nothing reads it.
- **Plugins never update by themselves.** To update them, delete `~/.local/share/nvim/plugins` and start Neovim again.
- **Undo history** is kept in `~/.vim/undodir`, so undo still works after you close a file.

## Language servers

A language server gives you completion, go to definition and errors. Install only the ones you need. The config turns on all of these in [`plugin/lsp.lua`](../config/nvim/plugin/lsp.lua), and skips any that is not installed.

| Language | Install |
|---|---|
| C, C++ | `xcode-select --install` (includes `clangd`) |
| C# | See [C#](#c) |
| CSS, SCSS, Less, JSON | `brew install vscode-langservers-extracted` |
| Go | `brew install go gopls` |
| Haskell | `brew install haskell-language-server` |
| JavaScript, TypeScript | `npm install -g typescript-language-server typescript@6` |
| Lua | `brew install lua-language-server` |
| Nix | `cargo install --git https://github.com/oxalica/nil nil` (needs Rust and Nix), then `brew install alejandra` to format |
| PHP | `npm install -g intelephense` |
| Rust | `brew install rust rust-analyzer` |
| templ | `brew install templ` |
| Zig | `brew install zls` |
| C3 | Download `c3lsp` from its [releases](https://github.com/pherrymason/c3-lsp/releases). Put it on your PATH as `c3-lsp`, the name this config looks for. |
| D | Download `serve-d` from its [releases](https://github.com/Pure-D/serve-d/releases) and put it on your PATH. |

Keep `typescript@6`. TypeScript 7 does not include the `tsserver` that this language server needs.

### C#

This server needs .NET 10 or later.

```bash
brew install --cask dotnet-sdk
dotnet tool install --global roslyn-language-server --prerelease
```

The config runs it from `~/.dotnet/tools`, so your PATH does not matter. Open a file inside a solution or project and wait for the project to load. Error marks are turned off for C# on purpose.

### Format on save

If a language server can format, the file is formatted each time you save. PHP, C and C++ are left alone. For those, press `F3`.

### Colours

Neovim includes full syntax parsers for C, Lua, Markdown and Vim files. This config does not install any others, so other languages use Neovim's simpler colours. The function selections `af` and `if` work only in C and Lua for the same reason.

## Keys

The leader key is `Space`. `Ctrl-e` means hold Control and press `e`.

| Key | What it does |
|---|---|
| `Space` `f` `f` | Find a file |
| `Space` `f` `g` | Ask for text, then search all files for it |
| `Space` `f` `s` | Search for the word under the cursor |
| `Space` `f` `b` | List open files |
| `Space` `c` `d` | Open or close the file tree. Press `H` in it to show hidden files. |
| `Space` `a` | Add this file to the Harpoon list, a short list of files you are working on |
| `Ctrl-e` | Open the Harpoon list |
| `Ctrl-p`, `Ctrl-n` | Previous or next Harpoon file |
| `g` `d` | Go to definition |
| `Space` `f` `o` | Jump back |
| `g` `r` | List references |
| `K` | Show documentation |
| `g` `l` | Show the full error on this line |
| `F2` | Rename |
| `F3` | Format |
| `F4` | Code actions |
| `Space` `g` `v` | Open or close the Git diff |
| `Space` `g` `h` | Open or close this file's Git history |
| `Space` `g` `b` | Open or close the diff of this branch against `origin/HEAD` |
| `Space` `f` `t` | Open or hide the floating terminal. Press `Esc` `Esc` before you hide it. |
| `Esc` `Esc` | Leave typing mode in a terminal |
| `Space` `c` `l` | Open or close Codex |
| `Space` `u` | Open or close the undo history |

The `g`, `K` and `F` keys need a running language server.

The [config README](../config/nvim/README.md) lists the rest. Some of its entries are wrong. The code does this:

| Key | What it really does |
|---|---|
| `Ctrl-j`, `Ctrl-k` | Next, previous quickfix entry. The README has them the wrong way round. |
| `Space` `f` `g` | Searches text. It does not list Git files. |
| `Space` `f` `o` | Jumps back. It does not open recent files. |
| `Space` `d` `g` | Writes a comment for the function on this line, in C, Go, Rust or Python. It uses the config's own code, not `DogeGenerate`. |
| `Space` `r` `l` | Does not reload changed settings. Restart Neovim instead. |

## Check that it works

Start Neovim without a window. After the plugins are installed, this prints nothing:

```bash
nvim --headless +qa
```

Then open this repo's config and try the keys:

```bash
nvim config/nvim/init.lua
```

1. Press `Space` `f` `f`. A file list opens. Press `Esc` twice to close it.
2. Press `Space` `f` `g`, type `require` and press Enter. A list of matches opens.
3. Press `Space` `l` `i`. The report shows each language server. "Not executable" means that it is not installed, which is fine for languages you do not use.
