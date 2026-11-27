extends "res://game/levels/level_builder.gd"
## Generates village.tscn: a sunny Mediterranean seaside village (original layout, CC0 textures).
##   "$GODOT" --headless --path . --script res://game/levels/village/build_village.gd
##
## Layout (metres, +x east, -z north, town at y 0):
##   Plaza x[-12,12] z[-10,10] (tiles, raised 6 cm) with a stone fountain in the middle, ringed by
##   houses with gaps for streets: north to a ramp up to the church terrace (y 3, z < -34), west to
##   the olive grove (x < -30), east past a walk-through furnished house, south to the beach.
##   The town edge at z 20 drops 2 m to the beach (two ramps, two drop links); the sea starts at
##   z 36 behind an invisible wall. Stone walls close the north, east and west edges.
##   Collidable geometry is CSG (navmesh source); windows, roofs, foliage and water are visual only.

const OUTPUT_PATH: String = "res://game/levels/village/village.tscn"
const TEXTURE_DIR: String = "res://assets/textures/village/"
const SKY: String = "res://assets/textures/sky/kloofendal_48d_partly_cloudy_puresky_1k.hdr"
const MUSIC: String = "res://assets/audio/music/placeholder_chase_theme.wav"

const PLAZA_RAISE: float = 0.06
const BEACH_Y: float = -2.0
const TERRACE_Y: float = 3.0
const SEA_Z: float = 36.0
const SEA_Y: float = -2.25
const EDGE_WALL_HEIGHT: float = 4.0
const FLOOR_HEIGHT: float = 2.8
const WINDOW_SIZE: Vector2 = Vector2(1.0, 1.4)
const SHUTTER_WIDTH: float = 0.5
const DOOR_SIZE: Vector2 = Vector2(1.3, 2.3)
const ROOF_RISE: float = 1.8
const ROOF_OVERHANG: float = 0.35
const TREE_SEED: int = 12
## Ramp-side curbs run until the ramp surface is this high, m.
const CURB_RISE: float = 0.8

## Zone -> [texture id, tint, metres per texture tile]. Zones without a texture use a flat colour.
const TEXTURED: Dictionary[String, Array] = {
	"cobble": ["cobblestone_floor_08", Color(1, 1, 1), 2.0],
	"plaza": ["brown_floor_tiles", Color(1, 0.93, 0.88), 2.5],
	"grass": ["sparse_grass", Color(1, 1, 1), 3.0],
	"dirt": ["park_dirt", Color(1, 1, 1), 3.0],
	"sand": ["coast_sand_01", Color(1, 0.98, 0.94), 3.0],
	"stone": ["stacked_stone_wall", Color(1, 1, 1), 2.0],
	"wood": ["wood_floor_worn", Color(1, 1, 1), 2.0],
	"roof": ["clay_roof_tiles_02", Color(1, 1, 1), 2.0],
	"plaster_white": ["painted_plaster_wall", Color(1, 1, 1), 3.0],
	"plaster_yellow": ["painted_plaster_wall", Color(1.0, 0.82, 0.38), 3.0],
	"plaster_orange": ["painted_plaster_wall", Color(0.95, 0.55, 0.3), 3.0],
	"plaster_red": ["painted_plaster_wall", Color(0.85, 0.32, 0.3), 3.0],
	"plaster_green": ["painted_plaster_wall", Color(0.45, 0.62, 0.45), 3.0],
	"plaster_blue": ["painted_plaster_wall", Color(0.55, 0.7, 0.85), 3.0],
}
const FLAT: Dictionary[String, Color] = {
	"glass": Color(0.12, 0.16, 0.2),
	"door": Color(0.36, 0.22, 0.12),
	"shutter_green": Color(0.22, 0.42, 0.28),
	"shutter_blue": Color(0.2, 0.36, 0.55),
	"foliage_olive": Color(0.42, 0.5, 0.32),
	"foliage_cypress": Color(0.13, 0.24, 0.12),
	"bark": Color(0.33, 0.27, 0.2),
	"fabric": Color(0.55, 0.32, 0.2),
	"water": Color(0.1, 0.42, 0.55),
}

## [name, min (x, z), max (x, z), height, wall zone, shutter zone, door side ("n","s","e","w")]
const HOUSES: Array[Array] = [
	["NorthWest", Vector2(-12, -18), Vector2(-4, -11), 7.0, "plaster_yellow", "shutter_green", "s"],
	["NorthEast", Vector2(4, -18), Vector2(12, -11), 8.0, "plaster_white", "shutter_blue", "s"],
	["WestNorth", Vector2(-20, -8), Vector2(-13, -1), 6.0, "plaster_orange", "shutter_green", "e"],
	["WestSouth", Vector2(-20, 2), Vector2(-13, 9), 7.0, "plaster_green", "shutter_green", "e"],
	["EastNorth", Vector2(13, -9), Vector2(20, -2), 9.0, "plaster_red", "shutter_green", "w"],
	["SouthWest", Vector2(-12, 12), Vector2(-4, 18), 6.0, "plaster_blue", "shutter_blue", "n"],
	["SouthEast", Vector2(4, 12), Vector2(12, 18), 7.0, "plaster_yellow", "shutter_green", "n"],
	["OuterNorthWest", Vector2(-30, -22), Vector2(-22, -12), 8.0, "plaster_white", "shutter_blue", "e"],
	["OuterNorthEast", Vector2(22, -22), Vector2(32, -12), 7.0, "plaster_orange", "shutter_green", "w"],
	["OuterSouthEast", Vector2(25, 10), Vector2(35, 18), 6.0, "plaster_green", "shutter_blue", "w"],
	["OuterSouthWest", Vector2(-30, 10), Vector2(-22, 18), 7.0, "plaster_red", "shutter_green", "e"],
	["OuterEast", Vector2(26, -6), Vector2(36, 4), 8.0, "plaster_yellow", "shutter_blue", "w"],
]
## The walk-through house east of the plaza: shell, interior and two doors (west, east).
const OPEN_HOUSE_MIN: Vector2 = Vector2(13, 1)
const OPEN_HOUSE_MAX: Vector2 = Vector2(22, 9)
const OPEN_HOUSE_HEIGHT: float = 6.0
const WALL_THICKNESS: float = 0.4
const INTERIOR_HEIGHT: float = 3.2

var _windows: SurfaceTool
var _shutters: Dictionary[String, SurfaceTool] = {}
var _doors: SurfaceTool
## Filled while building geometry, dressed with visual-only foliage in _add_decor.
var _trees_visual: Array[Array] = []
var _cypress_visual: Array[Vector3] = []


func _output_path() -> String:
	return OUTPUT_PATH


func _root_name() -> String:
	return "Village"


func _music_path() -> String:
	return MUSIC


func _zone_colours() -> Dictionary[String, Color]:
	return FLAT


func _material(zone: String) -> StandardMaterial3D:
	if _materials.has(zone):
		return _materials[zone]
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.resource_name = zone
	if TEXTURED.has(zone):
		var spec: Array = TEXTURED[zone]
		material.albedo_texture = load(TEXTURE_DIR + "%s_diff_1k.jpg" % spec[0]) as Texture2D
		material.albedo_color = spec[1]
		material.normal_enabled = true
		material.normal_texture = load(TEXTURE_DIR + "%s_nor_gl_1k.jpg" % spec[0]) as Texture2D
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE / float(spec[2])
		material.roughness = 0.9
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	else:
		material.albedo_color = FLAT[zone]
		material.roughness = 0.15 if zone == "water" or zone == "glass" else 0.85
		if zone == "water":
			material.metallic = 0.3
		# Facade quads (windows, doors, shutters) show from either side.
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materials[zone] = material
	return material


# --- Geometry (collidable, navmesh source) ---

func _build_geometry() -> void:
	# Ground: town cobbles, grass all round, beach 2 m lower to the south.
	_box("Town", Vector3(-30, -3, -30), Vector3(40, 0, 20), "cobble")
	_box("GroveGround", Vector3(-60, -3, -30), Vector3(-30, 0, 20), "grass")
	_box("EastGround", Vector3(40, -3, -30), Vector3(60, 0, 20), "grass")
	_box("NorthGround", Vector3(-60, -3, -50), Vector3(60, 0, -30), "grass")
	_box("Beach", Vector3(-60, -4, 20), Vector3(60, BEACH_Y, SEA_Z + 4), "sand")
	_box("Plaza", Vector3(-12, -0.5, -10), Vector3(12, PLAZA_RAISE, 10), "plaza")
	for path: Array in [[Vector3(-60, -0.5, -2.5), Vector3(-30, 0.03, 0.5)],
			[Vector3(-46, -0.5, -30), Vector3(-43, 0.03, 20)]]:
		_box("GrovePath%d" % roundi(path[0].z), path[0], path[1], "dirt")

	# Edge walls (north, west, east); the sea closes the south.
	_box("EdgeNorth", Vector3(-60, 0, -51), Vector3(60, EDGE_WALL_HEIGHT, -50), "stone")
	_box("EdgeWest", Vector3(-61, BEACH_Y, -51), Vector3(-60, EDGE_WALL_HEIGHT, SEA_Z), "stone")
	_box("EdgeEast", Vector3(60, BEACH_Y, -51), Vector3(61, EDGE_WALL_HEIGHT, SEA_Z), "stone")

	_build_fountain()
	for house: Array in HOUSES:
		_box("House" + house[0], Vector3(house[1].x, -0.1, house[1].y), Vector3(house[2].x, house[3], house[2].y), house[4])
	_build_open_house()
	_build_church()
	_build_beach_access()
	_build_grove_walls()
	_build_pergola()
	_build_trees()


func _build_fountain() -> void:
	_cylinder("FountainBasin", Vector3(0, PLAZA_RAISE, 0), 3.0, 0.6, "stone")
	_cylinder("FountainPillar", Vector3(0, PLAZA_RAISE + 0.6, 0), 0.45, 1.2, "stone")
	_cylinder("FountainBowl", Vector3(0, PLAZA_RAISE + 1.8, 0), 1.3, 0.3, "stone")
	_cylinder("FountainTop", Vector3(0, PLAZA_RAISE + 2.1, 0), 0.25, 0.7, "stone")


func _build_open_house() -> void:
	var low: Vector2 = OPEN_HOUSE_MIN
	var high: Vector2 = OPEN_HOUSE_MAX
	var t: float = WALL_THICKNESS
	_box("HouseOpen", Vector3(low.x, -0.1, low.y), Vector3(high.x, OPEN_HOUSE_HEIGHT, high.y), "plaster_white")
	_carve("OpenHouseInside", Vector3(low.x + t, 0, low.y + t), Vector3(high.x - t, INTERIOR_HEIGHT, high.y - t), "plaster_white")
	var mid: float = (low.y + high.y) * 0.5
	_carve("OpenHouseDoorWest", Vector3(low.x - 0.1, 0, mid - 1.0), Vector3(low.x + t + 0.1, 2.4, mid + 1.0), "plaster_white")
	_carve("OpenHouseDoorEast", Vector3(high.x - t - 0.1, 0, mid - 1.0), Vector3(high.x + 0.1, 2.4, mid + 1.0), "plaster_white")
	# Furniture: a sofa and armchair against the north wall, a low table, a dresser on the south.
	_box("Sofa", Vector3(15, 0, low.y + t), Vector3(17.6, 0.8, low.y + t + 0.9), "fabric")
	_box("Armchair", Vector3(19.2, 0, low.y + t), Vector3(20.2, 0.8, low.y + t + 0.9), "fabric")
	_box("Table", Vector3(16, 0, 3.4), Vector3(17.4, 0.45, 4.2), "door")
	_box("Dresser", Vector3(18.5, 0, high.y - t - 0.6), Vector3(20.5, 1.1, high.y - t), "door")


func _build_church() -> void:
	_box("Terrace", Vector3(-14, -0.5, -48), Vector3(14, TERRACE_Y, -34), "stone")
	_ramp("ChurchRamp", Vector3(0, 0, -21.5), Vector3(0, TERRACE_Y, -34), 5.0, "cobble")
	_low_end_curbs("ChurchRamp", Vector3(0, 0, -21.5), Vector3(0, TERRACE_Y, -34), 5.0)
	_box("Church", Vector3(-6, TERRACE_Y - 0.1, -47), Vector3(6, TERRACE_Y + 9, -39), "plaster_white")
	_box("BellTower", Vector3(4, TERRACE_Y - 0.1, -41), Vector3(7.5, TERRACE_Y + 15, -37.5), "plaster_white")


## Two ramps and two drop links from the town edge (z 20, y 0) to the beach (y -2).
func _build_beach_access() -> void:
	for x: float in [0.0, -38.0]:
		_ramp("BeachRamp%d" % roundi(x), Vector3(x, BEACH_Y, 28), Vector3(x, 0, 20), 4.0, "stone")
		_low_end_curbs("BeachRamp%d" % roundi(x), Vector3(x, BEACH_Y, 28), Vector3(x, 0, 20), 4.0)


## Curbs along both sides of a ramp's low end: where it is barely above the floor the navmesh lets
## bots step on sideways and they strand on the edge. Higher up the side drop is too big to path.
func _low_end_curbs(prefix: String, low: Vector3, high: Vector3, width: float) -> void:
	var run: Vector3 = Vector3(high.x - low.x, 0, high.z - low.z)
	var side: Vector3 = run.normalized().cross(Vector3.UP)
	var curb_length: float = minf(run.length(), CURB_RISE * run.length() / maxf(high.y - low.y, 0.01))
	var curb_end: Vector3 = low + run.normalized() * curb_length + Vector3.UP * CURB_RISE
	for s: float in [1.0, -1.0]:
		var offset: Vector3 = side * s * (width * 0.5 + RAIL_THICKNESS * 0.5)
		_ramp_rail("%sCurb%d" % [prefix, roundi(s)], low + offset, curb_end + offset, RAIL_HEIGHT * 0.6,
				RAIL_THICKNESS * 2.0, "stone")


## Low dry-stone walls criss-crossing the grove, with gaps to run through or vault.
func _build_grove_walls() -> void:
	var walls: Array[Array] = [
		[Vector3(-58, 0, -18), Vector3(-48, 0.8, -17.4)], [Vector3(-41, 0, -18), Vector3(-32, 0.8, -17.4)],
		[Vector3(-58, 0, 8), Vector3(-49, 0.8, 8.6)], [Vector3(-40, 0, 8), Vector3(-33, 0.8, 8.6)],
		[Vector3(-52.3, 0, -12), Vector3(-51.7, 0.8, -4)], [Vector3(-36.3, 0, 2), Vector3(-35.7, 0.8, 14)],
	]
	for i: int in walls.size():
		_box("GroveWall%d" % i, walls[i][0], walls[i][1], "stone")


## Pergola over the plaza's south-west corner: four posts (collide) and beams (visual).
func _build_pergola() -> void:
	for corner: Vector2 in [Vector2(-11, 3), Vector2(-6, 3), Vector2(-11, 8), Vector2(-6, 8)]:
		_box("PergolaPost%d_%d" % [corner.x, corner.y], Vector3(corner.x - 0.12, PLAZA_RAISE, corner.y - 0.12),
				Vector3(corner.x + 0.12, 2.7, corner.y + 0.12), "door")


## Olive trees (thin trunks, collide) in the grove and on the plaza; cypresses along the edges.
func _build_trees() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = TREE_SEED
	var index: int = 0
	for x: int in range(-56, -32, 6):
		for z: int in range(-26, 18, 7):
			var at: Vector3 = Vector3(x + rng.randf_range(-1.5, 1.5), 0, z + rng.randf_range(-1.5, 1.5))
			if absf(at.z + 1.0) < 2.5 or absf(at.x + 44.5) < 2.5:
				continue  # Keep the dirt paths clear.
			_olive(index, at, rng)
			index += 1
	for at: Vector3 in [Vector3(-9, PLAZA_RAISE, -7), Vector3(9, PLAZA_RAISE, 7)]:
		_olive(index, at, rng)
		index += 1
	var cypresses: Array[Vector3] = [Vector3(-4, 0, -26), Vector3(4, 0, -26), Vector3(-4, 0, -31), Vector3(4, 0, -31),
			Vector3(-12, TERRACE_Y, -36), Vector3(12, TERRACE_Y, -36), Vector3(45, 0, -20), Vector3(50, 0, -8),
			Vector3(44, 0, 8), Vector3(-25, 0, -27), Vector3(-15, 0, 19), Vector3(18, 0, 19)]
	for i: int in cypresses.size():
		_cypress(i, cypresses[i])


func _olive(index: int, at: Vector3, rng: RandomNumberGenerator) -> void:
	_cylinder("OliveTrunk%d" % index, at, 0.22, 2.6, "bark")
	_trees_visual.append([at, rng.randf_range(1.2, 1.6)])


func _cypress(index: int, at: Vector3) -> void:
	# The bushy base collides; the tall spire above is visual.
	_cylinder("CypressBase%d" % index, at, 0.75, 2.2, "foliage_cypress")
	_cypress_visual.append(at)


func _add_links(region: NavigationRegion3D) -> void:
	var links: Node3D = _add(region, Node3D.new(), "DropLinks") as Node3D
	_link(links, "BeachDropEast", Vector3(20, 0, 19.2), Vector3(20, BEACH_Y, 22))
	_link(links, "BeachDropWest", Vector3(-20, 0, 19.2), Vector3(-20, BEACH_Y, 22))


func _add_markers() -> Marker3D:
	var points: Dictionary[String, Vector3] = {
		"ChurchTerrace": Vector3(-10, TERRACE_Y, -36.5), "NorthStreet": Vector3(-2.5, 0, -20),
		"GroveNorth": Vector3(-50, 0, -24), "GroveSouth": Vector3(-55, 0, 15), "GrovePath": Vector3(-44.5, 0, -8),
		"EastField": Vector3(52, 0, -15), "EastStreet": Vector3(38, 0, 8), "OuterNorthEast": Vector3(35, 0, -26),
		"BeachWest": Vector3(-45, BEACH_Y, 30), "BeachEast": Vector3(40, BEACH_Y, 30), "BeachCentre": Vector3(10, BEACH_Y, 32),
		"OpenHouse": Vector3(17.5, 0, 6.5),
	}
	return _add_spawn_markers(Vector3(0, PLAZA_RAISE, 7), points)


# --- Visual-only decor ---

func _add_decor() -> void:
	var decor: Node3D = _add(_root, Node3D.new(), "Decor") as Node3D
	_windows = _new_surface()
	_doors = _new_surface()
	for house: Array in HOUSES:
		_dress_house(house[1], house[2], house[3], house[4], house[5], house[6])
		_roof(decor, "Roof" + house[0], house[1], house[2], house[3])
	_dress_house(OPEN_HOUSE_MIN, OPEN_HOUSE_MAX, OPEN_HOUSE_HEIGHT, "plaster_white", "shutter_blue", "")
	_roof(decor, "RoofOpen", OPEN_HOUSE_MIN, OPEN_HOUSE_MAX, OPEN_HOUSE_HEIGHT)
	_roof(decor, "RoofChurch", Vector2(-6, -47), Vector2(6, -39), TERRACE_Y + 9.0)
	_commit(decor, "Windows", _windows, "glass")
	_commit(decor, "Doors", _doors, "door")
	for zone: String in _shutters:
		_commit(decor, "Shutters_" + zone, _shutters[zone], zone)

	# Interior wood floor, pergola beams, water in the fountain bowl and the sea.
	var mid: Vector2 = (OPEN_HOUSE_MIN + OPEN_HOUSE_MAX) * 0.5
	var inner: Vector2 = OPEN_HOUSE_MAX - OPEN_HOUSE_MIN - Vector2.ONE * WALL_THICKNESS * 2.0
	_plane("OpenHouseFloor", Vector3(mid.x, SURFACE_LIFT, mid.y), inner, _material("wood"), false, decor)
	for i: int in 6:
		var x: float = -11.3 + i * 1.06
		_beam(decor, "PergolaSlat%d" % i, Vector3(x, 2.75, 5.5), Vector3(0.12, 0.12, 5.6))
	for z: float in [3.0, 8.0]:
		_beam(decor, "PergolaBeam%d" % roundi(z), Vector3(-8.5, 2.85, z), Vector3(5.6, 0.16, 0.16))
	# Square of water inside the round basin rim (half-diagonal 2.8 m < 3 m radius).
	_plane("FountainWater", Vector3(0, PLAZA_RAISE + 0.61, 0), Vector2(4.0, 4.0), _material("water"), false, decor)
	_plane("Sea", Vector3(0, SEA_Y, SEA_Z + 150.0), Vector2(600, 300), _material("water"), false, decor)
	_add_sea_wall()

	for tree: Array in _trees_visual:
		var at: Vector3 = tree[0]
		for k: int in 3:
			var offset: Vector3 = Vector3([-0.6, 0.7, 0.0][k], [2.9, 3.1, 3.7][k], [0.3, -0.4, 0.5][k])
			_sphere(decor, "OliveLeaves", at + offset, tree[1], "foliage_olive")
	for at: Vector3 in _cypress_visual:
		var spire: MeshInstance3D = MeshInstance3D.new()
		var mesh: CylinderMesh = CylinderMesh.new()
		mesh.top_radius = 0.05
		mesh.bottom_radius = 0.95
		mesh.height = 7.5
		spire.mesh = mesh
		spire.material_override = _material("foliage_cypress")
		_add(decor, spire, "CypressSpire")
		spire.position = at + Vector3(0, 1.2 + mesh.height * 0.5, 0)


## Windows with shutters on every upper floor of every facade, and a door on the given side.
func _dress_house(low: Vector2, high: Vector2, height: float, _wall: String, shutter: String, door_side: String) -> void:
	if not _shutters.has(shutter):
		_shutters[shutter] = _new_surface()
	var facades: Dictionary[String, Array] = {
		"n": [Vector3(low.x, 0, low.y), Vector3(high.x, 0, low.y), Vector3(0, 0, -1)],
		"s": [Vector3(high.x, 0, high.y), Vector3(low.x, 0, high.y), Vector3(0, 0, 1)],
		"w": [Vector3(low.x, 0, high.y), Vector3(low.x, 0, low.y), Vector3(-1, 0, 0)],
		"e": [Vector3(high.x, 0, low.y), Vector3(high.x, 0, high.y), Vector3(1, 0, 0)],
	}
	for side: String in facades:
		var start: Vector3 = facades[side][0]
		var end: Vector3 = facades[side][1]
		var normal: Vector3 = facades[side][2]
		var along: Vector3 = (end - start).normalized()
		var length: float = start.distance_to(end)
		var count: int = maxi(floori(length / 3.0), 1)
		var y: float = FLOOR_HEIGHT + 1.4
		while y + WINDOW_SIZE.y * 0.5 < height - 0.8:
			for i: int in count:
				var centre: Vector3 = start + along * (length * (i + 0.5) / count) + Vector3(0, y, 0) + normal * 0.03
				_quad(_windows, centre, along, normal, WINDOW_SIZE)
				for s: float in [-1.0, 1.0]:
					var shutter_centre: Vector3 = centre + along * s * (WINDOW_SIZE.x + SHUTTER_WIDTH) * 0.5 + normal * 0.01
					_quad(_shutters[shutter], shutter_centre, along, normal, Vector2(SHUTTER_WIDTH, WINDOW_SIZE.y))
			y += FLOOR_HEIGHT
		if side == door_side:
			var door_centre: Vector3 = start + along * length * 0.5 + Vector3(0, DOOR_SIZE.y * 0.5, 0) + normal * 0.03
			_quad(_doors, door_centre, along, normal, DOOR_SIZE)


## Gable roof along the house's longer side.
func _roof(parent: Node3D, roof_name: String, low: Vector2, high: Vector2, height: float) -> void:
	var size: Vector2 = high - low
	var along_x: bool = size.x >= size.y
	var mesh: PrismMesh = PrismMesh.new()
	var span: float = (size.y if along_x else size.x) + ROOF_OVERHANG * 2.0
	var length: float = (size.x if along_x else size.y) + ROOF_OVERHANG * 2.0
	mesh.size = Vector3(span, ROOF_RISE, length)
	var roof: MeshInstance3D = MeshInstance3D.new()
	roof.mesh = mesh
	roof.material_override = _material("roof")
	_add(parent, roof, roof_name)
	roof.position = Vector3((low.x + high.x) * 0.5, height + ROOF_RISE * 0.5, (low.y + high.y) * 0.5)
	if along_x:
		roof.rotation_degrees = Vector3(0, 90, 0)


func _beam(parent: Node3D, beam_name: String, centre: Vector3, size: Vector3) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var beam: MeshInstance3D = MeshInstance3D.new()
	beam.mesh = mesh
	beam.material_override = _material("door")
	_add(parent, beam, beam_name)
	beam.position = centre


func _sphere(parent: Node3D, sphere_name: String, centre: Vector3, radius: float, zone: String) -> void:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 1.6
	mesh.radial_segments = 16
	mesh.rings = 8
	var sphere: MeshInstance3D = MeshInstance3D.new()
	sphere.mesh = mesh
	sphere.material_override = _material(zone)
	_add(parent, sphere, sphere_name)
	sphere.position = centre


## Invisible wall at the waterline so nobody wades into the sea.
func _add_sea_wall() -> void:
	var body: StaticBody3D = _add(_root, StaticBody3D.new(), "SeaWall") as StaticBody3D
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(122, 6, 1)
	shape.shape = box
	_add(body, shape, "Shape")
	body.position = Vector3(0, BEACH_Y + 2.0, SEA_Z - 1.0)


func _cylinder(node_name: String, base: Vector3, radius: float, height: float, zone: String) -> void:
	var cylinder: CSGCylinder3D = _add(_level, CSGCylinder3D.new(), node_name) as CSGCylinder3D
	cylinder.radius = radius
	cylinder.height = height
	cylinder.sides = 16
	cylinder.position = base + Vector3(0, height * 0.5, 0)
	cylinder.material = _material(zone)


func _new_surface() -> SurfaceTool:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


## Adds a vertical quad facing `normal`, `size` (width along `along`, height up), to `tool`.
func _quad(tool: SurfaceTool, centre: Vector3, along: Vector3, normal: Vector3, size: Vector2) -> void:
	var right: Vector3 = along * size.x * 0.5
	var up: Vector3 = Vector3.UP * size.y * 0.5
	var corners: Array[Vector3] = [centre - right - up, centre + right - up, centre + right + up, centre - right + up]
	var uvs: Array[Vector2] = [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	# Wind so the face points along `normal`.
	var order: Array[int] = [0, 1, 2, 0, 2, 3]
	if along.cross(Vector3.UP).dot(normal) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i: int in order:
		tool.set_normal(normal)
		tool.set_uv(uvs[i])
		tool.add_vertex(corners[i])


func _commit(parent: Node3D, mesh_name: String, tool: SurfaceTool, zone: String) -> void:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = tool.commit()
	instance.material_override = _material(zone)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(parent, instance, mesh_name)


## Sunny day: the Poly Haven sky panorama lights the scene, plus a shadow-casting sun.
func _add_environment() -> void:
	var sky_material: PanoramaSkyMaterial = PanoramaSkyMaterial.new()
	sky_material.panorama = load(SKY) as Texture2D
	var sky: Sky = Sky.new()
	sky.sky_material = sky_material
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 1.0
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 6.0
	var world: WorldEnvironment = _add(_root, WorldEnvironment.new(), "WorldEnvironment") as WorldEnvironment
	world.environment = environment
	var sun: DirectionalLight3D = _add(_root, DirectionalLight3D.new(), "Sun") as DirectionalLight3D
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0


func _navmesh_bounds() -> AABB:
	# Up to just above the church terrace: house tops (6 m+) stay out of the navmesh.
	return AABB(Vector3(-61, BEACH_Y - 1.5, -51), Vector3(122, TERRACE_Y + 2.5 - (BEACH_Y - 1.5), SEA_Z + 52))


func _probes() -> Dictionary[String, Array]:
	return {
		"plaza": [Vector3(0, 3, 7), PLAZA_RAISE],
		"north street": [Vector3(0, 3, -20), 0.0],
		"church ramp middle": [Vector3(0, 5, -27.75), TERRACE_Y * 0.5],
		"church terrace": [Vector3(-10, 6, -36.5), TERRACE_Y],
		"grove": [Vector3(-50, 3, -24), 0.0],
		"open house inside": [Vector3(17.5, 2.5, 6.5), 0.0],
		"beach": [Vector3(10, 2, 32), BEACH_Y],
		"beach ramp middle": [Vector3(0, 2, 24), -1.0],
	}
