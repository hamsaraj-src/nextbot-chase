# Nextbot Chase — project instructions for Claude Code

A first-person mobile chase game in the style of Garry's Mod "Nextbot" videos. The player sprints,
drops, ledge-grabs and grapples through a liminal map while a pack of fast, flat, always-facing-you
image enemies (Nextbots) hunts them. Contact = instant ragdoll fling, 2.2 s grayscale death cam,
respawn. No HUD. The chase is the whole game.

Read before any work:
- `docs/GAME_DESIGN.md` — what the game is, every system, every tunable value
- `docs/ROADMAP.md` — milestones, tasks and acceptance checks (work strictly in order)
- `docs/TECH_STACK.md` — tools and licences
- `docs/DECISIONS.md` — decisions already made; append new ones
- `docs/reference/*` — frames from the reference video, the lives chart and the AI state diagram

## Hard rules

1. **Free and open source only.** No paid engines, plugins, assets or services. Allowed licences:
   MIT, BSD, Apache-2.0, zlib, CC0, CC-BY (CC-BY needs a line in `CREDITS.md`). Log every third-party
   addon or asset in `CREDITS.md` with source URL and licence before using it.
2. **No copyrighted characters, memes, photos of real people or songs.** The reference video uses a
   meme character; never reproduce it. Placeholder chasers are original creatures defined in
   `game/nextbot/looks/*.tres` (built in code; portraits rendered to `assets/sprites/chasers/`). Placeholder audio is generated (jsfxr-style) or CC0.
3. **Godot 4.7.x stable, GDScript only.** No C#, no GDExtension, no engine source changes.
4. **One milestone at a time.** Finish the current milestone's acceptance checks in `docs/ROADMAP.md`,
   tick them, summarise what changed, and stop for the user to playtest before starting the next.
5. **Never guess feel.** You can't play the game. For anything about feel (speed, camera, fun), make it
   tunable in a `.tres` resource, then ask the user to playtest and report back.

## Tech setup

- Engine: Godot 4.7.x (upgrade to 4.8 only after its stable release and only if the user agrees)
- Renderer: Mobile (`rendering/renderer/rendering_method="mobile"`). Physics: Jolt (default for new
  projects since 4.6). Physics ticks: 60.
- Target: Android first, then PC. iOS later.
- Godot binary: use `$GODOT` if set. macOS default: `/Applications/Godot.app/Contents/MacOS/Godot`.
  Check with `"$GODOT" --version` at the start of a session. If a CLI flag below errors, run
  `"$GODOT" --help` and adapt rather than guessing.

## Commands

```bash
# Re-import assets and surface parse errors without opening the editor
"$GODOT" --headless --path . --import

# Run a scene for N frames and quit (smoke test; watch stderr for SCRIPT ERROR)
"$GODOT" --headless --path . --quit-after 300 res://game/levels/graybox/graybox.tscn

# Unit + integration tests (GUT, godot_4_7 branch, in addons/gut)
"$GODOT" --headless -d --path . -s addons/gut/gut_cmdln.gd -gdir=res://test -ginclude_subdirs -gexit

# Regenerate placeholder music and menu sounds (then run the import)
"$GODOT" --headless --path . --script res://assets/audio/build_placeholder_audio.gd

# Rebuild a map (edit its build_*.gd, never the .tscn by hand; shared flow in game/levels/level_builder.gd)
"$GODOT" --headless --path . --script res://game/levels/village/build_village.gd      # Seaside Village
"$GODOT" --headless --path . --script res://game/levels/graybox/build_graybox.gd      # Atrium
"$GODOT" --headless --path . --script res://game/levels/backrooms/build_backrooms.gd  # Backrooms
"$GODOT" --headless --path . --script res://game/levels/garage/build_garage.gd        # Parking Garage

# Re-render the map-select preview images (needs a display; rebuild maps first)
"$GODOT" --path . --resolution 1280x720 --script res://assets/textures/maps/render_map_previews.gd

# Headless chase simulation: catch time, unstuck teleports and stuck time per zone (exit 1 = a zone never caught)
"$GODOT" --headless --path . --fixed-fps 60 res://test/integration/chase_sim.tscn

# Android debug build (needs export templates, JDK 17, Android SDK, debug keystore — see ROADMAP M4)
"$GODOT" --headless --path . --export-debug "Android" build/android/nextbot-chase-debug.apk
```

After every code change: run the import check, the smoke test and the tests. Treat any
`SCRIPT ERROR`, `Parse Error` or GDScript warning promoted to error as a failure to fix before moving on.

To look at the game yourself, use Movie Maker mode on a machine with a display
(`"$GODOT" --path . --write-movie /tmp/frames/frame.png --fixed-fps 30 --quit-after 120 <scene>`)
and read a few of the PNGs. Never claim you saw something you didn't render.

## Project layout (feature-first)

```
project.godot
addons/            third-party plugins only (gut now; func_godot in M3; admob in M5)
assets/            sprites/chasers, textures, audio/{sfx,music}, models, maps (TrenchBroom .map)
game/
  autoload/        events.gd (signal bus), game_state.gd, settings.gd (+ settings_data.gd), audio.gd
  player/          player.tscn, player.gd, camera_rig.gd, grapple.gd, player_tuning.gd, player_tuning.tres
  nextbot/         nextbot.tscn, nextbot.gd, nextbot_brain.gd, nextbot_data.gd, bots/*.tres
  director/        nextbot_director.gd
  death/           death_sequence.gd, ragdoll.tscn
  levels/          level_builder.gd, map_catalog.tres, village/, graybox/ (Atrium), backrooms/, garage/
  ui/              touch_controls.tscn, debug_overlay.tscn, menus later
test/unit/, test/integration/
docs/
CREDITS.md
```
Keep each script next to the scene that uses it.

## Code conventions

- Static typing everywhere (`var speed: float = 8.0`, typed function signatures). Set
  `debug/gdscript/warnings/untyped_declaration` to Error.
- Files and folders `snake_case`; `class_name` and node names `PascalCase`; constants `UPPER_SNAKE`.
- Units are metres and seconds. No magic numbers in scripts: tunables live in custom `Resource`
  classes (`PlayerTuning`, `NextbotData`, `DeathTuning`) saved as `.tres` and exposed with `@export`.
- Cross-system events go through the `Events` autoload (`player_caught`, `player_respawned`,
  `nextbot_spawned`). Parents call children directly; children signal up.
- Movement and AI in `_physics_process`; visuals in `_process`.
- Collision layers: 1 world, 2 player, 3 nextbot, 4 ragdoll, 5 grapple_surface, 6 nextbot_kill_zone.
- Input actions: `move_forward`, `move_back`, `move_left`, `move_right`, `jump`, `crouch`, `grapple`,
  `sprint`, `toggle_debug`. Mouse look on desktop, touch on mobile (M4).
- Small commits, one task per commit, message like `M1: nextbot repaths every 0.25 s`.

## Definition of done for any task

- Imports clean, smoke test runs 300 frames with no errors, GUT passes.
- New logic has a unit test where it's testable without rendering (state machine transitions,
  timers, tuning maths, spawn-point selection).
- Tunables added to the right `.tres`, not hard-coded.
- `docs/ROADMAP.md` checkbox ticked; `docs/DECISIONS.md` updated if you chose between options.
