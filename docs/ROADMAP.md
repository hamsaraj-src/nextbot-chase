# Roadmap

Work top to bottom. Tick each box when its check passes. At the end of every milestone: run all
checks in `CLAUDE.md`, summarise what changed, list what the user should playtest, and **stop**.

Week estimates are for one developer new to Godot; adjust after M1.

---

## M0 — Project setup (day 1)

- [x] Confirm `"$GODOT" --version` reports 4.7.x stable. If Godot isn't installed, stop and tell the user to install it from godotengine.org (standard build, not .NET).
- [x] `git init`; add `.gitignore` and `.gitattributes` (already in repo); first commit of the docs.
- [x] Create `project.godot`: name "Nextbot Chase", Mobile renderer, Jolt physics, 60 physics ticks, main scene `res://game/levels/graybox/graybox.tscn` (create an empty placeholder scene).
- [x] Create the folder layout from `CLAUDE.md`.
- [x] Define the input actions from `CLAUDE.md` (WASD, Space, C/Ctrl, Shift, right mouse or E for grapple, F3 for debug).
- [x] Name the physics layers from `CLAUDE.md` in project settings.
- [x] Add autoloads `Events`, `GameState`, `Settings` (minimal stubs; `Events` declares `player_caught`, `player_respawned`, `nextbot_spawned`).
- [x] Set `debug/gdscript/warnings/untyped_declaration` to Error.
- [x] Install GUT from the `godot_4_7` branch into `addons/gut`; add `.gutconfig.json`; add one passing test in `test/unit/test_sanity.gd`.
- [x] Create `CREDITS.md` (GUT, MIT).

**Acceptance:** import check clean; smoke test of the placeholder scene runs 300 frames with no errors; GUT passes; committed.

---

## M1 — Graybox chase (weeks 1–2)

Goal: answer "is running away fun?" with gray boxes.

- [x] Graybox level from CSG (with collision): a 40 m hotel-style corridor with 4 side doors, two square rooms with one door each, a stairwell between two floors, and a 3-storey atrium with balconies around a ground courtyard. Courtyard has the `PlayerSpawn` marker. Add 6 `NextbotSpawn` markers spread across the level.
- [x] `NavigationRegion3D` baked over the level; `NavigationLink3D` for each balcony drop. If CSG won't bake, convert those parts to `MeshInstance3D` + `StaticBody3D`.
- [x] `PlayerTuning` resource class + `player_tuning.tres` with every player value from `GAME_DESIGN.md` §9.
- [x] Player (`CharacterBody3D`): mouse look, walk/sprint, jump, air control, no fall damage. Temporary capsule arms.
- [x] `NextbotData` resource class + `bots/placeholder_a.tres`, `placeholder_b.tres`, `placeholder_c.tres` (different SVG faces and colours; same stats).
- [x] Three original placeholder SVG faces in `assets/sprites/nextbots/` (simple bold shapes, big eyes, high contrast; nothing resembling an existing character).
- [x] Nextbot scene: `Sprite3D` (fixed-Y billboard, unshaded, ~2.2 m tall), `NavigationAgent3D`, kill-zone `Area3D`, `AudioStreamPlayer3D` (placeholder beep loop).
- [x] `nextbot_brain.gd`: state machine with Spawn, Chase, Kill, Unstuck (Search stubbed behind `can_lose_target`). Pure logic separated from the node so it can be unit-tested.
- [x] Director: spawns `pack_size` bots at spawn points not visible to the player camera and ≥ 25 m away.
- [x] Catch → simple respawn: fade nothing yet, just teleport the player to `PlayerSpawn` after 2.2 s (full sequence in M2).
- [x] Debug overlay (F3): FPS, player speed, each bot's state and distance, current life time, lives this session.
- [x] Tests: brain transitions (Chase→Kill on contact, Chase→Unstuck after 2 s without progress, Kill→Chase after 2 s), spawn-point selection (rejects visible and near points), tuning resources load with expected defaults.

**Acceptance:** bots path through doors, stairs and drops to the player; no bot stays stuck > 2 s; no errors in a 300-frame smoke test; tests pass. ✅ Checked 2026-11-27 (chase sim: 42/42 caught, 0 unstuck teleports, worst stuck 0.30 s; smoke clean; GUT 53/53). Playtest 1 (2026-11-27): instant re-catch after respawn fixed, bots 8.5 m/s, maze + north hall added; chase sim now 10 scenarios incl. respawn safety, 80/80 runs clean. **User playtest (pending, round 2):** play 10 minutes, report median life and whether escaping feels possible. Tune `player_tuning.tres` / bot `.tres` from feedback before M2.

---

## M2 — Movement kit and death sequence (weeks 3–4)

- [ ] Ledge grab + mantle (reach 0.6 m above head, 0.35 s, keeps horizontal momentum).
- [ ] Crouch (shorter capsule; low tunnel in graybox to test it).
- [ ] Grapple: ray to layer-5 surfaces up to 30 m, pull 18 m/s, release on arrival/jump/2 s, 1.5 s cooldown, rope drawn from hand to hit point. Mark atrium walls and balcony undersides as grapple surfaces.
- [ ] Camera rig: FOV 100° + 10° sprint (eased), roll on turn (≤ 15°) and fall (≤ 25°), head bob. All values in `PlayerTuning`. *Sprint FOV done early (2026-11-27 review fixes); roll and head bob still to do.*
- [ ] Arms: placeholder arm meshes that swing while running and reach forward on jump, fall, grab and grapple. *Pulled forward on owner request (2026-11-27): procedural `BodyRig` with arms, hands, fingers and legs; run swing, jump/fall reach, look sway, landing dip done. Grab and grapple poses still to do with those mechanics.*
- [x] `DeathTuning` resource + `death_sequence.gd` implementing `GAME_DESIGN.md` §6 (fling, grayscale, death camera, bots keep moving, respawn at 2.2 s). *Done 2026-11-27; camera rides the ragdoll's head by default (reference video), the 3.5 m orbit camera is a tuning switch.*
- [x] Ragdoll: simple humanoid ragdoll (rigid bodies + joints). Must never fall through the floor. *15 parts, cone-twist/hinge joints, CCD; tested on every map.*
- [ ] Audio placeholders: per-bot loop with 40 m falloff, footsteps, grapple fire/zip, death sting.
- [ ] Tests: grapple target validation (range, layer, cooldown), death sequence timing (respawn at 2.2 s ± 0.1), saturation restored after respawn.

**Acceptance:** all new values tunable in `.tres`; checks pass. **User playtest:** grapple up the atrium, drop off a balcony mid-chase, get caught 5 times — report how the fling and camera feel.

---

## M3 — The map (weeks 5–7)

- [ ] Install TrenchBroom (user, free) and the func_godot plugin (MIT) into `addons/`; log both in `CREDITS.md`.
- [ ] Modular texture set from CC0 sources (Poly Haven, ambientCG) or hand-made; one palette per zone.
- [ ] Build the atrium hub + hotel corridors, carpeted rooms, stairwells, elevator lobby, yellow Backrooms, dim Backrooms, dark tunnels (`GAME_DESIGN.md` §7).
- [ ] Mobile-friendly lighting (baked where possible, few dynamic lights). Dark tunnels lit only by the exit.
- [ ] Bake navmesh; nav links for every drop; grapple surfaces placed deliberately.
- [ ] Director: pack size 5, spawn points in every zone.
- [ ] Ambient room tone per zone.

**Acceptance:** 60 fps on the user's desktop; no navmesh holes (bots reach every zone); each zone recognisable from a screenshot. **User playtest:** median life lands in 20–40 s.

---

## M4 — Mobile (weeks 8–9)

- [ ] Touch controls: floating joystick on the left (auto-sprint past 70%), swipe-to-look on the right, buttons Jump / Grapple / Crouch; optional gyro look.
- [ ] Grapple assist: snap to the nearest valid anchor within ~8° of screen centre, highlight when in range.
- [ ] Settings: look sensitivity, FOV, camera roll intensity, graphics quality; saved with `ConfigFile` in `user://`. *Partly pulled forward (2026-11-27): settings menu with master/music/SFX volume and on/off, mouse sensitivity, invert Y, FOV, fullscreen, V-Sync, saved to `user://settings.cfg`. Camera roll intensity and graphics quality still to do.*
- [ ] Android export preset (add `*.md` to the include filter so the Credits screen can read `CREDITS.md`); guide the user through installing export templates, JDK 17, Android SDK and a debug keystore. Never commit keystores or passwords.
- [ ] Performance pass: target 60 fps on the user's Android phone (check draw calls, lights, shadow settings, texture sizes).

**Acceptance:** debug APK installs and runs on the user's phone; touch controls usable; no export secrets in git.

---

## M5 — Content and money (weeks 10–11)

- [ ] 5–8 original Nextbots (faces + sounds) — the user provides or approves the art; each is a `NextbotData` `.tres`.
- [ ] Survival timer and best time per map, saved locally.
- [x] Map select (owner request 2026-11-27): Atrium (the M1 graybox), Backrooms, Parking Garage, generated by builder scripts sharing `level_builder.gd`; listed in `map_catalog.tres`. Still graybox quality; M3 replaces them with TrenchBroom maps.
- [x] Lives: 3 per game, "CAUGHT · N lives left" notice, game-over screen with New Game / Main Menu / Quit. *Owner request 2026-11-27.*
- [x] Main menu, pause, credits screen (from `CREDITS.md`). *Pulled forward on owner request (2026-11-27). Mobile pause button arrives with touch controls in M4.*
- [ ] AdMob via the Poing Studios plugin (MIT): rewarded "revive in place" only. Google UMP consent flow. Test ad units only until release.
- [ ] Cosmetic player skins (unlock by best time first; purchases later).

**Acceptance:** no ad ever plays on death; rewarded ad works with test units; best time persists across restarts.

---

## M6 — Closed test and launch (week 12)

- [ ] Release build, signing with the user's upload key (stored outside the repo).
- [ ] Store listing assets (screenshots from the real game, original art only).
- [ ] Play Console closed testing track; collect feedback; tune speeds.
- [ ] Production release.

## Later

Online multiplayer (Godot high-level multiplayer), new maps, new bots, iOS build (needs Apple Developer Program and a Mac).
