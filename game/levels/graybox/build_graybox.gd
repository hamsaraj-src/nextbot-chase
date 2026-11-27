extends "res://game/levels/level_builder.gd"
## Generates graybox.tscn, the "Atrium" map (shared build flow in level_builder.gd).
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
##   North hall z[-17,-14.5] from the maze to Room A's second door, with Rooms C and D off it
##   (linked to each other); Room B has a second door onto the loop passage. A courtyard ramp
##   climbs from the ground (x -5) to the east balcony (x 7) along the south side.
##   The level is one solid block with every space carved out (faces take the carver's material).

const OUTPUT_PATH: String = "res://game/levels/graybox/graybox.tscn"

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
	# Floors are darker than the walls so up and down read at a glance.
	"floor_corridor": Color(0.52, 0.46, 0.34),
	"floor_room": Color(0.34, 0.36, 0.22),
	"floor_passage": Color(0.42, 0.37, 0.48),
	"floor_hall": Color(0.36, 0.43, 0.52),
	"floor_maze": Color(0.55, 0.47, 0.28),
}

## Floor overlay planes: name -> [min corner (x, z), max corner (x, z), zone].
const FLOORS: Dictionary[String, Array] = {
	"Corridor": [Vector2(10, -1.25), Vector2(50, 1.25), "floor_corridor"],
	"RoomA": [Vector2(26, -9.75), Vector2(34, -1.75), "floor_room"],
	"RoomB": [Vector2(36, 1.75), Vector2(43.5, 9.25), "floor_room"],
	"RoomC": [Vector2(0, -23.5), Vector2(8, -17.5), "floor_room"],
	"RoomD": [Vector2(14, -23.5), Vector2(22, -17.5), "floor_room"],
	"RoomLink": [Vector2(8, -21.5), Vector2(14, -19.5), "floor_hall"],
	"PassageEast": [Vector2(46, 1.75), Vector2(49, 10.5), "floor_passage"],
	"PassageWest": [Vector2(-12, 10.5), Vector2(49, 13), "floor_passage"],
	"NorthHall": [Vector2(-12, -17), Vector2(34, -14.5), "floor_hall"],
	"Maze": [Vector2(-48, -23), Vector2(-12, 13), "floor_maze"],
}
## Unshadowed angled light so indoor walls facing different ways get different shades.
const FILL_LIGHT_ENERGY: float = 0.35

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

const DOOR_HEIGHT: float = 2.4


func _output_path() -> String:
	return OUTPUT_PATH


func _root_name() -> String:
	return "Graybox"


func _zone_colours() -> Dictionary[String, Color]:
	return ZONE_COLOURS


func _build_geometry() -> void:
	# Solid block everything is carved from.
	_box("Shell", Vector3(-49, -1, -24), Vector3(51, 13, 14), "shell")

	# Spaces (subtract).
	_carve("Atrium", Vector3(-10, 0, -10), Vector3(10, 30, 10), "atrium")
	_carve("Corridor", Vector3(9.5, 0, -1.25), Vector3(50, 3, 1.25), "corridor")
	_carve("RoomA", Vector3(26, 0, -9.75), Vector3(34, 3.2, -1.75), "room")
	_carve("DoorRoomA", Vector3(29, 0, -1.9), Vector3(31, DOOR_HEIGHT, -1.1), "room")
	_carve("RoomB", Vector3(36, 0, 1.75), Vector3(43.5, 3.2, 9.25), "room")
	_carve("DoorRoomB", Vector3(38.8, 0, 1.1), Vector3(40.8, DOOR_HEIGHT, 1.9), "room")
	_carve("Stairwell", Vector3(10.5, 0, -5.25), Vector3(24, 7.5, -1.75), "stair")
	_carve("DoorStairwell", Vector3(22, 0, -1.9), Vector3(24, DOOR_HEIGHT, -1.1), "stair")
	_carve("StairwellTopExit", Vector3(9.9, 4, -4.5), Vector3(10.6, 4 + DOOR_HEIGHT, -2.5), "stair")
	_carve("PassageEast", Vector3(46, 0, 1.75), Vector3(49, 3, 13), "passage")
	_carve("DoorPassage", Vector3(46.5, 0, 1.1), Vector3(48.5, DOOR_HEIGHT, 1.9), "passage")
	_carve("PassageWest", Vector3(2.5, 0, 10.5), Vector3(49, 3, 13), "passage")
	_carve("DoorPassageAtrium", Vector3(2.5, 0, 9.9), Vector3(4.5, DOOR_HEIGHT, 10.6), "passage")
	_carve("PassageToMaze", Vector3(-12.5, 0, 10.5), Vector3(2.5, 3, 13), "passage")
	_carve("Maze", Vector3(MAZE_ORIGIN.x, 0, MAZE_ORIGIN.y),
			Vector3(MAZE_ORIGIN.x + MAZE_CELLS * MAZE_CELL_SIZE, MAZE_HEIGHT,
			MAZE_ORIGIN.y + MAZE_CELLS * MAZE_CELL_SIZE), "backrooms")
	_carve("AtriumWestGate", Vector3(-12.5, 0, -1.5), Vector3(-9.9, DOOR_HEIGHT, 1.5), "backrooms")
	_carve("NorthHall", Vector3(-12.5, 0, -17), Vector3(34, 3, -14.5), "hall")
	_carve("DoorRoomANorth", Vector3(29, 0, -14.6), Vector3(31, DOOR_HEIGHT, -9.6), "room")
	_carve("RoomC", Vector3(0, 0, -23.5), Vector3(8, 3.2, -17.5), "room")
	_carve("DoorRoomC", Vector3(3, 0, -17.6), Vector3(5, DOOR_HEIGHT, -16.9), "room")
	_carve("RoomD", Vector3(14, 0, -23.5), Vector3(22, 3.2, -17.5), "room")
	_carve("DoorRoomD", Vector3(17, 0, -17.6), Vector3(19, DOOR_HEIGHT, -16.9), "room")
	# Loops instead of dead ends: Room B opens onto the loop passage, Rooms C and D are linked.
	_carve("DoorRoomBSouth", Vector3(38.8, 0, 9.1), Vector3(40.8, DOOR_HEIGHT, 10.6), "room")
	_carve("RoomLink", Vector3(7.9, 0, -21.5), Vector3(14.1, DOOR_HEIGHT, -19.5), "hall")
	_maze("MazeWall", Vector3(MAZE_ORIGIN.x, 0, MAZE_ORIGIN.y), MAZE_CELLS, MAZE_CELL_SIZE, MAZE_HEIGHT,
			MAZE_WALL_THICKNESS, MAZE_GAP, MAZE_WALL_CHANCE, MAZE_SEED, "backrooms_wall")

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
	# Courtyard ramp: ground at x -5 up to the east balcony (y 4) along the south side.
	_ramp("CourtyardRamp", Vector3(-5, 0, 5.5), Vector3(7, 4, 5.5), 2.0, "balcony")
	# Short curbs on both sides of the low end: where the ramp is barely above the floor the navmesh
	# lets bots step off sideways, and they strand on the edge. Higher up the drop is too big to path.
	for side_z: float in [4.45, 6.55]:
		_ramp_rail("CourtyardRampCurb%d" % roundi(side_z * 10), Vector3(-5, 0, side_z), Vector3(-2, 1, side_z),
				RAIL_HEIGHT, RAIL_THICKNESS, "rail")

	for corner: Vector2 in [Vector2(-7, -7), Vector2(7, -7), Vector2(-7, 7), Vector2(7, 7)]:
		_box("Pillar%d%d" % [corner.x, corner.y], Vector3(corner.x - 0.3, -0.1, corner.y - 0.3),
				Vector3(corner.x + 0.3, 12, corner.y + 0.3), "pillar")

	# Rails along balcony inner edges, with gaps where the drop links are.
	_rail_x("Rail1North", 4, -7.1, [Vector2(-7, 1), Vector2(3, 7)])
	_rail_x("Rail1South", 4, 7.0, [Vector2(-5, 7)])  # Drop gap at the west end, clear of the ramp.
	_rail_z("Rail1East", 4, 7.0, [Vector2(-7, 4.5)])  # Open where the courtyard ramp arrives.
	_rail_z("Rail1West", 4, -7.1, [Vector2(-7, 7)])
	_rail_x("Rail2North", 8, -7.1, [Vector2(-7, 7)])
	_rail_x("Rail2South", 8, 7.0, [Vector2(-5, 7)])
	_rail_z("Rail2East", 8, 7.0, [Vector2(-7, 1), Vector2(3, 7)])
	_rail_z("Rail2West", 8, -7.1, [Vector2(-7, -2)])


func _add_links(region: NavigationRegion3D) -> void:
	var links: Node3D = _add(region, Node3D.new(), "DropLinks") as Node3D
	_link(links, "Drop1North", Vector3(2, 4, -7.8), Vector3(2, 0, -4.5))
	_link(links, "Drop1South", Vector3(-6, 4, 7.8), Vector3(-6, 0, 3.5))
	_link(links, "Drop2East", Vector3(7.8, 8, 2), Vector3(4.5, 0, 2))
	_link(links, "Drop2South", Vector3(-6, 8, 7.8), Vector3(-6, 0, 3.5))


func _add_markers() -> Marker3D:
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
	return _add_spawn_markers(Vector3(0, 0, 3), points)


## Visual-only grass over the flat courtyard floor. A recessed CSG carve was tried first: bots
## sank 0.2 m into it and snagged on its 5 cm edge.
func _add_decor() -> void:
	_plane("CourtyardGrass", Vector3(0, GRASS_LIFT, 0), Vector2(14, 14), _material("grass"))
	var floors: Node3D = _add(_root, Node3D.new(), "Floors") as Node3D
	for floor_name: String in FLOORS:
		var corners: Array = FLOORS[floor_name]
		var low: Vector2 = corners[0]
		var high: Vector2 = corners[1]
		_plane(floor_name, Vector3((low.x + high.x) * 0.5, SURFACE_LIFT, (low.y + high.y) * 0.5), high - low,
				_material(corners[2]), false, floors)


func _add_environment() -> void:
	super()
	var fill: DirectionalLight3D = _add(_root, DirectionalLight3D.new(), "FillLight") as DirectionalLight3D
	fill.rotation_degrees = Vector3(-35, -60, 0)
	fill.light_energy = FILL_LIGHT_ENERGY
	fill.shadow_enabled = false


## Only bake walkable floors up to the top balcony; ignores the shell's roof.
func _navmesh_bounds() -> AABB:
	return AABB(Vector3(-50, -1, -25), Vector3(102, 10, 40))


func _probes() -> Dictionary[String, Array]:
	return {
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
		"courtyard ramp middle": [Vector3(1, 6, 5.5), 2.0],
		"room link": [Vector3(11, 2.5, -20.5), 0.0],
	}
