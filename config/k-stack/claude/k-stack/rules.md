# Rules for every k command

The k commands and the agents they start follow these rules. "Creating" means changing a project file, starting an agent, making a page, committing, or opening a pull request.

1. **Say it in your own words. Always do this before you create anything.** Run the `pstack:in-your-own-words` skill and write the result where the user or your lead can see it: what they want, what problem it solves, and what you are about to create. Then carry on without waiting, unless rule 2 stops you. Do it once per command or task, and again if the goal changes.
2. **Grill when a decision is still open.** If the work depends on a choice only the user can make, run the `grilling` skill (what `/grill-me` runs) and create nothing until the user confirms. If nothing is open, say so in one line and carry on. `/k-audit` is stricter: it always grills, and gives no `/k-work` command until the user has agreed on what to do. Never ask for a fact you can look up. An agent that is not the lead sends its open decisions to the lead instead of asking the user.
3. **Find code with codebase-memory.** Use the `codebase-memory` skill for where something is defined, what calls it and what a change affects. If the project is not indexed, index it first. Call `check_index_coverage` for the files you rely on. Use text search for plain text, settings and files the index does not cover. The index follows the main project folder, so read files that were changed in this run, or in an agent's own copy, directly.
4. **Build with ponytail.** Use the `ponytail:ponytail` skill at level full for every plan, fix and check, unless its rules are already loaded in this session: the smallest change that fully solves the task, including the callers and tests it affects.

If one of these is not installed, say which one and carry on with the others. Never skip one silently.

## In Codex

There is no Skill tool. Read the skill's file and follow it:

- in-your-own-words: your own `in-your-own-words` skill from pstack
- grilling: `~/.agents/skills/grilling/SKILL.md`, or `~/.codex/skills/grilling/SKILL.md` if that is missing
- codebase-memory: `~/.agents/skills/codebase-memory/SKILL.md`, or `~/.codex/skills/codebase-memory/SKILL.md` if that is missing
- ponytail: your own `ponytail` skill if you have it, or `~/.claude/plugins/marketplaces/ponytail/skills/ponytail/SKILL.md`
