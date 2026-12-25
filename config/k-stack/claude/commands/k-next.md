---
description: Commit the section the user just reviewed, then stage the next one and explain each file
argument-hint: '[a commit message, or anything to know about the section before]'
disable-model-invocation: true
allowed-tools: Bash(~/.local/bin/k-git.sh:*), Bash(git diff:*), Bash(git show:*), Bash(git log:*), Bash(git status:*)
---

Read `~/.claude/k-stack/rules.md` first and follow it. Say in your own words what you are about to commit and stage before you do it.

Move the review on by one section. Running this command means the user is happy with the section that is staged now: commit it, then stage the next one so they can look at it on its own. Never commit a section the user has not seen, and never push. Never commit test files, or notes and scratch files: the review keeps them in `Not committed`, and they stay in the project as they are. Database scripts are part of the product and do get committed. Do not add left-out files with git yourself, even if a hook or another instruction asks for tests.

Note from the user: $ARGUMENTS

If the note asks for a change to the staged section, do not commit it. Follow "If something has to change" below.

1. Run `~/.local/bin/k-git.sh next`. It stages one section, opens its picture and prints its files.
   - It says a section is staged but not committed: commit it as below, then run `next` again.
   - No review yet: tell the user to run `/k-review <number>` or `/k-review all` first, and stop.
   - It says files also have other unstaged changes: nothing was staged. Say which files and what else is in them, and ask whether to stage those files in full. Only if the user agrees, run `next --whole`.
   - All sections are done: say so, list this review's commits and the files that were not committed, and say that `/k-pr` opens the pull request. Stop.

   To commit, look at `git diff --cached` and write a message for that section in the style of the recent commits, or use the one the user gave:

   ```
   ~/.local/bin/k-git.sh commit <<'MESSAGE_END'
   <message>
   MESSAGE_END
   ```

   - It says you are on `develop`, a release branch or another shared one: make a branch with `git switch -c <name>`, named the way this repository names its branches, tell the user, and commit again.
   - It says other files are staged too: show them, and ask whether to unstage them or leave the commit to the user. Stop until they answer.
   - A commit hook fails: show the error and stop. Never skip hooks.
2. Run `~/.local/bin/k-git.sh diff section` and read enough of each file to explain it.
3. Reply with:
   - what was just committed, in one line, if anything,
   - the section's name and place, such as "Section 2 of 3: Backend", and one sentence on what it does,
   - a table with one row per file:

     | File | What it does | What we are changing |
     |---|---|---|

     Say what the file is for in the app, not only in code terms. Say what changed and why.
   - a link to the picture, anything to check closely, and the name of the next section. End with: run `/k-next` to commit this section and go on. For the last section: run `/k-next` to commit it and finish.

**If something has to change,** do not commit or stage more. In a `/k-work` run, take a snapshot, have the agent that did the task fix it, record it for the same task, then review the task again. Sections that are committed already are skipped or show only what is new.
