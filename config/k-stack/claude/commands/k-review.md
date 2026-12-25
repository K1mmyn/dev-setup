---
description: The big picture of what was done for every issue, or with a number, one issue in detail with before and after pictures
argument-hint: '[nothing for every issue, a task number such as 12 for one in detail, or "all" for all uncommitted changes]'
allowed-tools: Bash(~/.local/bin/k-git.sh:*), Bash(~/.local/bin/k-show.py:*), Bash(git diff:*), Bash(git show:*), Bash(git log:*), Bash(git status:*)
---

Read `~/.claude/k-stack/rules.md` first and follow it. Walk the user through finished work so they can review it. Change no project files and stage nothing.

Task: $ARGUMENTS

- Nothing: give the big picture, below.
- A number: review that task in detail, below. Any task number works, however many tasks the run had.
- `all`: review everything uncommitted in detail, and use `all` where a task number goes below.

## The big picture

Run `~/.local/bin/k-git.sh review`. It lists every task of the run with its files, and the uncommitted files that belong to no task. If it says there is no run here, do the detailed review with `all` instead.

Read `~/.local/bin/k-git.sh diff task:<number>` for each finished task, enough to say correctly what it did. Save no sections and make no pictures. Reply in plain words, without code:

- Two or three sentences on the whole: what was wrong, and what is different now.
- Every issue, in order, with none left out:

  | # | Issue | What was wrong | What was done | State |
  |---|---|---|---|---|

  One short sentence in each cell. The state is done, still being worked on, or needs a look, with the reason.
- Real problems, anything not tested, and how the issues affect each other, if there is something to say.
- Files that belong to no task, in one line. `/k-review all` includes them.
- End with: run `/k-review <number>` to see one issue in detail, and name the one to start with. `/k-next` works after that.

## One in detail

A task review works only in the master pane. If the script says this is another pane, tell the user which pane to use and stop.

1. **Get the changes.** Run `~/.local/bin/k-git.sh review <number>` for the task and its files, and `~/.local/bin/k-git.sh diff task:<number>` for the changes (`diff all` for everything). Read enough of the code around them to explain them correctly. If nothing is recorded for the task, say whether it is still being worked on, and stop.
2. **Split them into sections** by the part of the system they belong to, such as Database, Backend, Frontend or Setup. Use only the ones that apply, and split a big one by feature. Put them in the order that is easiest to follow, usually database first. A file that fits two sections goes where it mostly belongs; mention it. Save the sections, with every changed file on one line:

   ```
   ~/.local/bin/k-git.sh plan <number> <<'PLAN_END'
   <section><TAB><file>
   PLAN_END
   ```

   **Only files that make the product work get committed.** Put everything else in a section called exactly `Not committed`: all test files, test data and snapshots, and also notes, handover documents, logs and scratch files. SQL scripts the product or its release needs are never left out, even in a folder git ignores. The script refuses a plan with test files anywhere else. If a file that gets committed needs one of these to build or run, such as a solution file that lists a new test project, say so. `Not committed` is not a review section: leave it out of the pictures.

3. **Make the pictures. Always do this.** Run the `k-show` skill with the Skill tool for these changes. Give it the same sections, with the same names in the same order, and add `--review` to its command. If nothing in the review gets committed, leave out `--review`.
4. **Reply** in plain words, without code unless it is needed:
   - The big picture in two to four sentences: what was wrong or missing before, and what is different now.
   - For each section: its name, **Before** (what was wrong), **Now** (how it was changed and why that fixes it), and a link to its picture.
   - The files that will not be committed, in one line each or grouped, and why. If a test was changed because the behaviour changed, say that the committed version of that test may now fail.
   - Anything worth a careful look: risky changes, things not tested, or changes the task did not ask for. If you find a real problem, say it first.
   - End with: run `/k-next` to stage the first section, <name>. Running it again commits that section and stages the next.
