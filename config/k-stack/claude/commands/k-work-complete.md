---
description: Close every pane and agent that /k-work opened
allowed-tools: Bash(~/.local/bin/k-work.sh:*), Bash(~/.local/bin/k-git.sh:*)
---

Close the panes and agents of this `/k-work` run. Keep this master pane and everything the run did not open.

1. Run `~/.local/bin/k-work.sh check`. Also look at which Claude teammates have not reported back on their last task.
2. If something would be lost (an agent still working, work not brought into the project, or a program running in a pane), say what, and ask whether to close anyway. Do nothing else until the user answers. Changes already in the project are safe and are not a reason to ask.
3. Ask each Claude teammate to shut down, all in one message. Do not wait for more than one reply from each.
4. Run `~/.local/bin/k-work.sh finish`. It closes only the panes this run made.
5. Run `~/.local/bin/k-git.sh copies`, and `~/.local/bin/k-git.sh remove <copy> ...` for the ones marked `pulled`. Keep the others and tell the user where they are: `.claude/worktrees/<copy>`.
6. Say in one or two lines what was closed and what was kept. The changes stay in the project, and `/k-review-<number>`, `/k-next` and `/k-pr` still work here.
