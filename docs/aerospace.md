# AeroSpace

AeroSpace arranges windows for you, side by side or stacked, and gives you workspaces that you switch with the Option key. The config was tested with AeroSpace 0.21.3-Beta.

Run every command from the root of this repo.

## Install

You need macOS 13 or later.

```bash
brew install --cask nikitabobko/tap/aerospace
```

AeroSpace is not notarized by Apple. The Homebrew installer removes the download mark, so macOS does not warn you. See [its README](https://github.com/nikitabobko/AeroSpace#installation).

Helium is optional. Only one key uses it, Option + `.`, for a new browser window. Without Helium that key does nothing. To use another browser, change the app name on the `alt-period` line of your copy. `check.sh` then says that the file differs, which is fine.

```bash
brew install --cask helium-browser
```

## Copy the config

Back up what you have, then copy the file.

```bash
if [ -e ~/.aerospace.toml ]; then cp -p ~/.aerospace.toml ~/.aerospace.toml.backup-$(date +%Y%m%d-%H%M%S); fi
cp config/aerospace/aerospace.toml ~/.aerospace.toml
```

If `~/.config/aerospace/aerospace.toml` exists, move it away. AeroSpace reports an error when it finds two configs.

## Start

```bash
open -a AeroSpace
```

macOS asks for the Accessibility permission. Allow AeroSpace in System Settings, under Privacy & Security, Accessibility. It needs this to move windows.

After that it starts when you log in.

## Keys

The AeroSpace keys use **Option**, which the config calls `alt`.

### Windows

| Keys | Action |
|---|---|
| Option + `h` `j` `k` `l` | Go to the window on the left, below, above, on the right |
| Option + Shift + `h` `j` `k` `l` | Move the window that way |
| Option + `-` `=` | Make the window smaller or bigger |
| Option + `;` | Side by side. Again: change direction |
| Option + `'` | Stacked, with the edges showing. Again: change direction |
| Option + `/` | Close the window, and quit the app if it was the last one |

### Workspaces and monitors

| Keys | Action |
|---|---|
| Option + `1` to `4`, or `A` `D` `E` `F` `Q` `S` `W` `X` `Z` | Go to that workspace |
| Option + Shift + the same key | Send the window there |
| Option + Tab | Go back to the last workspace |
| Option + Shift + Tab | Move the workspace to the next monitor |
| Option + `b` `n` | Go to the previous or next monitor |

### Open things

| Keys | Action |
|---|---|
| Option + `m` | Finder |
| Option + `,` | New Ghostty window |
| Option + `.` | New Helium window |
| Option + Shift + `c` | Copy a screenshot of an area |

### Service mode

Press Option + Shift + `;`, let go, then press one of these:

| Key | Action |
|---|---|
| `r` | Reset the layout |
| `f` | Let the window float, or tile it again |
| Option + Shift + `h` `j` `k` `l` | Join with the window on that side |
| Backspace | Close all other windows in the workspace |
| Esc | Reload the config and leave |

## Good to know

- AeroSpace takes these keys before any app sees them, so Option no longer types special characters with them. Option + Space is free, so the [tmux](tmux.md) prefix still works.
- The config starts `sketchybar` when AeroSpace starts. It is not part of this setup. Without it, nothing happens.
- The config reloads when you save it. After the first install, reload it once by hand to turn that on.

## Check it

This prints nothing if the config is valid.

```bash
aerospace reload-config --dry-run
```

Reload it:

```bash
aerospace reload-config
```

Then press Option + `2` and Option + Tab. You go to workspace 2 and back.
