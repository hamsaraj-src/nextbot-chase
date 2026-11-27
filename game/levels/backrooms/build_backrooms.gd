extends "res://game/levels/level_builder.gd"
## Generates backrooms.tscn: an endless-feeling yellow office maze under buzzing ceiling lights.
##   "$GODOT" --headless --path . --script res://game/levels/backrooms/build_backrooms.gd
##
## Layout (metres, +x east, -z north, one floor at y 0, ceiling at 3 m):
##   60 x 60 m maze x[-30,30] z[-30,30]: 10 x 10 cells of 6 m, seeded partitions with 2 m gaps.
##   Three open areas break up the corridors: a long hall (NW), a pillar hall (SE), a small room (SW).
##   Player starts near the middle; bots spawn around the edges.

const OUTPUT_PATH: String = "res://game/levels/backrooms/backrooms.tscn"
const MUSIC: String = "res://assets/audio/music/placeholder_ambient_drone.wav"

const ORIGIN: Vector3 = Vector3(-30, 0, -30)
const CELLS: int = 10
const CELL_SIZE: float = 6.0
const HEIGHT: float = 3.0
const WALL_THICKNESS: float = 0.3
const GAP: float = 2.0
const WALL_CHANCE: float = 0.62
const SEED: int = 21
## Cell rects with no partitions inside them.
const OPEN_AREAS: Array[Rect2i] = [Rect2i(1, 1, 3, 2), Rect2i(6, 5, 3, 3), Rect2i(2, 6, 2, 2)]
## Pillars in the pillar hall, (x, z).
const PILLARS: Array[Vector2] = [Vector2(12, 6), Vector2(18, 6), Vector2(12, 12), Vector2(18, 12)]
const PILLAR_SIZE: float = 0.8
const LIGHT_PANEL_SIZE: Vector2 = Vector2(1.2, 0.6)

const ZONE_COLOURS: Dictionary[String, Color] = {
	"shell": Color(0.3, 0.28, 0.2),
	"wallpaper": Color(0.93, 0.85, 0.47),
	"partition": Color(0.88, 0.8, 0.42),
	"carpet": Color(0.58, 0.5, 0.3),
	"ceiling": Color(0.88, 0.86, 0.74),
}


func _output_path() -> String:
	return OUTPUT_PATH


func _root_name() -> String:
	return "Backrooms"


func _zone_colours() -> Dictionary[String, Color]:
	return ZONE_COLOURS


func _music_path() -> String:
	return MUSIC


func _build_geometry() -> void:
	var size: float = CELLS * CELL_SIZE
	_box("Shell", ORIGIN + Vector3(-1, -1, -1), ORIGIN + Vector3(size + 1, HEIGHT + 1, size + 1), "shell")
	_carve("Rooms", ORIGIN, ORIGIN + Vector3(size, HEIGHT, size), "wallpaper")
	_maze("Partition", ORIGIN, CELLS, CELL_SIZE, HEIGHT, WALL_THICKNESS, GAP, WALL_CHANCE, SEED,
			"partition", OPEN_AREAS)
	for i: int in PILLARS.size():
		var p: Vector2 = PILLARS[i]
		var half: float = PILLAR_SIZE * 0.5
		_box("Pillar%d" % i, Vector3(p.x - half, 0, p.y - half), Vector3(p.x + half, HEIGHT, p.y + half), "partition")


func _add_markers() -> Marker3D:
	var points: Dictionary[String, Vector3] = {}
	var cells: Dictionary[String, Vector2i] = {
		"NorthWest": Vector2i(0, 0), "NorthEast": Vector2i(9, 0), "SouthWest": Vector2i(0, 9),
		"SouthEast": Vector2i(9, 9), "North": Vector2i(4, 0), "West": Vector2i(0, 5),
		"East": Vector2i(9, 4), "South": Vector2i(5, 9), "PillarHall": Vector2i(8, 7),
		"Hall": Vector2i(1, 1),
	}
	for spawn_name: String in cells:
		points[spawn_name] = cell_center(cells[spawn_name])
	return _add_spawn_markers(cell_center(Vector2i(5, 5)), points)


static func cell_center(cell: Vector2i) -> Vector3:
	return ORIGIN + Vector3((cell.x + 0.5) * CELL_SIZE, 0, (cell.y + 0.5) * CELL_SIZE)


func _add_decor() -> void:
	var size: float = CELLS * CELL_SIZE
	var middle: Vector3 = ORIGIN + Vector3(size * 0.5, 0, size * 0.5)
	_plane("Carpet", middle + Vector3(0, SURFACE_LIFT, 0), Vector2(size, size), _material("carpet"))
	_plane("CeilingTiles", middle + Vector3(0, HEIGHT - SURFACE_LIFT, 0), Vector2(size, size),
			_material("ceiling"), true)
	var glow: StandardMaterial3D = _glow_material(Color(1.0, 0.98, 0.86))
	var lights: Node3D = _add(_root, Node3D.new(), "CeilingLights") as Node3D
	for i: int in CELLS:
		for j: int in CELLS:
			if (i + j) % 2 != 0:
				continue
			_plane("Light%d_%d" % [i, j], cell_center(Vector2i(i, j)) + Vector3(0, HEIGHT - SURFACE_LIFT * 2.0, 0),
					LIGHT_PANEL_SIZE, glow, true, lights)


## Enclosed and fluorescent: warm ambient light, yellow haze, and an unshadowed angled fill light so
## walls facing different ways get different shades.
func _add_environment() -> void:
	_add_indoor_environment(Color(0.12, 0.11, 0.06), Color(1.0, 0.94, 0.72), 0.85,
			Color(0.78, 0.72, 0.46), 0.03)
	var fill: DirectionalLight3D = _add(_root, DirectionalLight3D.new(), "FillLight") as DirectionalLight3D
	fill.rotation_degrees = Vector3(-55, 30, 0)
	fill.light_color = Color(1.0, 0.95, 0.78)
	fill.light_energy = 0.45
	fill.shadow_enabled = false


func _navmesh_bounds() -> AABB:
	return AABB(ORIGIN + Vector3(-1, -1, -1), Vector3(CELLS * CELL_SIZE + 2, HEIGHT + 1.5, CELLS * CELL_SIZE + 2))


func _probes() -> Dictionary[String, Array]:
	return {
		"middle cell": [cell_center(Vector2i(5, 5)) + Vector3(0, 2.5, 0), 0.0],
		"north-west corner": [cell_center(Vector2i(0, 0)) + Vector3(0, 2.5, 0), 0.0],
		"south-east corner": [cell_center(Vector2i(9, 9)) + Vector3(0, 2.5, 0), 0.0],
		"pillar hall": [Vector3(15, 2.5, 9), 0.0],
	}
