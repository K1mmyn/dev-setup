# tmux

The config was tested with tmux 3.8. It is written for macOS and [Ghostty](ghostty.md).

Run every command from the root of this repo.

## 1. Install the programs

Install [Homebrew](https://brew.sh) first. Its installer also adds the Apple command line tools, which include git.

```bash
brew install tmux fzf rust
```

| Program | Needed for |
|---|---|
| `tmux` | tmux itself |
| `fzf` | The cheat sheet, and the session, link and tmux-fzf pickers. The formula includes `fzf-tmux`, which two plugins call |
| `rust` | Building the tmux-thumbs plugin. It has no ready-made download for Apple silicon |

macOS already has the rest: `bash`, `awk`, `vim`, `curl`, `pbcopy` and `open`.

## 2. Copy the files

Back up what you have. This does nothing on a clean Mac.

```bash
stamp=$(date +%Y%m%d-%H%M%S)
for f in ~/.tmux.conf ~/.local/bin/tmux-hide.sh ~/.local/bin/cheat ~/.config/cheat/sheet.tsv; do
  if [ -e "$f" ]; then cp -p "$f" "$f.backup-$stamp"; fi
done
```

Copy the new files.

```bash
mkdir -p ~/.local/bin ~/.config/cheat
cp config/tmux/tmux.conf ~/.tmux.conf
cp config/tmux/bin/tmux-hide.sh config/tmux/bin/cheat ~/.local/bin/
cp config/tmux/cheat/sheet.tsv ~/.config/cheat/sheet.tsv
chmod +x ~/.local/bin/tmux-hide.sh ~/.local/bin/cheat
```

If `~/.config/tmux/tmux.conf` exists, move it away. TPM reads its plugin list from that file instead of `~/.tmux.conf`.

tmux calls both helpers by their full path. To also type `cheat` in a shell, put `~/.local/bin` on your `PATH`.

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc
```

## 3. Install the plugins

Install TPM, the tmux plugin manager.

```bash
[ -d ~/.tmux/plugins/tpm ] || git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
```

Install the plugins listed in `~/.tmux.conf`. You do not need to open tmux.

```bash
~/.tmux/plugins/tpm/bin/install_plugins
```

Build tmux-thumbs. If you skip this, it asks to build itself the first time you use it.

```bash
(cd ~/.tmux/plugins/tmux-thumbs && cargo build --release --target-dir=target)
```

If tmux was already running, load the config into it.

```bash
tmux source-file ~/.tmux.conf
```

The link picker downloads one more small program, `xre`, from GitHub the first time you use it.

| Plugin | What it does |
|---|---|
| tpm | Installs and updates the others |
| tmux-sensible | Better defaults |
| tmux-yank | Copies to the macOS clipboard |
| tmux-resurrect | Saves and restores sessions |
| tmux-continuum | Saves and restores automatically |
| tmux-thumbs | Copies a path or word by its letter |
| tmux-fzf | Searchable menu for sessions, windows, panes and commands |
| tmux-fzf-url | Opens a link from the screen |
| catppuccin-tmux | Theme |
| tmux-sessionx | Session picker |
| tmux-floax | Floating terminal |

## 4. Font

The theme and pickers use Nerd Font icons. Ghostty needs no extra font. Its default font is JetBrains Mono, and it includes Symbols Nerd Font for the icons.

In another terminal, install a Nerd Font and select it in that terminal's settings.

```bash
brew install --cask font-jetbrains-mono-nerd-font
```

## 5. Start tmux

```bash
tmux
```

## Keys

The prefix is **Option+Space**. Press it, let go, then press the next key. Capital letters need Shift.

If the prefix does nothing, see [the Option key](ghostty.md#the-option-key).

### Panes

| After the prefix | Action |
|---|---|
| `v` | New pane on the right |
| `s` | New pane below |
| `h` `j` `k` `l` | Go left, down, up, right |
| `z` | Zoom the pane, and back |
| `,` `.` | Move the edge left or right |
| `=` | Move the edge up |
| `c` | Close the pane. Asks first |
| `N` | Name the pane |
| `b` | Hide the pane |
| `B` | Bring back the last hidden pane |
| `x` | Swap with the next pane |
| `X`, then a number | Swap with that pane |
| `[` | All panes side by side |
| `]` | All panes stacked |
| `m` | Mark the pane |
| `\` | Move the marked pane to the right of this one |
| `-` | Move the marked pane below this one |
| `*` | Type in all panes at once, and stop |
| `K` | Clear the screen |

### Windows and sessions

| After the prefix | Action |
|---|---|
| `Ctrl+c` | New window |
| `H` `L` | Previous or next window |
| `Ctrl+a` | Last window |
| `1` to `9` | Go to that window |
| `r` | Rename the window |
| `"` | List windows |
| `S` | List sessions |
| `o` | Find or start a session |
| `d` or `Ctrl+d` | Detach. Everything keeps running |

### Pop-ups, copy and config

| After the prefix | Action |
|---|---|
| `/` | Searchable cheat sheet |
| `p` | Floating terminal, open and close |
| `F` | tmux-fzf menu |
| `u` | Open a link from the screen |
| `Space` | Copy a path or word by its letter |
| `PageUp` | Scroll back. Then `v` selects, `y` copies, `q` leaves |
| `R` | Reload the config |
| `I` | Install new plugins |
| `U` | Update plugins |

The cheat sheet reads `~/.config/cheat/sheet.tsv`. Each line has four parts with a tab between them: app, group, keys, action. Delete the lines for tools you do not use.

### Known problems

- Prefix `P` does not hide the pane names, although `tmux.conf` sets it to. The floating terminal plugin loads later and takes the key for its own menu.
- Do not choose "pop current window" in that menu. In the tested version, the plugin script calls itself without end. To stop it, run `pkill -f 'tmux-floax/scripts/embed.sh'`.
- The `˜` key, which opens the scrollback in vim, does not work with Ghostty's default setting on a U.S. keyboard. See [the Option key](ghostty.md#the-option-key).

## Save and restore sessions

| After the prefix | Action |
|---|---|
| `Ctrl+s` | Save now |
| `Ctrl+r` | Restore the last save |

tmux-continuum also saves every 15 minutes while a client is attached. It restores the last save when the tmux server starts. It does neither if another tmux server is already running.

Saves are in `~/.local/share/tmux/resurrect`. They hold the sessions, windows, panes and folders. Only a few programs start again, such as vim, nvim, less and top. nvim opens its session if the folder has a `Session.vim` file.

To start once without the automatic restore, create this file before you start tmux. Delete it afterwards.

```bash
touch ~/tmux_no_auto_restore
```

## Check it

Run these inside tmux. From a script or an agent, start a separate server with `tmux -L check new-session -d`, write `tmux -L check` instead of `tmux` below, and end with `tmux -L check kill-server`.

```bash
tmux show -g prefix
```

This prints `prefix M-Space`.

```bash
tmux list-keys -T prefix | grep -E 'tmux-hide|cheat|floax|sessionx|thumbs|resurrect|fzf'
```

This prints lines for `b`, `B`, `/`, `p`, `P`, `o`, `Space`, `Ctrl+s`, `Ctrl+r`, `F` and `u`.

```bash
~/.tmux/plugins/tmux-thumbs/target/release/thumbs --version
```

This prints `thumbs 0.8.0`.

Then press Option+Space and `/`. The cheat sheet opens. Press Esc to close it.
