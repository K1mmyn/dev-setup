---
description: Go ahead and start the work from the last /k-audit
argument-hint: '[a note on what to change, such as "skip 2"]'
disable-model-invocation: true
---

This is the user's go-ahead to start the `/k-work` command at the end of the last `/k-audit` in this chat. The user was grilled about it during the audit, so do not ask for confirmation again. The `k-work` skill still says the goal in its own words first, but it grills the user only if the note opens a new decision.

Note from the user: $ARGUMENTS

1. **Find the command** under "Command for the agents" in the last audit in this chat.
   - No audit here: with a note, run the `k-audit` skill with the Skill tool on that text. Without one, ask what the issue is. Then stop. The user has not seen that plan yet, so they start it by running `/k-work-start` again.
   - The audit has no command yet, because the grilling is not finished: start nothing. Say so, take the note as an answer if it is one, and carry on with the `k-audit` grilling from where it stopped. When it is settled, give the work to start and stop.
   - The audit has no command, because nothing was wrong or no cause was found: say so and stop.
   - That command was already started in this chat: say so, and ask before you start it a second time.
2. **Apply the note**, if there is one. It can explain the issue, skip or pick tasks by number or name, or say how to do them, who does them, or whether to use `--async`, which makes each agent wait for the one before. Change the command to match, and add to each task what its agent needs to know from the note. Keep the count and the order right. Tell the user in a line or two what you changed, then carry on. Stop and ask only if you cannot tell what the note means, if it would leave nothing to do, or if it makes a cause in the audit wrong.
3. **Check** that the files the tasks name have not changed since the audit in a way that matters. If they have, say what changed and stop.
4. **Start it.** Run the `k-work` skill with the Skill tool, with everything after `/k-work` in the command as its arguments, word for word apart from the changes in step 2. Follow it to the end.
