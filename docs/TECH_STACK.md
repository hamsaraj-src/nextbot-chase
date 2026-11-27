# Tech stack — all free

Constraint from the project owner: no paid tech. Everything below is free to use commercially.

| Job | Tool | Licence | Notes |
| --- | --- | --- | --- |
| Engine | Godot 4.7.x stable (standard build) | MIT, no royalties | https://godotengine.org |
| Language | GDScript (static typing) | — | Skip the .NET/C# build to keep mobile exports simple |
| Physics | Jolt (built into Godot, default for new 3D projects since 4.6) | MIT | Ragdolls, collisions |
| Player movement / grapple | `CharacterBody3D`, `RayCast3D` | built in | |
| Nextbot pathfinding | `NavigationRegion3D`, `NavigationAgent3D`, `NavigationLink3D` | built in | |
| Nextbot visual | `Sprite3D` with fixed-Y billboard | built in | One PNG/SVG per bot |
| Death-cam grayscale | `WorldEnvironment` → Environment adjustments (saturation 0) | built in | |
| Tests | GUT (Godot Unit Test), `godot_4_7` branch | MIT | https://github.com/bitwes/Gut |
| Level editor | TrenchBroom + func_godot plugin (from M3) | GPL (editor) / MIT (plugin) | Brush-based corridors and rooms |
| 3D models, rigs | Blender | GPL (output is yours) | |
| 2D art (Nextbot faces, textures) | Krita or GIMP; Inkscape for SVG | GPL (output is yours) | |
| Free asset sources | Poly Haven, ambientCG, Kenney | CC0 | No credit required, credit anyway in CREDITS.md |
| Audio | Audacity, LMMS, jsfxr | GPL / MIT (output is yours) | Freesound only for CC0, or CC-BY with credit |
| Code editor | Godot editor or VS Code + godot-tools | free | |
| Ads (M5) | Google AdMob + Poing Studios Godot plugin | MIT plugin, free SDK | Rewarded ads only |
| Source control | Git + GitHub | free | Keep big binaries small; watch any LFS quota |
| Test distribution | itch.io | free | Web/Android test builds before the store |
| Multiplayer (later) | Godot high-level multiplayer (ENet/WebRTC) | built in | Servers cost money; v1 is single-player |

## Costs that can't be avoided

- Google Play developer registration: US$25 once (launch here first).
- Apple Developer Program: US$99 per year, plus a Mac for iOS builds (later, only if the game earns).

## Why not Unity

Unity Personal is free only while total revenue and funding stay under US$200K in the last 12 months;
above that a paid plan is required, and company finances count if built under a company. Godot has
no such threshold.
