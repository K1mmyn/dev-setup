---
description: Open an Azure DevOps pull request with before and after pictures from /k-show
argument-hint: '[target branch, work item number, "draft", or anything to mention]'
disable-model-invocation: true
allowed-tools: Bash(~/.local/bin/k-git.sh:*), Bash(~/.local/bin/k-show.py:*), Bash(git diff:*), Bash(git show:*), Bash(git log:*), Bash(git status:*), Bash(git fetch:*), Bash(git for-each-ref:*)
---

Read `~/.claude/k-stack/rules.md` first and follow it. Say in your own words what this pull request is for before you commit, merge or push anything.

Open a pull request on Azure DevOps for this work. `/k-next` has usually committed the work already. Running this command is the user's go-ahead to commit what is still staged, merge the latest develop into this branch, push this branch and open the pull request. It is not a go-ahead to complete it, turn on auto-complete, add reviewers or force-push.

Extra wishes: $ARGUMENTS

1. **Check what goes in.** Run `git fetch --prune origin` first. The target is the newest release branch, unless the user names another:

   `git for-each-ref --sort=-version:refname --count=1 --format='%(refname:lstrip=3)' 'refs/remotes/origin/RELEASE-*'`

   If there is no release branch, ask which branch to use. Then look at the status, the staged changes and this branch's own commits, which are the ones not in `origin/develop` or the target.
   - Commit only what is staged. If other changes are left unstaged or untracked, say which ones stay out. If this branch has no commits of its own, nothing is staged, and there are uncommitted changes, ask whether to include them, and stop until the user answers.
   - `git status` does not show new SQL scripts in a folder git ignores, such as release scripts. Run `~/.local/bin/k-git.sh changed all` to see them. If this work needs one that is not committed, add it with `git add -f -- <file>`.
   - Never commit test files, or notes, logs and scratch files. List staged test files with `git diff --cached --name-only | ~/.local/bin/k-git.sh tests`, and take them out with `git restore --staged -- <file>`, which keeps the files. Do the same for the others.
   - Check the branch's own commits too, with `git diff --name-only origin/develop...HEAD | ~/.local/bin/k-git.sh tests`. If one of them contains test files, say which and ask what to do. Do not rewrite commits without a yes.
   - If there is nothing to put in, say so and stop.
   - If you see passwords, keys or other secrets, stop and say where.
2. **Get on a branch.** If this is `develop`, a release branch or another shared one, make a new branch from here, named the way this repository names its branches. If something is staged, commit it with a message in the style of the recent ones. If a commit hook fails, show the error and stop. Never skip hooks.
3. **Bring in the latest develop, then push.** Always do this before pushing.
   - List what develop would add to the target: `git log --no-merges --oneline origin/<target>..origin/develop`. If the target is a release branch and the list is not empty, those commits would go into the release with this pull request. Show the user the list and ask whether to include them, unless they already said so. Do not merge or push until they answer. If they say no, merge `origin/<target>` instead of develop. If this branch already contains some of those commits, say so, because that alone does not take them out.
   - Run `git merge --no-edit origin/develop`. If it conflicts, list the files, run `git merge --abort` and stop. If git refuses because of changes that are not committed, say which files and stop. Never stash or discard them.
   - If the merge brought anything in, run the tests that cover this work again, or say why you could not. If they fail, stop before pushing.
   - Run `git push -u origin <branch>`. If it fails, show the error and stop. Never force-push.
4. **Make the pictures.** They must show this branch's own work as it is now, not what came from develop. Use the pages from this chat's last `/k-show` if they still do. If not, run the `k-show` skill with the Skill tool for this branch's own work (`git diff origin/develop...HEAD`, or against the target if develop was not merged), with sections when there are clear parts. Then save them as image files, using the page of each section when there are several:

   `~/.local/bin/k-show.py --photos <new temporary folder> <page> ...`

   Look at every picture before you use it. Fix the page if something is cut off, unreadable or wrong, or shows real customer data.
5. **Write the description** in exactly this format, about this branch's own work. Keep it under 3000 characters. Leave out both Example sections unless an API was added or changed. Write `{{file name}}` on its own line where a picture goes, and with several sections put a `### <section>` line above each. If nothing in the work can be shown as a picture, write "No visible change." there.

   ```
   ## Summary

   [Concise explanation of the problem and outcome.]

   ## Changes

   - [Implementation change]

   ## Example requests

   [Only when an API is added or changed. Show method, route, required headers, and a realistic placeholder payload.]

   ## Example response (success)

   [Only when an API is added or changed. Show the important success-response shape.]

   ## Notes

   - [Testing, deployment, migration, risk, or follow-up notes]

   ## Before

   {{1-frontend-before.png}}

   ## After

   {{1-frontend-after.png}}
   ```

   In Notes, say what was really tested and what was not, and that test files were left out if there are any. If commits from develop come along that the target does not have, list them there in one line. Add that the pictures are drawn from the code with sample data. Never put real tokens or customer data in an example. If your settings ask for a line at the end of pull requests, put it after the pictures.
6. **Open it.** Add `--draft` or `--work-item <id>` only if the user asked:

   ```
   ~/.local/bin/k-pr.py --title '<title>' --target <branch> --photos <folder> <<'PR_END'
   <description>
   PR_END
   ```

   If the branch already has an open pull request, give the link and ask before you use `--update`, because that replaces its title and description. If sign-in fails, ask the user to run `az login`.
7. **Reply** with the link, the branch it goes into, and what was left out.
