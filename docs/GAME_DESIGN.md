# Game design — Nextbot Chase (working title)

Source: frame-by-frame teardown of the reference video "Hamood Habibi Nextbot Gmod" (Juno, YouTube,
4:01, https://www.youtube.com/watch?v=s5CFUqmxhdQ). About 280 frames were analysed; audio was not.
Reference images are in `docs/reference/`. The reference character is a copyrighted meme and must
not appear in this game.

## 1. The game in one paragraph

First person, no weapon, no HUD. You spawn in the courtyard at the bottom of a tall atrium. A pack of
3–5 Nextbots — flat images that always face you, faster than you in a straight line — hunts you through
hotel corridors, empty carpeted rooms, stairwells, yellow "Backrooms" rooms and pitch-black tunnels.
You survive with movement: sprinting, dropping off balconies, ledge grabs, crouching through gaps and
a grappling hook. When one touches you, your ragdoll is flung, the world turns grayscale for about 2 s
while the pack crowds the body, and you respawn in the courtyard. Most lives last ~25 s.

## 2. Core loop

spawn → spot or hear the pack → run and break line of sight → get caught → 2.2 s death cam → respawn

Design pillars (in priority order):
1. **Speed you can feel** — wide FOV, camera roll, arms reaching out, constant sprint.
2. **Escape by movement, not by speed** — Nextbots win straight races; corners, drops and the grapple win.
3. **Cheap, funny death** — the ragdoll fling is the payoff; restart is instant, never punishing.
4. **Readable liminal spaces** — every zone has its own palette; long sightlines then chokepoints.

## 3. Reference timeline (what the video teaches)

| Time | On screen | Design takeaway |
| --- | --- | --- |
| 0:00–0:02 | Five Nextbots side by side at the far end of a hotel corridor | Open with the pack already in sight |
| 0:03–0:08 | Sprint onto an atrium balcony, drop ~3 floors to the grass courtyard, hard camera roll | Long drops are an escape; no fall damage |
| 0:09–0:17 | Elevator lobby, player still for ~6 s | Quiet pockets reset tension |
| 0:24 | Two Nextbots pass within a metre at a corner | Near-misses at corners must be survivable |
| 0:25–0:40 | Yellow Backrooms; a Nextbot appears small in the distance | Open rooms give early warning |
| 0:41 | Catch 1; respawn 0:43 | ~2–2.5 s death cam |
| 0:44–0:47 | From the courtyard the player climbs/grapples up the atrium | Respawn sits at the foot of a vertical route |
| 1:08–1:09 | Nextbot comes through a doorway and crosses the room in < 1 s | Doorways are kill zones |
| 1:09–1:12 | Catch 2; ragdoll flung onto a table; more bots pile in | The pack keeps moving after a kill |
| 1:40–1:53 | Three Nextbots chase in the Backrooms; grapple fired forward at 1:46 | Grapple is a speed tool on flat ground too |
| 2:00–2:46 | Dimmer Backrooms, then pitch-black tunnels with one lit exit | Lighting marks zones; longest life (99 s) |
| 2:51 | Catch 3 just after leaving the tunnels | Exits from dark areas are ambush points |
| 3:02–3:04 | Bot waits at the foot of a stairwell; player runs, caught from behind (catch 4) | Running straight away fails |
| 3:07–3:10 | Grapple rope up the atrium, hand grabs the ledge | The grapple → mantle combo |
| 3:31 | Catch 5, head-on in a hallway | — |
| 3:59 | Catch 6: bot steps into a doorway; ragdoll thrown back into the room | The fling sells the hit |

Lives: 41 s, 25 s, 99 s, 12 s, 25 s, 25 s (see `docs/reference/lives_timeline.png`).

## 4. The Nextbot

- **Visual:** one PNG/SVG on a `Sprite3D`, billboard mode `BILLBOARD_FIXED_Y` (stays upright, turns to
  face the camera). No animation. Height about 2.2 m. Unshaded so it reads in dark areas.
- **Movement:** `NavigationAgent3D` on a baked navmesh. Uses doors and stairs like a person. Ignores
  physics props and ragdolls (does not collide with layer 4).
- **Speed:** faster than the player in a straight line (start 10 m/s vs player 8 m/s). Instant
  acceleration, no turn slowdown.
- **Kill:** contact only. An `Area3D` kill zone (radius 1.0 m) on layer 6; on entering the player's body,
  emit `Events.player_caught(bot, player)`. No wind-up, no attack animation.
- **After a kill:** keeps moving; walks through the ragdoll and into the death camera, then retargets.
- **Sound:** each bot loops its own sound on an `AudioStreamPlayer3D`, audible from ~40 m, louder and
  panned as it closes. Sound is the warning system; there is no on-screen indicator.
- **Pack:** 3–5 per map, spawned out of the player's view, tending to travel in clumps of 2–3.

### AI states (`docs/reference/nextbot_ai_states.png`)

| State | Behaviour | Exit |
| --- | --- | --- |
| Spawn | Placed at a spawn point not visible from the player camera | → Chase immediately |
| Chase | Path to the nearest living player; repath every 0.25 s; always knows where the player is | contact → Kill; stuck 2 s → Unstuck; (optional) no line of sight 8 s → Search |
| Kill | Trigger the death sequence; keep moving for 2 s | → Chase (next target / respawned player) |
| Unstuck | Teleport to a random navmesh point out of the player's view, ≥ 25 m away | → Chase |
| Search (optional, off by default) | Walk to last seen position, then wander | sees player → Chase |

The genre norm is omniscient chase (no Search). Keep Search behind a `NextbotData.can_lose_target` flag.

## 5. The player

- First person with a procedural body built from primitives (`BodyRig`, values in `BodyTuning`):
  jointed arms with curled fingers attached to the camera, plus pelvis and legs that show when looking
  down. Arms pump and legs stride with speed; arms stretch forward and knees tuck on jump and fall
  (grab and grapple poses arrive with those mechanics). Arms lag behind look turns and dip on landing.
  Swap for a free rigged model later if wanted.
- Always sprinting by default on mobile (auto-sprint past 70% stick); `sprint` held on desktop.
- Jump; strong air control; **no fall damage**.
- **Ledge grab + mantle:** when moving into a ledge whose top is ≤ 0.6 m above head height, grab and
  pull up in 0.35 s, keeping horizontal momentum.
- **Crouch:** lowers the capsule for low tunnels and vents.
- **Grapple:** fire a ray up to 30 m at any surface on layer 5 (grapple_surface); pull toward the hit
  point at 18 m/s; release on arrival, on jump or after 2 s; 1.5 s cooldown. Draw the rope as a thin
  line from the hand to the hit point. On flat ground it gives a speed burst.
- **Camera:** FOV 100° (+10° while sprinting, eased); roll up to 15° when turning hard and 25° when
  falling; light head bob; never motion-sick: all intensities are tunable and have an accessibility
  slider later.
- No stamina, no health, no HUD.

## 6. Death sequence (total 2.2 s)

1. **Contact (0 s)** — `Events.player_caught` fires. Disable player input and collision.
2. **Fling (0–0.5 s)** — spawn the ragdoll at the player transform, apply an impulse of 15–20 m/s
   away from the bot and upward, with a little random spin.
3. **Grayscale (0 s)** — `Environment.adjustment_enabled = true`, `adjustment_saturation` → 0
   (instant). Optional: low-pass the master bus.
4. **Death camera (0–2.2 s)** — detach the camera to a point 3–4 m from the ragdoll, slightly above,
   looking at it. Bots keep moving and crowd into frame.
5. **Respawn (2.2 s)** — hard cut: restore saturation and audio, remove the ragdoll, place the player at
   the courtyard spawn, re-enable input. Emit `Events.player_respawned`.

The respawn point never changes and is far from most catch locations. Catch feedback (until the
M2 ragdoll/grayscale): red flash, camera shake and a sting. The screen fades to black as the death
cam ends and fades back in after the respawn, so the respawn is never a hard cut.

**Danger vignette.** A red glow at the screen edges grows (and pulses faster) as the nearest bot
closes from 14 m to 4 m. Not a HUD element: it is invisible when nothing is near.

**Lives.** A game has `DeathTuning.lives_per_game` lives (3). Each catch costs one; a centred notice
("CAUGHT · 2 lives left") shows during the death cam, and "RUN · 3 lives" at the start. There is still
no persistent HUD. After the last life's death cam, step 5 is replaced by the game-over screen:
time survived over the game, longest life, then **New Game** (reload the level with full lives),
**Main Menu** or **Quit** (desktop). Esc does nothing on that screen.

## 7. Levels

One map around a vertical atrium hub. Every zone has a distinct palette so no minimap is needed.

| Zone | Look | Role |
| --- | --- | --- |
| Atrium courtyard | Grass and paths at the foot of a white 5-storey atrium with a grid of small windows | Spawn; grapple up to balconies |
| Atrium balconies | Wood-floored galleries, glass rails, black square pillars | Fast loop; drop down to escape |
| Hotel corridors | Long, narrow, cream walls, wood floor, dark doors, ceiling lamps | Long sightlines; side doors are exits and ambushes |
| Carpeted rooms | Square, empty, olive carpet, one door at the far end | Dead ends; doorway catches |
| Stairwells | Narrow concrete stairs | Vertical line-of-sight breaks |
| Elevator lobby | Red wood panelling, black marble floor, steel lift doors | Quiet pocket |
| Backrooms, yellow | Yellow walls, beige carpet, ceiling light panels, angled partitions, arched openings | Open rooms full of corners |
| Backrooms, dim | Same layout, grey carpet, lower light | Mood shift |
| Dark tunnels | Near-black corridors lit by one small exit | Pure tension |

Rules: alternate long sightlines with chokepoints; every drop and stair is a `NavigationLink3D` or
baked navmesh; grapple surfaces (layer 5) on atrium walls, balcony undersides and Backrooms ceilings.
Build from a modular kit (walls, doors, floors, lights) — TrenchBroom + func_godot from M3.

## 8. Audio

- Buses: Master, Music, SFX. Settings menu: master volume, music on/off + volume, sound effects
  on/off + volume. Music crossfades between scenes (menu theme → in-level ambient bed).
- Chasers are 3D creatures built from a `ChaserLook`: gaunt, hunched humanoids with long jointed
  arms and legs, clawed fingers, dark eye sockets with glowing pupils and toothy mouths; they stride,
  clap, twitch their heads and work their jaws. Stretcher (giggle), Watcher (one red eye, growl),
  Hollow (floats, gaping jaw, wail). Under 2.4 m so they fit doorways. The flat billboard style
  remains available per bot.
- One looping 3D sound per Nextbot, different for every bot (original or CC0 only). Full volume
  within `sound_full_distance` (3 m), easing to silent at `sound_max_distance` (40 m) on a quadratic
  curve, so a bot gets loud fast as it closes in; it still pans left/right and sounds muffled far away.
- Player footsteps synced to the leg animation (two per run cycle, louder when faster, random
  variant and pitch), a heavier thud on landing from 3 m/s+ falls, and breathing that crossfades from
  calm to heavy panting as exertion builds while sprinting (recovers when slow). Fixed game sounds,
  not options: they follow the Sound effects volume only.
- Ambient room tone per zone (fluorescent hum in the Backrooms, near silence in tunnels).
- Player: fast footsteps by surface, wind while falling, grapple fire + zip, grunt on ledge grab.
- Death: short hit sting, then muffled audio under the death cam; full audio returns on respawn.
- Optional later: separate chase/ambient music with a crossfade while any bot is within 25 m.

## 9. Tunables (starting values — tune in playtests)

| Resource | Setting | Start value |
| --- | --- | --- |
| PlayerTuning | run_speed | 8.0 m/s |
| PlayerTuning | jump_height | 1.3 m |
| PlayerTuning | air_control | 0.7 |
| PlayerTuning | fall_damage | false |
| PlayerTuning | ledge_reach_above_head | 0.6 m |
| PlayerTuning | mantle_time | 0.35 s |
| PlayerTuning | grapple_range / pull_speed / max_time / cooldown | 30 m / 18 m/s / 2.0 s / 1.5 s |
| PlayerTuning | fov_base / fov_sprint_bonus | 100° / 10° |
| PlayerTuning | roll_turn_max / roll_fall_max | 15° / 25° |
| NextbotData | speed | 10.0 m/s |
| NextbotData | kill_radius | 1.0 m |
| NextbotData | repath_interval | 0.25 s |
| NextbotData | stuck_time_before_teleport | 2.0 s |
| NextbotData | can_lose_target / lose_sight_time | false / 8.0 s |
| NextbotData | sound_max_distance | 40 m |
| DeathTuning | fling_speed_min / max | 15 / 20 m/s |
| DeathTuning | death_cam_distance | 3.5 m |
| DeathTuning | respawn_delay | 2.2 s |
| Director | pack_size | 3 (graybox), 5 (full map) |
| Director | min_spawn_distance | 25 m, out of camera view |

Playtest target: median life 20–40 s.

## 10. Monetisation and store rules

- Free on Google Play first. Never show an ad on death (deaths come every ~25 s).
- Rewarded ads only (revive in place, double coins), via AdMob + the Poing Studios Godot plugin (M5).
- Cosmetic skins later. No pay-to-win.
- Requested by players of similar games: multiplayer and fresh maps/bots — post-launch roadmap.

## 11. IP rules

- Every Nextbot face and sound is original or CC0/CC-BY with credit.
- No meme characters, real people, brand logos or copyrighted songs, even as "temporary" assets.
- Keep `CREDITS.md` current.
