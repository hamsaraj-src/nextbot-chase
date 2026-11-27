# First message to paste into Claude Code

Open a terminal in this folder, run `claude`, and paste:

---

We're starting development of a mobile first-person Nextbot chase game in Godot 4.7 with GDScript.
Read CLAUDE.md, then docs/GAME_DESIGN.md, docs/ROADMAP.md, docs/TECH_STACK.md and docs/DECISIONS.md,
and look at the images in docs/reference/.

Then do Milestone M0 only:
1. Check `"$GODOT" --version` (my Godot is at <PATH TO GODOT — e.g. /Applications/Godot.app/Contents/MacOS/Godot>).
2. Complete every M0 task in docs/ROADMAP.md and run the acceptance checks.
3. Tick the boxes, commit, and give me a short summary plus anything I need to install or do.

Don't start M1 until I say so. Ask me before adding any addon or asset not listed in docs/TECH_STACK.md.

---

## Prompts for the following milestones

- **M1:** "Start M1 from docs/ROADMAP.md. Plan the tasks first and show me the plan, then build it.
  Stop at the playtest checkpoint and tell me exactly what to try."
- **After a playtest:** "Playtest notes: <what felt wrong>. Adjust only the .tres tuning values first;
  change code only if tuning can't fix it."
- **Each new session:** "Read CLAUDE.md and docs/ROADMAP.md, tell me where we are, then continue."
