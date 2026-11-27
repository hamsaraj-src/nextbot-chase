extends SceneTree
## Generates graybox.tscn: CSG level, navmesh (pre-baked), drop links, markers, player, director.
## graybox.tscn is generated output: change the layout here and re-run, don't hand-edit it.
##   "$GODOT" --headless --path . --script res://game/levels/graybox/build_graybox.gd
##
## Layout (metres, +x east, -z north, floors at y 0 / 4 / 8):
##   Atrium x[-10,10] z[-10,10], open to the sky, balconies (3 m ring) at y 4 and y 8.
##   Ground corridor x[10,50] z[-1.25,1.25] with 4 side doors: Room A (N), stairwell (N),
##   Room B (S), loop passage (S) that returns to the atrium's south side.
##   Stairwell ramp from the corridor up to the y 4 balcony; atrium ramp from y 4 to y 8.
##   West: Backrooms maze x[-48,-12] z[-23,13] (6 x 6 cells of 6 m, seeded partitions with gaps),
##   entered from the atrium's west gate, the loop passage and the north hall.
##   North hall z[-17,-14.5] from the maze to Room A's second door, with Rooms C and D off it.
##   The level is one solid block with every space carved out (faces take the carver's material).

const OUTPUT_PATH: String = "res://game/levels/graybox/graybox.tscn"
const GRID_TEXTURE: String = "res://assets/textures/graybox_grid.svg"
const PLAYER_SCENE: String = "res://game/player/player.tscn"
const NEXTBOT_SCENE: String = "res://game/nextbot/nextbot.tscn"
const OVERLAY_SCENE: String = "res://game/ui/debug_overlay.tscn"
const PAUSE_MENU_SCENE: String = "res://game/ui/menus/pause_menu.tscn"
const GAME_OVER_SCENE: String = "res://game/ui/menus/game_over_menu.tscn"
const LEVEL_MUSIC_SCRIPT: String = "res://game/levels/level_music.gd"
const LEVEL_MUSIC: String = "res://assets/audio/music/placeholder_ambient_drone.wav"
const DIRECTOR_SCRIPT: String = "res://game/director/nextbot_director.gd"
const DEATH_SCRIPT: String = "res://game/death/death_sequence.gd"
const DIRECTOR_TUNING: String = "res://game/director/director_graybox.tres"
const DEATH_TUNING: String = "res://game/death/death_tuning.tres"
const BOTS: Array[String] = [
	"res://game/nextbot/bots/placeholder_a.tres",
	"res://game/nextbot/bots/placeholder_b.tres",
	"res://game/nextbot/bots/placeholder_c.tres",
]

const ZONE_COLOURS: Dictionary[String, Color] = {
	"shell": Color(0.45, 0.45, 0.47),
	"atrium": Color(0.95, 0.95, 0.93),
	"grass": Color(0.42, 0.66, 0.30),
	"balcony": Color(0.78, 0.56, 0.34),
	"pillar": Color(0.14, 0.14, 0.15),
	"rail": Color(0.62, 0.82, 0.88),
	"corridor": Color(0.95, 0.88, 0.70),
	"room": Color(0.60, 0.62, 0.38),
	"stair": Color(0.64, 0.64, 0.66),
	"passage": Color(0.80, 0.74, 0.86),
	"backrooms": Color(0.93, 0.85, 0.45),
	"backrooms_wall": Color(0.86, 0.78, 0.38),
	"hall": Color(0.70, 0.80, 0.90),
}

const MAZE_ORIGIN: Vector2 = Vector2(-48, -23)
const MAZE_CELLS: int = 6
const MAZE_CELL_SIZE: float = 6.0
const MAZE_HEIGHT: float = 3.2
const MAZE_WALL_THICKNESS: float = 0.3
## Every partition keeps a gap at least this wide, so every cell stays connected.
const MAZE_GAP: float = 2.0
## Chance that a cell edge gets a partition at all.
const MAZE_WALL_CHANCE: float = 0.6
## Fixed seed so the maze is the same on every rebuild; change it for a new layout.
const MAZE_SEED: int = 7

## Lifts the grass plane off the floor to avoid z-fighting, m.
const GRASS_LIFT: float = 0.01

const RAIL_HEIGHT: float = 1.0
const RAIL_THICKNESS: float = 0.1
const DOOR_HEIGHT: float = 2.4

var _root: Node3D
var _level: CSGCombiner3D
var _materials: Dictionary[String, StandardMaterial3D] = {}


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	_root = Node3D.new()
	_root.name = "Graybox"
	root.add_child(_root)

	_add_environment()
	var region: NavigationRegion3D = _add(_root, NavigationRegion3D.new(), "Navigation") as NavigationRegion3D
	_level = _add(region, CSGCombiner3D.new(), "Level") as CSGCombiner3D
	_level.use_collision = true
	_level.collision_layer = PhysicsLayers.WORLD
	_level.collision_mask = 0
	_build_geometry()
	_add_links(region)
	_add_grass()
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
	var save_error: Error = ResourceSaver.save(packed, OUTPUT_PATH) if pack_error == OK else pack_error
	print("pack: %s, save: %s" % [error_string(pack_error), error_string(save_error)])
	quit(0 if ok and save_error == OK else 1)


func _build_geometry() -> void:
	# Solid block everything is carved from.
	_box("Shell", Vector3(-49, -1, -24), Vector3(51, 13, 14), "shell")

	# Spaces (subtract).
	_carve("Atrium", Vector3(-10, 0, -10), Vector3(10, 30, 10), "atrium")
	_carve("Corridor", Vector3(9.5, 0, -1.25), Vector3(50, 3, 1.25), "corridor")
	_carve("RoomA", Vector3(26, 0, -9.75), Vector3(34, 3.2, -1.75), "room")
	_carve("DoorRoomA", Vector3(29.2, 0, -1.9), Vector3(30.8, DOOR_HEIGHT, -1.1), "room")
	_carve("RoomB", Vector3(36, 0, 1.75), Vector3(43.5, 3.2, 9.25), "room")
	_carve("DoorRoomB", Vector3(39, 0, 1.1), Vector3(40.6, DOOR_HEIGHT, 1.9), "room")
	_carve("Stairwell", Vector3(10.5, 0, -5.25), Vector3(24, 7.5, -1.75), "stair")
	_carve("DoorStairwell", Vector3(22.2, 0, -1.9), Vector3(23.8, DOOR_HEIGHT, -1.1), "stair")
	_carve("StairwellTopExit", Vector3(9.9, 4, -4.5), Vector3(10.6, 4 + DOOR_HEIGHT, -2.5), "stair")
	_carve("PassageEast", Vector3(46, 0, 1.75), Vector3(49, 3, 13), "passage")
	_carve("DoorPassage", Vector3(46.7, 0, 1.1), Vector3(48.3, DOOR_HEIGHT, 1.9), "passage")
	_carve("PassageWest", Vector3(2.5, 0, 10.5), Vector3(49, 3, 13), "passage")
	_carve("DoorPassageAtrium", Vector3(2.5, 0, 9.9), Vector3(4.5, DOOR_HEIGHT, 10.6), "passage")
	_carve("PassageToMaze", Vector3(-12.5, 0, 10.5), Vector3(2.5, 3, 13), "passage")
	_carve("Maze", Vector3(MAZE_ORIGIN.x, 0, MAZE_ORIGIN.y),
			Vector3(MAZE_ORIGIN.x + MAZE_CELLS * MAZE_CELL_SIZE, MAZE_HEIGHT,
			MAZE_ORIGIN.y + MAZE_CELLS * MAZE_CELL_SIZE), "backrooms")
	_carve("AtriumWestGate", Vector3(-12.5, 0, -1.5), Vector3(-9.9, DOOR_HEIGHT, 1.5), "backrooms")
	_carve("NorthHall", Vector3(-12.5, 0, -17), Vector3(34, 3, -14.5), "hall")
	_carve("DoorRoomANorth", Vector3(29.2, 0, -14.6), Vector3(30.8, DOOR_HEIGHT, -9.6), "room")
	_carve("RoomC", Vector3(0, 0, -23.5), Vector3(8, 3.2, -17.5), "room")
	_carve("DoorRoomC", Vector3(3.2, 0, -17.6), Vector3(4.8, DOOR_HEIGHT, -16.9), "room")
	_carve("RoomD", Vector3(14, 0, -23.5), Vector3(22, 3.2, -17.5), "room")
	_carve("DoorRoomD", Vector3(17.2, 0, -17.6), Vector3(18.8, DOOR_HEIGHT, -16.9), "room")
	_build_maze_partitions()

	# Stairwell: ramp up west to a solid landing at y 4 that opens onto the east balcony.
	_ramp("StairRamp", Vector3(22, 0, -3.5), Vector3(14, 4, -3.5), 3.5, "stair")
	_box("StairLanding", Vector3(10.5, 0, -5.25), Vector3(14, 4, -1.75), "stair")

	# Balconies (top surfaces at y 4 and y 8).
	for level: int in [1, 2]:
		var top: float = 4.0 * level
		var bottom: float = top - 0.3
		_box("Balcony%dNorth" % level, Vector3(-10, bottom, -10), Vector3(10, top, -7), "balcony")
		_box("Balcony%dSouth" % level, Vector3(-10, bottom, 7), Vector3(10, top, 10), "balcony")
		_box("Balcony%dEast" % level, Vector3(7, bottom, -7), Vector3(10, top, 7), "balcony")
	_box("Balcony1West", Vector3(-10, 3.7, -7), Vector3(-7, 4, 7), "balcony")
	_box("Balcony2West", Vector3(-10, 7.7, -7), Vector3(-7, 8, -2), "balcony")
	# Atrium ramp: west balcony, y 4 at z 6 up to y 8 at z -2.
	_ramp("AtriumRamp", Vector3(-9, 4, 6), Vector3(-9, 8, -2), 2.0, "balcony")

	for corner: Vector2 in [Vector2(-7, -7), Vector2(7, -7), Vector2(-7, 7), Vector2(7, 7)]:
		_box("Pillar%d%d" % [corner.x, corner.y], Vector3(corner.x - 0.3, -0.1, corner.y - 0.3),
				Vector3(corner.x + 0.3, 12, corner.y + 0.3), "pillar")

	# Rails along balcony inner edges, with gaps where the drop links are.
	_rail_x("Rail1North", 4, -7.1, [Vector2(-7, 1), Vector2(3, 7)])
	_rail_x("Rail1South", 4, 7.0, [Vector2(-7, -3), Vector2(-1, 7)])
	_rail_z("Rail1East", 4, 7.0, [Vector2(-7, 7)])
	_rail_z("Rail1West", 4, -7.1, [Vector2(-7, 7)])
	_rail_x("Rail2North", 8, -7.1, [Vector2(-7, 7)])
	_rail_x("Rail2South", 8, 7.0, [Vector2(-7, 2), Vector2(4, 7)])
	_rail_z("Rail2East", 8, 7.0, [Vector2(-7, 1), Vector2(3, 7)])
	_rail_z("Rail2West", 8, -7.1, [Vector2(-7, -2)])


## Partitions on interior cell edges. Each is a full edge minus one MAZE_GAP opening (at an end
## or the middle), so the maze is always fully connected and full of loops and corners.
func _build_maze_partitions() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = MAZE_SEED
	var index: int = 0
	for along_x: bool in [true, false]:
		for line: int in range(1, MAZE_CELLS):
			for cell: int in MAZE_CELLS:
				if rng.randf() >= MAZE_WALL_CHANCE:
					continue
				var start: float = cell * MAZE_CELL_SIZE
				var end: float = start + MAZE_CELL_SIZE
				var gap_start: float = [start, start + (MAZE_CELL_SIZE - MAZE_GAP) * 0.5,
						end - MAZE_GAP][rng.randi_range(0, 2)]
				for span: Vector2 in [Vector2(start, gap_start), Vector2(gap_start + MAZE_GAP, end)]:
					if span.y - span.x > 0.01:
						_maze_wall("MazeWall%d" % index, along_x, line * MAZE_CELL_SIZE, span)
						index += 1


## A partition along x (constant z = offset) or along z (constant x = offset), maze-local metres.
func _maze_wall(node_name: String, along_x: bool, offset: float, span: Vector2) -> void:
	var half: float = MAZE_WALL_THICKNESS * 0.5
	var min_corner: Vector3
	var max_corner: Vector3
	if along_x:
		min_corner = Vector3(span.x, 0, offset - half)
		max_corner = Vector3(span.y, MAZE_HEIGHT, offset + half)
	else:
		min_corner = Vector3(offset - half, 0, span.x)
		max_corner = Vector3(offset + half, MAZE_HEIGHT, span.y)
	var origin: Vector3 = Vector3(MAZE_ORIGIN.x, 0, MAZE_ORIGIN.y)
	_box(node_name, origin + min_corner, origin + max_corner, "backrooms_wall")


func _add_links(region: NavigationRegion3D) -> void:
	var links: Node3D = _add(region, Node3D.new(), "DropLinks") as Node3D
	_link(links, "Drop1North", Vector3(2, 4, -7.8), Vector3(2, 0, -4.5))
	_link(links, "Drop1South", Vector3(-2, 4, 7.8), Vector3(-2, 0, 4.5))
	_link(links, "Drop2East", Vector3(7.8, 8, 2), Vector3(4.5, 0, 2))
	_link(links, "Drop2South", Vector3(3, 8, 7.8), Vector3(3, 0, 4.5))


func _add_markers() -> Marker3D:
	var player_spawn: Marker3D = _add(_root, Marker3D.new(), "PlayerSpawn") as Marker3D
	player_spawn.position = Vector3(0, 0, 3)
	var spawns: Node3D = _add(_root, Node3D.new(), "NextbotSpawns") as Node3D
	var points: Dictionary[String, Vector3] = {
		"CorridorEnd": Vector3(48.5, 0, 0),
		"RoomA": Vector3(30, 0, -5.75),
		"RoomB": Vector3(39.75, 0, 5.5),
		"PassageWest": Vector3(28, 0, 11.75),
		"PassageEast": Vector3(47.5, 0, 7),
		"Balcony2North": Vector3(0, 8, -8.5),
		"MazeFar": Vector3(-45, 0, -20),
		"MazeMiddle": Vector3(-27, 0, -2),
		"MazeSouth": Vector3(-39, 0, 10),
		"NorthHall": Vector3(-5, 0, -15.75),
		"RoomD": Vector3(18, 0, -20.5),
	}
	for spawn_name: String in points:
		var marker: Marker3D = _add(spawns, Marker3D.new(), "NextbotSpawn" + spawn_name) as Marker3D
		marker.position = points[spawn_name]
	return player_spawn


func _add_gameplay(player_spawn: Marker3D) -> void:
	var player: Player = (load(PLAYER_SCENE) as PackedScene).instantiate() as Player
	_add(_root, player, "Player")
	player.transform = player_spawn.transform

	# Loaded at run time: scripts that use autoloads can't be compiled into a --script tool.
	var director: Node3D = _add(_root, _new_from_script(DIRECTOR_SCRIPT) as Node3D, "NextbotDirector") as Node3D
	var bots: Array[NextbotData] = []
	for path: String in BOTS:
		bots.append(load(path) as NextbotData)
	director.set("tuning", load(DIRECTOR_TUNING))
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
	_add(_root, (load(GAME_OVER_SCENE) as PackedScene).instantiate(), "GameOverMenu")
	_add(_root, (load(PAUSE_MENU_SCENE) as PackedScene).instantiate(), "PauseMenu")
	var music: Node = _add(_root, _new_from_script(LEVEL_MUSIC_SCRIPT) as Node, "LevelMusic")
	music.set("music", load(LEVEL_MUSIC))


func _new_from_script(path: String) -> Object:
	return (load(path) as GDScript).new()


## Visual-only grass over the flat courtyard floor. A recessed CSG carve was tried first: bots
## sank 0.2 m into it and snagged on its 5 cm edge.
func _add_grass() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(14, 14)
	var grass: MeshInstance3D = _add(_root, MeshInstance3D.new(), "CourtyardGrass") as MeshInstance3D
	grass.mesh = plane
	grass.position = Vector3(0, GRASS_LIFT, 0)
	grass.material_override = _material("grass")


func _add_environment() -> void:
	var sky_material: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	var sky: Sky = Sky.new()
	sky.sky_material = sky_material
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(1, 1, 1)
	environment.ambient_light_energy = 0.6
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world: WorldEnvironment = _add(_root, WorldEnvironment.new(), "WorldEnvironment") as WorldEnvironment
	world.environment = environment

	var sun: DirectionalLight3D = _add(_root, DirectionalLight3D.new(), "Sun") as DirectionalLight3D
	sun.rotation_degrees = Vector3(-60, 35, 0)
	sun.shadow_enabled = true


func _new_navigation_mesh() -> NavigationMesh:
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.agent_radius = 0.5
	mesh.agent_height = 2.0
	mesh.agent_max_climb = 0.25
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = PhysicsLayers.WORLD
	mesh.agent_max_slope = 40.0
	# Only bake walkable floors up to the top balcony; ignores the shell's roof.
	mesh.filter_baking_aabb = AABB(Vector3(-50, -1, -25), Vector3(102, 10, 40))
	return mesh


## Raycasts down onto key surfaces to catch layout mistakes (ramp direction, missing floors).
func _probe_geometry() -> bool:
	var checks: Dictionary[String, Array] = {
		"courtyard": [Vector3(0, 2, 0), 0.0],
		"corridor middle": [Vector3(30, 2.5, 0), 0.0],
		"room A": [Vector3(30, 2.5, -5.75), 0.0],
		"stair ramp middle": [Vector3(18, 6, -3.5), 2.0],
		"stair landing": [Vector3(12, 6, -3.5), 4.0],
		"balcony 1 east": [Vector3(8.5, 6, 0), 4.0],
		"atrium ramp middle": [Vector3(-9, 9.5, 2), 6.0],
		"balcony 2 north": [Vector3(0, 10, -8.5), 8.0],
		"passage": [Vector3(28, 2.5, 11.75), 0.0],
		"maze cell": [Vector3(-27, 2.5, -2), 0.0],
		"passage to maze": [Vector3(-5, 2.5, 11.75), 0.0],
		"north hall": [Vector3(10, 2.5, -15.75), 0.0],
		"room D": [Vector3(18, 2.5, -20.5), 0.0],
	}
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


func _rail_x(node_name: String, floor_y: float, z_min: float, spans: Array[Vector2]) -> void:
	for i: int in spans.size():
		_box("%s%d" % [node_name, i], Vector3(spans[i].x, floor_y, z_min),
				Vector3(spans[i].y, floor_y + RAIL_HEIGHT, z_min + RAIL_THICKNESS), "rail")


func _rail_z(node_name: String, floor_y: float, x_min: float, spans: Array[Vector2]) -> void:
	for i: int in spans.size():
		_box("%s%d" % [node_name, i], Vector3(x_min, floor_y, spans[i].x),
				Vector3(x_min + RAIL_THICKNESS, floor_y + RAIL_HEIGHT, spans[i].y), "rail")


func _link(parent: Node3D, node_name: String, start: Vector3, end: Vector3) -> void:
	var link: NavigationLink3D = _add(parent, NavigationLink3D.new(), node_name) as NavigationLink3D
	link.bidirectional = false
	link.start_position = start
	link.end_position = end


func _material(zone: String) -> StandardMaterial3D:
	if not _materials.has(zone):
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.resource_name = zone
		material.albedo_color = ZONE_COLOURS[zone]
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
