extends "res://game/levels/level_builder.gd"
## Generates garage.tscn: a three-deck concrete parking garage at night, inside a walled lot.
##   "$GODOT" --headless --path . --script res://game/levels/garage/build_garage.gd
##
## Layout (metres, +x east, -z north):
##   Lot x[-36,36] z[-28,28] at y 0, closed by 5 m walls. Garage footprint x[-24,24] z[-16,16]:
##   ground deck (open on every side), deck 1 at y 3.5, roof deck at y 7 (open sky).
##   Ramp A: ground -> deck 1 along the north lane (x 4 -> 20). Ramp B: deck 1 -> roof along the
##   south lane (x -4 -> -20), walled on both sides so they are only entered from the low end.
##   Parapets on the upper decks, with two gaps you can drop through
##   (deck 1 north, roof east); bots use drop links there.

const OUTPUT_PATH: String = "res://game/levels/garage/garage.tscn"
const MUSIC: String = "res://assets/audio/music/placeholder_garage_ambience.wav"

const LOT_MIN: Vector2 = Vector2(-36, -28)
const LOT_MAX: Vector2 = Vector2(36, 28)
const LOT_WALL_HEIGHT: float = 5.0
const GARAGE_MIN: Vector2 = Vector2(-24, -16)
const GARAGE_MAX: Vector2 = Vector2(24, 16)
const DECK_HEIGHTS: Array[float] = [3.5, 7.0]
const SLAB: float = 0.3
const RAMP_WIDTH: float = 5.0
const PILLAR_SIZE: float = 0.6
const PILLAR_XS: Array[float] = [-16.0, -8.0, 0.0, 8.0, 16.0]
const PILLAR_ZS: Array[float] = [-6.0, 6.0]
## Side walls along each ramp, so you (and bots) can only get on at the low end. They rise
## PARAPET_HEIGHT above the upper deck, which also rails off the slab opening.
const RAMP_WALL_THICKNESS: float = 0.2
const PARAPET_HEIGHT: float = 1.1
const PARAPET_THICKNESS: float = 0.25
const LAMP_RANGE: float = 11.0
const LAMP_ENERGY: float = 1.6
const LAMP_COLOUR: Color = Color(1.0, 0.72, 0.42)

const ZONE_COLOURS: Dictionary[String, Color] = {
	"asphalt": Color(0.24, 0.24, 0.26),
	"lot_wall": Color(0.4, 0.4, 0.42),
	"concrete": Color(0.58, 0.58, 0.56),
	"ramp": Color(0.5, 0.5, 0.48),
	"pillar": Color(0.82, 0.7, 0.26),
	"parapet": Color(0.66, 0.66, 0.63),
}


func _output_path() -> String:
	return OUTPUT_PATH


func _root_name() -> String:
	return "Garage"


func _zone_colours() -> Dictionary[String, Color]:
	return ZONE_COLOURS


func _music_path() -> String:
	return MUSIC


func _build_geometry() -> void:
	_box("Ground", Vector3(LOT_MIN.x, -1, LOT_MIN.y), Vector3(LOT_MAX.x, 0, LOT_MAX.y), "asphalt")
	var t: float = 1.0
	_box("LotWallNorth", Vector3(LOT_MIN.x, 0, LOT_MIN.y), Vector3(LOT_MAX.x, LOT_WALL_HEIGHT, LOT_MIN.y + t), "lot_wall")
	_box("LotWallSouth", Vector3(LOT_MIN.x, 0, LOT_MAX.y - t), Vector3(LOT_MAX.x, LOT_WALL_HEIGHT, LOT_MAX.y), "lot_wall")
	_box("LotWallWest", Vector3(LOT_MIN.x, 0, LOT_MIN.y), Vector3(LOT_MIN.x + t, LOT_WALL_HEIGHT, LOT_MAX.y), "lot_wall")
	_box("LotWallEast", Vector3(LOT_MAX.x - t, 0, LOT_MIN.y), Vector3(LOT_MAX.x, LOT_WALL_HEIGHT, LOT_MAX.y), "lot_wall")

	for i: int in DECK_HEIGHTS.size():
		var top: float = DECK_HEIGHTS[i]
		_box("Deck%d" % (i + 1), Vector3(GARAGE_MIN.x, top - SLAB, GARAGE_MIN.y),
				Vector3(GARAGE_MAX.x, top, GARAGE_MAX.y), "concrete")
	# Openings in the slabs where the ramps pass through (only cuts the slab's own height).
	var lane_a: Vector2 = Vector2(-15.5, -15.5 + RAMP_WIDTH)
	var lane_b: Vector2 = Vector2(15.5 - RAMP_WIDTH, 15.5)
	_carve("RampAOpening", Vector3(4, DECK_HEIGHTS[0] - SLAB - 0.05, lane_a.x),
			Vector3(20, DECK_HEIGHTS[0] + 0.05, lane_a.y), "concrete")
	_carve("RampBOpening", Vector3(-20, DECK_HEIGHTS[1] - SLAB - 0.05, lane_b.x),
			Vector3(-4, DECK_HEIGHTS[1] + 0.05, lane_b.y), "concrete")
	var lane_a_mid: float = (lane_a.x + lane_a.y) * 0.5
	var lane_b_mid: float = (lane_b.x + lane_b.y) * 0.5
	_ramp("RampA", Vector3(4, 0, lane_a_mid), Vector3(20, DECK_HEIGHTS[0], lane_a_mid), RAMP_WIDTH, "ramp")
	_ramp("RampB", Vector3(-4, DECK_HEIGHTS[0], lane_b_mid), Vector3(-20, DECK_HEIGHTS[1], lane_b_mid),
			RAMP_WIDTH, "ramp")
	_ramp_walls("RampA", Vector2(4, 20), lane_a, 0.0, DECK_HEIGHTS[0])
	_ramp_walls("RampB", Vector2(-20, -4), lane_b, DECK_HEIGHTS[0], DECK_HEIGHTS[1])
	# Rails across the slab openings at the ramps' low ends (upper deck side).
	var w: float = RAMP_WALL_THICKNESS
	_box("RampARail", Vector3(4 - w, DECK_HEIGHTS[0], lane_a.x - w),
			Vector3(4, DECK_HEIGHTS[0] + PARAPET_HEIGHT, lane_a.y + w), "parapet")
	_box("RampBRail", Vector3(-4, DECK_HEIGHTS[1], lane_b.x - w),
			Vector3(-4 + w, DECK_HEIGHTS[1] + PARAPET_HEIGHT, lane_b.y + w), "parapet")

	var half: float = PILLAR_SIZE * 0.5
	for x: float in PILLAR_XS:
		for z: float in PILLAR_ZS:
			_box("Pillar%d_%d" % [x, z], Vector3(x - half, -0.1, z - half),
					Vector3(x + half, DECK_HEIGHTS[1] - SLAB, z + half), "pillar")

	# Parapets: deck 1 has a drop gap on the north edge (x -12..-8); the roof on the east (z -2..2).
	var full_x: Array[Vector2] = [Vector2(GARAGE_MIN.x, GARAGE_MAX.x)]
	var full_z: Array[Vector2] = [Vector2(GARAGE_MIN.y, GARAGE_MAX.y)]
	var d1: float = DECK_HEIGHTS[0]
	var d2: float = DECK_HEIGHTS[1]
	var p: float = PARAPET_THICKNESS
	_rail_x("Deck1North", d1, GARAGE_MIN.y, [Vector2(GARAGE_MIN.x, -12), Vector2(-8, GARAGE_MAX.x)],
			"parapet", PARAPET_HEIGHT, p)
	_rail_x("Deck1South", d1, GARAGE_MAX.y - p, full_x, "parapet", PARAPET_HEIGHT, p)
	_rail_z("Deck1West", d1, GARAGE_MIN.x, full_z, "parapet", PARAPET_HEIGHT, p)
	_rail_z("Deck1East", d1, GARAGE_MAX.x - p, full_z, "parapet", PARAPET_HEIGHT, p)
	_rail_x("RoofNorth", d2, GARAGE_MIN.y, full_x, "parapet", PARAPET_HEIGHT, p)
	_rail_x("RoofSouth", d2, GARAGE_MAX.y - p, full_x, "parapet", PARAPET_HEIGHT, p)
	_rail_z("RoofWest", d2, GARAGE_MIN.x, full_z, "parapet", PARAPET_HEIGHT, p)
	_rail_z("RoofEast", d2, GARAGE_MAX.x - p, [Vector2(GARAGE_MIN.y, -2), Vector2(2, GARAGE_MAX.y)],
			"parapet", PARAPET_HEIGHT, p)


## Walls on both long sides of a ramp lane (z span `lane`) along x span `run`, from the lower
## floor up to PARAPET_HEIGHT above the upper one.
func _ramp_walls(prefix: String, run: Vector2, lane: Vector2, bottom: float, top: float) -> void:
	var w: float = RAMP_WALL_THICKNESS
	var height: float = top + PARAPET_HEIGHT
	_box(prefix + "WallNorth", Vector3(run.x, bottom, lane.x - w), Vector3(run.y, height, lane.x), "parapet")
	_box(prefix + "WallSouth", Vector3(run.x, bottom, lane.y), Vector3(run.y, height, lane.y + w), "parapet")


func _add_links(region: NavigationRegion3D) -> void:
	var links: Node3D = _add(region, Node3D.new(), "DropLinks") as Node3D
	_link(links, "Deck1NorthDrop", Vector3(-10, DECK_HEIGHTS[0], -15.2), Vector3(-10, 0, -18))
	_link(links, "RoofEastDrop", Vector3(23.2, DECK_HEIGHTS[1], 0), Vector3(26.5, 0, 0))


func _add_markers() -> Marker3D:
	var d1: float = DECK_HEIGHTS[0]
	var d2: float = DECK_HEIGHTS[1]
	var points: Dictionary[String, Vector3] = {
		"LotNorthWest": Vector3(-32, 0, -24), "LotNorthEast": Vector3(32, 0, -24),
		"LotSouthWest": Vector3(-32, 0, 24), "LotSouthEast": Vector3(32, 0, 24),
		"Deck1West": Vector3(-21, d1, -12), "Deck1East": Vector3(21, d1, 12),
		"Deck1Middle": Vector3(-12, d1, 0), "RoofNorthWest": Vector3(-21, d2, -13),
		"RoofNorthEast": Vector3(21, d2, -13), "RoofSouthEast": Vector3(21, d2, 13),
	}
	return _add_spawn_markers(Vector3(4, 0, 2), points)


## Sodium lamps under each deck, plus a faint glowing fitting at each lamp.
func _add_decor() -> void:
	var glow: StandardMaterial3D = _glow_material(Color(1.0, 0.85, 0.6))
	var lamps: Node3D = _add(_root, Node3D.new(), "Lamps") as Node3D
	var spots: Array[Vector2] = [Vector2(-12, 0), Vector2(12, 0)]
	var index: int = 0
	for deck: int in DECK_HEIGHTS.size():
		var ceiling: float = DECK_HEIGHTS[deck] - SLAB
		for spot: Vector2 in spots:
			var lamp: OmniLight3D = _add(lamps, OmniLight3D.new(), "Lamp%d" % index) as OmniLight3D
			lamp.position = Vector3(spot.x, ceiling - 0.4, spot.y)
			lamp.omni_range = LAMP_RANGE
			lamp.light_energy = LAMP_ENERGY
			lamp.light_color = LAMP_COLOUR
			_plane("Fitting%d" % index, Vector3(spot.x, ceiling - SURFACE_LIFT, spot.y), Vector2(1.6, 0.3), glow,
					true, lamps)
			index += 1


## Night: dark blue sky and fog, dim cool ambient, a weak moon with shadows.
func _add_environment() -> void:
	_add_sky_environment(Color(0.55, 0.6, 0.75), 0.45, Color(0.02, 0.03, 0.07), Color(0.1, 0.11, 0.17),
			0.35, Color(0.7, 0.78, 1.0), Color(0.06, 0.07, 0.11), 0.018)


func _navmesh_bounds() -> AABB:
	return AABB(Vector3(LOT_MIN.x - 1, -1, LOT_MIN.y - 1),
			Vector3(LOT_MAX.x - LOT_MIN.x + 2, DECK_HEIGHTS[1] + 3, LOT_MAX.y - LOT_MIN.y + 2))


func _probes() -> Dictionary[String, Array]:
	return {
		"ground deck": [Vector3(4, 2, 2), 0.0],
		"deck 1": [Vector3(0, 5, 0), DECK_HEIGHTS[0]],
		"roof": [Vector3(0, 9, 0), DECK_HEIGHTS[1]],
		"ramp A middle": [Vector3(12, 3.0, -13), DECK_HEIGHTS[0] * 0.5],
		"ramp B middle": [Vector3(-12, 6.5, 13), (DECK_HEIGHTS[0] + DECK_HEIGHTS[1]) * 0.5],
		"lot corner": [Vector3(30, 2, 20), 0.0],
	}
