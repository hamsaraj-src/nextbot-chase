# Nextbot Chase (working title)

A free-to-play mobile first-person chase game in the style of Garry's Mod Nextbot videos, built with
Godot 4.7 and GDScript. Everything in the stack is free and open source.

## What's in this folder

| File | Purpose |
| --- | --- |
| `CLAUDE.md` | Rules, commands and conventions Claude Code follows in every session |
| `KICKOFF_PROMPT.md` | The first message to paste into Claude Code, plus prompts for later milestones |
| `docs/GAME_DESIGN.md` | The full design: loop, Nextbot, player, death sequence, levels, audio, tunables |
| `docs/ROADMAP.md` | Milestones M0–M6 with tasks and acceptance checks |
| `docs/TECH_STACK.md` | Every tool and its licence |
| `docs/DECISIONS.md` | Decisions made so far (Godot, GDScript, Android first, original art only) |
| `docs/reference/` | Key frames from the reference video, the lives timeline and the AI state diagram |
| `CREDITS.md` | Third-party assets and licences (keep it current) |

## Before you start

1. Install Godot 4.7.x (standard build, not .NET) from https://godotengine.org.
2. Install Claude Code and Git.
3. Optional: `export GODOT=/Applications/Godot.app/Contents/MacOS/Godot` in your shell profile.
4. In this folder run `claude` and paste the prompt from `KICKOFF_PROMPT.md`.

## Reference

The design comes from a frame-by-frame analysis of "Hamood Habibi Nextbot Gmod" (Juno, YouTube).
The meme character in that video is copyrighted and is not used in this game.
