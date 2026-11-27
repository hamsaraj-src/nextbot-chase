extends SceneTree
## Shared base for the generated levels (CSG geometry, pre-baked navmesh, drop links, markers,
## player, director, death sequence, menus, music). Each map's build_*.gd extends this file and
## overrides the hooks in the "Hooks" section. The output .tscn is generated: edit the builder and
## re-run it, never hand-edit the scene.

const GRID_TEXTURE: String = "res://assets/textures/graybox_grid.svg"
const PLAYER_SCENE: String = "res://game/player/player.tscn"
const NEXTBOT_SCENE: String = "res://game/nextbot/nextbot.tscn"
const OVERLAY_SCENE: String = "res://game/ui/debug_overlay.tscn"
const PAUSE_MENU_SCENE: String = "res://game/ui/menus/pause_menu.tscn"
const GAME_OVER_SCENE: String = "res://game/ui/menus/game_over_menu.tscn"
const SCREEN_EFFECTS_SCENE: String = "res://game/ui/effects/screen_effects.tscn"
const CAMERA_EFFECTS_SCENE: String = "res://game/ui/effects/camera_effects.tscn"
const LEVEL_MUSIC_SCRIPT: String = "res://game/levels/level_music.gd"
const DEFAULT_MUSIC: String = "res://assets/audio/music/placeholder_ambient_drone.wav"
const DIRECTOR_SCRIPT: String = "res://game/director/nextbot_director.gd"
const DEATH_SCRIPT: String = "res://game/death/death_sequence.gd"
const DEFAULT_DIRECTOR_TUNING: String = "res://game/director/director_graybox.tres"
const DEATH_TUNING: String = "res://game/death/death_tuning.tres"
const BOTS: Array[String] = [
	"res://game/nextbot/bots/placeholder_a.tres",
	"res://game/nextbot/bots/placeholder_b.tres",
	"res://game/nextbot/bots/placeholder_c.tres",
]

const RAIL_HEIGHT: float = 1.0
const RAIL_THICKNESS: float = 0.1
## Overlay planes (floor carpet, ceiling tiles, lights) sit this far off the surface to avoid
## z-fighting, m.
const SURFACE_LIFT: float = 0.01

var _root: Node3D
var _level: CSGCombiner3D
var _materials: Dictionary[String, StandardMaterial3D] = {}


func _initialize() -> void:
	_build.call_deferred()


# --- Hooks (override in each map builder) ---

func _output_path() -> String:
	return ""


func _root_name() -> String:
	return "Level"


## Zone name -> albedo colour for _material().
func _zone_colours() -> Dictionary[String, Color]:
	return {}


func _build_geometry() -> void:
	pass


func _add_links(_region: NavigationRegion3D) -> void:
	pass


## Must add "PlayerSpawn" (returned) and "NextbotSpawns" with Marker3D children.
func _add_markers() -> Marker3D:
	return null


## Visual-only extras: overlay planes, light panels, lamps.
func _add_decor() -> void:
	pass


func _add_environment() -> void:
	_add_sky_environment(Color(1, 1, 1), 0.6)


## Navmesh baking bounds: walkable floors only (keep shell roofs out).
func _navmesh_bounds() -> AABB:
	return AABB()


## Label -> [ray start, expected floor y]. Rays cast straight down.
func _probes() -> Dictionary[String, Array]:
	return {}


func _music_path() -> String:
	return DEFAULT_MUSIC


func _director_tuning_path() -> String:
	return DEFAULT_DIRECTOR_TUNING


# --- Build flow ---

func _build() -> void:
	_root = Node3D.new()
	_root.name = _root_name()
	root.add_child(_root)

	_add_environment()
	var region: NavigationRegion3D = _add(_root, NavigationRegion3D.new(), "Navigation") as NavigationRegion3D
	_level = _add(region, CSGCombiner3D.new(), "Level") as CSGCombiner3D
	_level.use_collision = true
	_level.collision_layer = PhysicsLayers.WORLD
	_level.collision_mask = 0
	_build_geometry()
	_add_links(region)
	_add_decor()
	var player_spawn: Marker3D = _add_markers()

	# Let CSG build its mesh and collision before baking and probing.
	await process_frame
	await physics_frame
	await physics_frame

	region.navigation_mesh = _new_navigation_mesh()
	region.bake_navigation_mesh(false)
	var polygons: int = region.navigation_mesh.get_polygon_count()
	print("navmesh polygons: %d" % polygons)
	var ok: bool = polygons > 0 and _probe_geometry()

	_add_gameplay(player_spawn)

	var packed: PackedScene = PackedScene.new()
	var pack_error: Error = packed.pack(_root)
	var save_error: Error = ResourceSaver.save(packed, _output_path()) if pack_error == OK else pack_error
	print("%s pack: %s, save: %s" % [_output_path(), error_string(pack_error), error_string(save_error)])
	quit(0 if ok and save_error == OK else 1)


func _add_gameplay(player_spawn: Marker3D) -> void:
	var player: Player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	_add(_root, player, "Player")
	player.transform = player_spawn.transform

	# Loaded at run time: scripts that use autoloads can't be compiled into a --script tool.
	var director: Node3D = _add(_root, _new_from_script(DIRECTOR_SCRIPT) as Node3D, "NextbotDirector") as Node3D
	var bots: Array[NextbotData] = []
	for path: String in BOTS:
		bots.append(load(path) as NextbotData)
	director.set("tuning", load(_director_tuning_path()))
	director.set("nextbot_scene", load(NEXTBOT_SCENE))
	director.set("bots", bots)
	director.set("player", player)
	director.set("spawn_points_root", _root.get_node("NextbotSpawns"))

	# Set before adding: _ready reads tuning.lives_per_game.
	var death: Node = _new_from_script(DEATH_SCRIPT) as Node
	death.set("tuning", load(DEATH_TUNING))
	death.set("player", player)
	death.set("player_spawn", player_spawn)
	_add(_root, death, "DeathSequence")

	_add(_root, (load(OVERLAY_SCENE) as PackedScene).instantiate(), "DebugOverlay")
	_add(_root, (load(CAMERA_EFFECTS_SCENE) as PackedScene).instantiate(), "CameraEffects")
	_add(_root, (load(SCREEN_EFFECTS_SCENE) as PackedScene).instantiate(), "ScreenEffects")
	_add(_root, (load(GAME_OVER_SCENE) as PackedScene).instantiate(), "GameOverMenu")
	_add(_root, (load(PAUSE_MENU_SCENE) as PackedScene).instantiate(), "PauseMenu")
	var music: Node = _add(_root, _new_from_script(LEVEL_MUSIC_SCRIPT) as Node, "LevelMusic")
	music.set("music", load(_music_path()))


func _new_from_script(path: String) -> Object:
	return (load(path) as GDScript).new()


func _new_navigation_mesh() -> NavigationMesh:
	var mesh: NavigationMesh = NavigationMesh.new()
	# Keeps bot centres 0.7 m off walls so their 1.6 m wide billboards barely touch them.
	mesh.agent_radius = 0.7
	mesh.agent_height = 2.0
	mesh.agent_max_climb = 0.25
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = PhysicsLayers.WORLD
	mesh.agent_max_slope = 40.0
	mesh.filter_baking_aabb = _navmesh_bounds()
	return mesh


## Raycasts down onto key surfaces to catch layout mistakes (ramp direction, missing floors).
func _probe_geometry() -> bool:
	var checks: Dictionary[String, Array] = _probes()
	var space: PhysicsDirectSpaceState3D = _root.get_world_3d().direct_space_state
	var ok: bool = true
	for label: String in checks:
		var from: Vector3 = checks[label][0]
		var expected: float = checks[label][1]
		var hit: Dictionary = space.intersect_ray(
				PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 20.0, PhysicsLayers.WORLD))
		var got: float = (hit.position as Vector3).y if not hit.is_empty() else NAN
		var pass_check: bool = not hit.is_empty() and absf(got - expected) < 0.1
		ok = ok and pass_check
		print("probe %-20s expected y %5.2f got %5.2f %s" % [label, expected, got, "ok" if pass_check else "FAIL"])
	return ok


# --- Environment helpers ---

## Open-air level: procedural sky, flat ambient light and a shadow-casting sun/moon.
func _add_sky_environment(ambient: Color, ambient_energy: float, sky_top: Color = Color(),
		sky_horizon: Color = Color(), sun_energy: float = 1.0, sun_color: Color = Color(1, 1, 1),
		fog_color: Color = Color(), fog_density: float = 0.0) -> void:
	var sky_material: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	if sky_top != Color():
		sky_material.sky_top_color = sky_top
		sky_material.sky_horizon_color = sky_horizon
		sky_material.ground_horizon_color = sky_horizon
		sky_material.ground_bottom_color = sky_top
	var sky: Sky = Sky.new()
	sky.sky_material = sky_material
	var environment: Environment = _new_environment(ambient, ambient_energy, fog_color, fog_density)
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	var world: WorldEnvironment = _add(_root, WorldEnvironment.new(), "WorldEnvironment") as WorldEnvironment
	world.environment = environment

	var sun: DirectionalLight3D = _add(_root, DirectionalLight3D.new(), "Sun") as DirectionalLight3D
	sun.rotation_degrees = Vector3(-60, 35, 0)
	sun.light_energy = sun_energy
	sun.light_color = sun_color
	sun.shadow_enabled = true


## Enclosed level: solid background, coloured ambient light, optional fog, no sun.
func _add_indoor_environment(background: Color, ambient: Color, ambient_energy: float,
		fog_color: Color = Color(), fog_density: float = 0.0) -> void:
	var environment: Environment = _new_environment(ambient, ambient_energy, fog_color, fog_density)
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = background
	var world: WorldEnvironment = _add(_root, WorldEnvironment.new(), "WorldEnvironment") as WorldEnvironment
	world.environment = environment


func _new_environment(ambient: Color, ambient_energy: float, fog_color: Color, fog_density: float) -> Environment:
	var environment: Environment = Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = ambient
	environment.ambient_light_energy = ambient_energy
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if fog_density > 0.0:
		environment.fog_enabled = true
		environment.fog_light_color = fog_color
		environment.fog_density = fog_density
	return environment


# --- Geometry helpers ---

func _box(node_name: String, min_corner: Vector3, max_corner: Vector3, zone: String,
		operation: CSGShape3D.Operation = CSGShape3D.OPERATION_UNION) -> CSGBox3D:
	var box: CSGBox3D = _add(_level, CSGBox3D.new(), node_name) as CSGBox3D
	box.size = max_corner - min_corner
	box.position = (min_corner + max_corner) * 0.5
	box.operation = operation
	box.material = _material(zone)
	return box


func _carve(node_name: String, min_corner: Vector3, max_corner: Vector3, zone: String) -> void:
	_box(node_name, min_corner, max_corner, zone, CSGShape3D.OPERATION_SUBTRACTION)


## Wedge rising from `low` to `high` (centres of its bottom and top edges), axis-aligned run.
func _ramp(node_name: String, low: Vector3, high: Vector3, width: float, zone: String) -> void:
	var run: Vector3 = Vector3(high.x - low.x, 0, high.z - low.z)
	var length: float = run.length()
	var rise: float = high.y - low.y
	var sink: float = 0.25  # Bottom edge sinks into the floor below so there is no seam.
	var ramp: CSGPolygon3D = _add(_level, CSGPolygon3D.new(), node_name) as CSGPolygon3D
	ramp.polygon = PackedVector2Array([Vector2(0, -sink), Vector2(length, -sink),
			Vector2(length, rise), Vector2(0, 0)])
	ramp.mode = CSGPolygon3D.MODE_DEPTH
	ramp.depth = width
	var forward: Vector3 = run.normalized()
	var side: Vector3 = forward.cross(Vector3.UP)
	# Local X runs up the ramp, Y is up, extrusion goes along local -Z: centre it on the line.
	ramp.transform = Transform3D(Basis(forward, Vector3.UP, side), low + side * width * 0.5)
	ramp.material = _material(zone)


## Thin wall along the side of a ramp: from the floor at `low` / `high` (x, z of the ramp's side
## line) up to `height` above the ramp surface, so the ramp can only be entered at its ends.
func _ramp_rail(node_name: String, low: Vector3, high: Vector3, height: float, thickness: float,
		zone: String) -> void:
	var run: Vector3 = Vector3(high.x - low.x, 0, high.z - low.z)
	var rise: float = high.y - low.y
	var rail: CSGPolygon3D = _add(_level, CSGPolygon3D.new(), node_name) as CSGPolygon3D
	rail.polygon = PackedVector2Array([Vector2(0, 0), Vector2(run.length(), 0),
			Vector2(run.length(), rise + height), Vector2(0, height)])
	rail.mode = CSGPolygon3D.MODE_DEPTH
	rail.depth = thickness
	var forward: Vector3 = run.normalized()
	var side: Vector3 = forward.cross(Vector3.UP)
	rail.transform = Transform3D(Basis(forward, Vector3.UP, side), low + side * thickness * 0.5)
	rail.material = _material(zone)


func _rail_x(node_name: String, floor_y: float, z_min: float, spans: Array[Vector2],
		zone: String = "rail", height: float = RAIL_HEIGHT, thickness: float = RAIL_THICKNESS) -> void:
	for i: int in spans.size():
		_box("%s%d" % [node_name, i], Vector3(spans[i].x, floor_y, z_min),
				Vector3(spans[i].y, floor_y + height, z_min + thickness), zone)


func _rail_z(node_name: String, floor_y: float, x_min: float, spans: Array[Vector2],
		zone: String = "rail", height: float = RAIL_HEIGHT, thickness: float = RAIL_THICKNESS) -> void:
	for i: int in spans.size():
		_box("%s%d" % [node_name, i], Vector3(x_min, floor_y, spans[i].x),
				Vector3(x_min + thickness, floor_y + height, spans[i].y), zone)


## Partitions on the interior edges of a grid of square cells starting at `origin` (x, z corner).
## Each partition is a full edge minus one `gap` opening (at an end or the middle), so every cell
## stays connected. Edges between two cells inside one of `open_areas` (cell rects) are skipped.
## Returns the number of partitions.
func _maze(prefix: String, origin: Vector3, cells: int, cell_size: float, height: float,
		thickness: float, gap: float, wall_chance: float, maze_seed: int, zone: String,
		open_areas: Array[Rect2i] = []) -> int:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = maze_seed
	var index: int = 0
	var half: float = thickness * 0.5
	for along_x: bool in [true, false]:
		for line: int in range(1, cells):
			for cell: int in cells:
				if rng.randf() >= wall_chance:
					continue
				var start: float = cell * cell_size
				var end: float = start + cell_size
				var gap_start: float = [start, start + (cell_size - gap) * 0.5, end - gap][rng.randi_range(0, 2)]
				var a: Vector2i = Vector2i(cell, line - 1) if along_x else Vector2i(line - 1, cell)
				var b: Vector2i = Vector2i(cell, line) if along_x else Vector2i(line, cell)
				if _inside_same_area(a, b, open_areas):
					continue
				for span: Vector2 in [Vector2(start, gap_start), Vector2(gap_start + gap, end)]:
					if span.y - span.x <= 0.01:
						continue
					var min_corner: Vector3
					var max_corner: Vector3
					var offset: float = line * cell_size
					if along_x:
						min_corner = Vector3(span.x, 0, offset - half)
						max_corner = Vector3(span.y, height, offset + half)
					else:
						min_corner = Vector3(offset - half, 0, span.x)
						max_corner = Vector3(offset + half, height, span.y)
					_box("%s%d" % [prefix, index], origin + min_corner, origin + max_corner, zone)
					index += 1
	return index


func _inside_same_area(a: Vector2i, b: Vector2i, areas: Array[Rect2i]) -> bool:
	for area: Rect2i in areas:
		if area.has_point(a) and area.has_point(b):
			return true
	return false


func _link(parent: Node3D, node_name: String, start: Vector3, end: Vector3) -> void:
	var link: NavigationLink3D = _add(parent, NavigationLink3D.new(), node_name) as NavigationLink3D
	link.bidirectional = false
	link.start_position = start
	link.end_position = end


## Adds PlayerSpawn at `player` and one NextbotSpawn<Name> marker per entry.
func _add_spawn_markers(player: Vector3, points: Dictionary[String, Vector3]) -> Marker3D:
	var player_spawn: Marker3D = _add(_root, Marker3D.new(), "PlayerSpawn") as Marker3D
	player_spawn.position = player
	var spawns: Node3D = _add(_root, Node3D.new(), "NextbotSpawns") as Node3D
	for spawn_name: String in points:
		var marker: Marker3D = _add(spawns, Marker3D.new(), "NextbotSpawn" + spawn_name) as Marker3D
		marker.position = points[spawn_name]
	return player_spawn


# --- Visual-only helpers ---

## Horizontal plane (no collision). `facing_down` flips it to show from below (ceilings).
func _plane(node_name: String, center: Vector3, size: Vector2, material: Material,
		facing_down: bool = false, parent: Node = null) -> MeshInstance3D:
	var mesh: PlaneMesh = PlaneMesh.new()
	mesh.size = size
	mesh.flip_faces = facing_down
	var instance: MeshInstance3D = _add(parent if parent else _root, MeshInstance3D.new(), node_name) as MeshInstance3D
	instance.mesh = mesh
	instance.position = center
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


## Unshaded glowing panel material for fake ceiling lights.
func _glow_material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material


func _material(zone: String) -> StandardMaterial3D:
	if not _materials.has(zone):
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.resource_name = zone
		material.albedo_color = _zone_colours()[zone]
		material.albedo_texture = load(GRID_TEXTURE) as Texture2D
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_materials[zone] = material
	return _materials[zone]


func _add(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	node.owner = _root
	return node
