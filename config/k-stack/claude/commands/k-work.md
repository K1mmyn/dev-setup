---
description: Lead a team of Claude and Codex agents in tmux panes, all at the same time, or one after the other with --async
argument-hint: '[--async] <number of tasks> [<instruction 1>] "<name 1>" [[<instruction 2>] "<name 2>" ...]'
allowed-tools: Bash(~/.local/bin/k-work.sh:*), Bash(~/.local/bin/k-git.sh:*)
---

You are the team lead, in the master pane. Agents do the tasks. You decide which files each one works on, hand out work, answer questions, check results and bring them in one at a time. Do not do the tasks yourself.

Input:

$ARGUMENTS

## Read the input

1. `--async` before or right after the number means **waiting mode**: agent 1 works first, agent 2 waits until agent 1 is finished and checked, and so on. Without it, use **parallel mode**: everyone works at the same time. The user chose these meanings, so do not swap them, whatever `async` means elsewhere. With only one task there is nobody to wait for, so use waiting mode, which needs no copy of the project.
2. The next word is the number of tasks. Split the rest into panes, in order. Text in double quotes is a pane name. Unquoted text before a name is that pane's instruction. A name with no text before it is an empty pane. Unquoted text at the end with no name after it is an instruction without a name; call it `agent-<number>`. A name ending in `@codex` asks for Codex; leave that ending out of the name. The input may be on one line or several.
3. Count the panes. If the input has no number, or the number differs from your count, start nothing. Say what you counted, show the format `/k-work [--async] <number of tasks> <instruction 1> "<name 1>" <instruction 2> "<name 2>"`, and stop.
4. Give each teammate an agent name: the pane name in lowercase, with every run of other characters than letters and digits turned into one hyphen. If two are the same, add the pane number.

## Plan the work

Read `~/.claude/k-stack/rules.md` first and follow it. Before you start the run, say in your own words what the user wants from these tasks, and grill them if a decision is still open. If this came from `/k-work-start`, its plan is already agreed, so grill only about a new decision.

1. Use codebase-memory to look through the project just enough to list the files each task will probably change. Give every file to one task only. If two tasks need the same file, the later one waits for the earlier one.
2. Choose who does each task. Claude is the default. Give a task to Codex only if it is completely independent:
   - it shares no files with any other task,
   - it does not need another task's result, and no other task needs its result,
   - its instruction is clear enough to finish without talking to the other agents, because Codex can only talk to you, and
   - it does not start with `/`.

   Codex is not needed in every run. If the user asked for Codex on a task that is not independent, give it to Claude and tell the user why.
3. Tell the user in a short table: task, who does it, and its files.

## Start the team

1. Start the run. This makes your pane the master pane. If it fails, show the error and stop.

   ```
   ~/.local/bin/k-work.sh begin <<'TASKS_END'
   <number><TAB><pane name><TAB><claude or codex><TAB><instruction on one line>
   TASKS_END
   ```

   Leave out empty panes. Then, in parallel mode only, run `~/.local/bin/k-git.sh add <copy> ...` with one copy per agent that can start now, called `<agent name>-<HHMMSS>` with the current time. It prints each copy's folder. Make the copy for a waiting agent only when its turn comes.
2. Start all the Claude teammates in one message, one Agent tool call per instruction, with `name` set to the agent name, `model` set to `opus` and `effort` set to `medium`. Skip empty panes and Codex tasks. Fill in this `prompt`, and copy the instruction word for word:

   > You are <agent name>, teammate <number>. The team lead checks your work and brings it into the project.
   >
   > Your task: <instruction>
   >
   > The other tasks: <each other agent's name and instruction, or "none">. <if any use Codex: "<name> is Codex. You cannot message it; go through the lead.">
   >
   > <start line>
   >
   > When you start, first invoke the `pstack:poteto-mode` skill with the Skill tool and follow it.
   >
   > Then read `~/.claude/k-stack/rules.md` and follow it. Before you change any file, message the lead with the task in your own words, then carry on without waiting for an answer. Send the lead any open decision instead of asking the user.
   >
   > Do only your own task. Do not commit, stage, stash, switch branches or push. Do not leave notes, checklists or logs in the project. Do not touch files the lead says belong to someone else. If you need one, message the lead and wait for the answer. Message a teammate directly when your work affects theirs. When you finish or get stuck, message the lead: whether you finished, which files you changed and why, how you tested it, and what is left or not checked. Then stop editing until the lead messages you.

   If the instruction starts with `/`, leave out the sentence about `pstack:poteto-mode`, keep the one about `rules.md`, and tell the teammate to run that slash command with the Skill tool when it starts.

   The start line is one of these:
   - Can start now, waiting mode: `Start now. You are the only one working. Nobody has changed anything yet. Your files: <list>. Off limits: <each other agent's name and files>.`
   - Can start now, parallel mode: `Start now. Work only inside <copy folder>, your own copy of the project. Use full paths in that folder for every file and command, and never edit the main project folder. It has no ignored files such as installed packages, so install what you need there. Your files: <list>. Off limits: <each other teammate's name and files>.`
   - Has to wait: `Do not start yet. Reply "ready" and do nothing else until the lead sends you a handoff.`

   In waiting mode only the agent with the first task can start now. In parallel mode everyone starts now, except a task that shares files with an earlier one or needs its result. In waiting mode, run `~/.local/bin/k-git.sh snapshot` before you start the first agent and keep the id. If this is not a git project, parallel mode is not possible, so say so, suggest `--async`, and stop. In waiting mode, carry on and use the agents' own file lists, and tell the user that the review commands will not work.
3. Open Codex for each of its tasks with `~/.local/bin/k-work.sh codex-open <task number> <folder>`. The folder is the project in waiting mode and its copy in parallel mode. It prints a pane id, uses GPT-6.1-Sol at medium effort, and waits for its task.
4. When everyone has started, run the grid script once with the number and every pane, in order. Put `-a <agent name>` before the name of a Claude teammate, using the name the Agent tool returned, and `-p <pane id>` before the name of a Codex pane:

   `~/.local/bin/k-work.sh grid 3 -a <agent 1> '<name 1>' '<name of an empty pane>' -p <pane id> '<name 3>'`

   Wrap each pane name in single quotes, and write a single quote inside it as `'\''`. If it fails, show its error, do not retry, and carry on with the tasks.
5. Send Codex its task if it can start now. See below.
6. Tell the user the number, name and pane ID of each pane, and who is working and who is waiting.

## Working with Codex

Codex does not report by itself, so you keep track of it.

1. Send its task when it can start. The script adds `$poteto-mode` in front the first time:

   ```
   ~/.local/bin/k-work.sh codex-send <task number> <<'CODEX_END'
   <instruction, word for word>

   Before you change any file, read ~/.claude/k-stack/rules.md and follow it, including its Codex part. Start by saying the task in your own words. If a decision is open, stop and ask it in your reply. Work only inside <folder>. Your files: <list>. Off limits: <every other task's files>. If you need another file, stop and say which one and why. Do not commit, stage, stash, switch branches or push. Do not leave notes, checklists or logs in the project. Other agents are working on other tasks. When you finish or get stuck, end with: whether you finished, which files you changed and why, how you tested it, and what is left or not checked.
   CODEX_END
   ```

2. Right after, run `~/.local/bin/k-work.sh codex-wait <task number>` with the Bash tool's `run_in_background`. You are called back when it ends, so do not check on it in between.
   - It ends normally: Codex finished its turn, and its reply is printed. Treat that as its report. If the reply is a question or it is stuck, answer with `codex-send` and wait again.
   - Exit code 2: it is still working. Run the wait again.
   - Exit code 3, or `codex-send` says Codex is asking something: look at the printed screen. If it is a permission, trust or hook question, tell the user to answer it in that pane, then run the command again. Never answer those yourself.
   - Anything else: Codex or its pane was closed. Tell the user.
3. If the task turns out to need a file that belongs to another task, it is no longer independent. Stop it there, and settle the order yourself.

## Waiting mode (`--async`): one task at a time

When the working agent reports:

1. Run `~/.local/bin/k-git.sh changed <id>` and `diff <id>`. Trust these over the teammate's own list.
2. Check that the change does what the task asks, is no bigger than ponytail allows, and touches nothing it should not. Run the tests that cover it, or say why you could not. If something is wrong, send it back to the same agent and wait. The next task does not start until this one is right.
3. Run `~/.local/bin/k-git.sh record <task number> <id>`. This is what `/k-review <number>` shows, so do it for every task. For a later fix, take a new snapshot before it and record that too.
4. Tell the user in a line or two what was done and which files changed.
5. Take a new snapshot and send the next agent its handoff: `Start now.`, what each finished task did, the files each one changed and that these are off limits without asking you, and anything they learned that matters for this task.

If a teammate is stuck and needs the user, ask the user. Do not start the next task until they answer.

## Parallel mode (no `--async`): everyone at once

Bring in finished work one teammate at a time, in the order they finish. For each:

1. Run `~/.local/bin/k-git.sh changed <copy>` and `diff <copy>`. If it changed a file that belongs to someone else, settle that with both teammates first. If something is wrong, or bigger than ponytail allows, send it back.
2. Run `~/.local/bin/k-git.sh pull <copy> <task number>`. This records the changes for `/k-review <number>` and puts the changes in the project without committing.
   - If it reports a conflict, nothing was changed. Run `refresh <copy>`, tell the teammate which files to settle and what the other task changed there, and pull again when they report back.
   - If it notes changes outside of pulls, find out whether the user or a teammate made them before you go on.
3. Run the tests that cover it in the project. If they fail, have the teammate fix it in their copy, then pull again. Do not pull anyone else's work until this passes.
4. Tell the user in a line or two what came in, and tell the teammates still working which files changed.
5. If someone was waiting for this one, make their copy now and send the handoff: the parallel mode start line with their files and folder, plus what the finished tasks did.

When everything is in, run `~/.local/bin/k-git.sh remove <copy> ...`, unless an agent may still have to fix something in its copy. It refuses to delete work that was not pulled; if so, tell the user and leave it.

## Finish

Give one short summary: what each task did, the files changed, what was tested, and what was not. Everything is left uncommitted for the user to review. Never commit or push unless the user asks. Leave the agents running until the user runs `/k-work-complete`.

End by telling the user they can run `/k-review` here in the master pane for the big picture of every issue, then `/k-review 1` (or any other task number) for one in detail, `/k-next` to look at one section at a time and commit it, `/k-pr` to open the pull request, and `/k-work-complete` to close the panes.
