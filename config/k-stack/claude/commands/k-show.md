---
description: Show the change you made as a before and after web page with big red boxes around what changed
argument-hint: '[what to show, such as a file, commit or feature]'
allowed-tools: Bash(~/.local/bin/k-show.py:*), Bash(git diff:*), Bash(git show:*), Bash(git log:*), Bash(git status:*)
---

Read `~/.claude/k-stack/rules.md` first and follow it. Say in your own words what the page should show before you make it, unless another k command already did.

Show the user what changed, side by side, as a rendered web page. Do not take screenshots, start the app or change any project files.

What to show: $ARGUMENTS

If that is empty, show the change you made in this chat. If you made none here, use the uncommitted changes, or the last commit if there are none, and say which you used.

1. **Get both versions.** Read the real old and new code with git, or from your own edits in this chat when git does not have the old version. Leave out changes that are not part of this one.
2. **Draw both versions as HTML.**
   - If the change affects something people see, draw that part of the screen: the real markup from each version, with template code replaced by the same realistic sample values on both sides. Include enough around it to recognise the place. Use the project's own styles, by linking the CSS files it loads or copying the rules that apply.
   - If it affects behaviour that shows on screen, draw the screen as it looks in the same situation before and after.
   - If nothing on screen changes, show what the user would notice instead, such as the output, message or data for the same input. Show code only when there is nothing else to show.
   - The page around the drawings is dark. Draw app screens in their real colours, never darkened. For a drawing that is not an app screen, such as a table of data, a message or code, make it dark: start that section's `<!--SHARED-->` part with `<meta name="color-scheme" content="dark">`, and use only light text and dark backgrounds in its styles.
   - The two sides must differ only where the change makes them differ. Never invent a difference or improve the old or new version. If you had to guess at something, say so in your reply.
3. **Mark what changed.** Add `data-show="short label"` to each element that was added, removed, moved or altered, on every side where it appears. Mark the smallest element that contains the change. Use plain labels that say what changed, not numbers. The script draws the red boxes, numbers them and lists the labels underneath, so do not draw any yourself. It merges boxes that would overlap. If something was removed, mark it on the before side, and on the after side mark the place it used to be if that is still visible.
4. **Make the page** with one command. It opens in the browser and prints the file's path:

   ```
   ~/.local/bin/k-show.py '<title>' --base '<folder that relative CSS and image links start from>' <<'SHOW_END'
   <!--SHARED-->
   <link rel="stylesheet" href="css/site.css">
   <!--BEFORE-->
   <button class="btn" data-show="Old label">Save</button>
   <!--AFTER-->
   <button class="btn" data-show="New label">Save draft</button>
   SHOW_END
   ```

   When the change has clear parts, such as frontend, backend and database, give each part its own section: a `<!--SECTION: Frontend-->` line followed by its own `<!--BEFORE-->` and `<!--AFTER-->`. Each section also gets a page of its own. `<!--SHARED-->` before the first section is used by all of them. For a part that never shows on screen, draw what changes for someone using it, such as the table's columns, the request and response, or the result for the same input.

   Leave out `--base` if you link no files. Add `--width <px>` when the screen is meant to be narrower or wider than 1000 pixels. Scripts in the HTML do not run, so draw the finished state.
5. **Reply** with a link to the file and one line per red box saying what changed. Say what is sample data, and anything you could not draw faithfully.
