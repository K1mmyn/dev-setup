# Ghostty

The config was tested with Ghostty 1.4.0.

Run every command from the root of this repo.

## Install

```bash
brew install --cask ghostty
```

## Copy the config

On macOS the config is `~/Library/Application Support/com.mitchellh.ghostty/config.ghostty`.

Back up what you have, then copy the file.

```bash
dir="$HOME/Library/Application Support/com.mitchellh.ghostty"
mkdir -p "$dir"
if [ -e "$dir/config.ghostty" ]; then cp -p "$dir/config.ghostty" "$dir/config.ghostty.backup-$(date +%Y%m%d-%H%M%S)"; fi
cp config/ghostty/config.ghostty "$dir/config.ghostty"
```

Ghostty also reads `~/.config/ghostty/config.ghostty` if it exists. The file above loads later, so its values win.

## The setting

```ini
macos-titlebar-style = hidden
```

This hides the title bar and its three window buttons. The window keeps its frame and round corners. Everything else is Ghostty's default, including the font, JetBrains Mono.

You can no longer drag the window by its top edge. Ghostty's docs say to hold Option and drag the edge of the window frame instead.

## Reload

Press **Cmd+Shift+,** in Ghostty. The title bar setting only changes new windows, so open one with **Cmd+N**.

## The Option key

The tmux prefix is Option+Space. tmux only sees it if Ghostty sends Option as Alt.

Ghostty decides this with `macos-option-as-alt`. This config does not set it, so the default depends on your keyboard layout:

| Layout | Option acts as |
|---|---|
| U.S. Standard, U.S. International | Alt. The tmux prefix works |
| Any other | The macOS Option key, which types special characters. The prefix does not work |

On any other layout, add this line to `config.ghostty`, then reload.

```ini
macos-option-as-alt = true
```

Option then stops typing special characters. To keep them on the right Option key, use `left` instead of `true`, and press the prefix with the left Option key.

`tmux.conf` also names two characters that Option types on a U.S. layout:

| Character | Keys | In `tmux.conf` |
|---|---|---|
| `˜` | Option+Shift+N | Opens the scrollback in vim |
| `◊` | Option+Shift+V | Only removes an old binding |

While Option acts as Alt, those keys do not type the characters, so the `˜` binding does not run. To use it, set `macos-option-as-alt = left` and press right Option+Shift+N.

## Check it

`brew` does not always put `ghostty` on your `PATH`, so use the full path.

Check the file for errors. It prints nothing if the config is valid.

```bash
/Applications/Ghostty.app/Contents/MacOS/ghostty +validate-config
```

Show the settings that differ from the defaults. The list includes `macos-titlebar-style = hidden`.

```bash
/Applications/Ghostty.app/Contents/MacOS/ghostty +show-config
```

Read the docs for the Option key on your version.

```bash
/Applications/Ghostty.app/Contents/MacOS/ghostty +show-config --default --docs | grep -B 34 '^macos-option-as-alt'
```
