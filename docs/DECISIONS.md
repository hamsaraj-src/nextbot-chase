# Decisions

Append new decisions at the bottom: date, decision, why, alternatives considered.

## 2026-11-27 — Godot instead of Unity
Owner will not use paid tech. Godot is MIT with no revenue threshold; Unity Personal requires a paid
plan above US$200K revenue/funding. Alternatives: Unity 6, Roblox, web (Three.js).

## 2026-11-27 — GDScript only
Simplest mobile export path, fastest iteration, plenty of examples. Alternative: C# via the .NET build.

## 2026-11-27 — Mobile renderer, Android first
The target is mid-range Android phones at 60 fps. Google Play costs US$25 once; iOS needs US$99/year
and a Mac, so it waits until the game earns.

## 2026-11-27 — Original characters and sounds only
The reference video's Nextbot is a copyrighted meme character. Shipping any meme, real person or
copyrighted song risks store takedowns. Placeholders are original SVGs and generated sounds.

## 2026-11-27 — Omniscient chase by default
Matches the genre and the reference video (bots behave as if they always know where the player is).
A Search state that lets players hide exists behind `NextbotData.can_lose_target`, off by default.

## 2026-11-27 — Keep GUT's bundled OFL fonts (dev only)
GUT ships Anonymous Pro, Courier Prime and Lobster Two under the SIL Open Font License 1.1, which is
not on the allowed-licence list in `CLAUDE.md`. They only style GUT's editor test panel and never
ship: `addons/gut` and `test/` must be excluded from every export preset (M4). Logged in `CREDITS.md`.
Alternative: delete the fonts from `addons/gut/fonts` (breaks GUT's GUI and every GUT update).

## 2026-11-27 — Godot via Homebrew cask, project settings written by Godot
Godot 4.7.2 stable (standard build) installed with `brew install --cask godot`, which also puts
`godot` on the PATH. Input actions use physical keycodes (layout-independent WASD) on all devices.
GDScript warnings in `res://addons` stay excluded (4.7 `directory_rules` default), so the
`untyped_declaration = Error` rule applies only to our own code. `docs/` has a `.gdignore` so the
reference images are never imported or exported as game assets.
