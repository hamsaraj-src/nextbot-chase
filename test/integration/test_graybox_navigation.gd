extends GutTest
## The baked graybox navmesh connects every zone, and balcony drops go through the links.

const GRAYBOX: String = "res://game/levels/graybox/graybox.tscn"
## Navmesh sits a little above the floor, so allow some slack on path end points.
const REACH_TOLERANCE: float = 1.0
## A path step that drops at least this much is a NavigationLink3D drop.
const DROP_HEIGHT: float = 3.0
## Seconds to wait for the navigation map to sync.
const MAP_SYNC_TIMEOUT: float = 5.0

var level: Node3D
var map: RID


func before_all() -> void:
	level = (load(GRAYBOX) as PackedScene).instantiate() as Node3D
	add_child(level)
	# The director is not under test; keep it from spawning bots.
	level.get_node("NextbotDirector").queue_free()
	map = level.get_world_3d().navigation_map
	# Navigation maps sync asynchronously; wait until the baked region answers queries.
	await wait_until(func() -> bool: return not _path(Vector3.ZERO, Vector3(30, 0, 0)).is_empty(),
			MAP_SYNC_TIMEOUT, "navigation map sync")


func after_all() -> void:
	level.free()


func _path(from: Vector3, to: Vector3) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(map, from, to, true)


func _length(path: PackedVector3Array) -> float:
	var total: float = 0.0
	for i: int in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	return total


func _has_drop(path: PackedVector3Array) -> bool:
	for i: int in range(1, path.size()):
		if path[i - 1].y - path[i].y >= DROP_HEIGHT:
			return true
	return false


func _reaches(path: PackedVector3Array, target: Vector3) -> bool:
	if path.is_empty():
		return false
	var end: Vector3 = path[path.size() - 1]
	return Vector2(end.x, end.z).distance_to(Vector2(target.x, target.z)) <= REACH_TOLERANCE \
			and absf(end.y - target.y) <= REACH_TOLERANCE


func test_every_nextbot_spawn_reaches_the_player_spawn() -> void:
	var player_spawn: Vector3 = (level.get_node("PlayerSpawn") as Marker3D).global_position
	var spawns: Node = level.get_node("NextbotSpawns")
	assert_eq(spawns.get_child_count(), 11)
	for marker: Node in spawns.get_children():
		var from: Vector3 = (marker as Marker3D).global_position
		assert_true(_reaches(_path(from, player_spawn), player_spawn), "%s → PlayerSpawn" % marker.name)


func test_upper_floors_reachable_by_walking() -> void:
	var courtyard: Vector3 = Vector3(0, 0, 0)
	var targets: Dictionary[String, Vector3] = {
		"stair landing (y 4)": Vector3(12, 4, -3.5),
		"balcony 1 west (y 4)": Vector3(-8.5, 4, 8.5),
		"balcony 2 north (y 8)": Vector3(0, 8, -8.5),
		"balcony 2 south (y 8)": Vector3(0, 8, 8.5),
	}
	for label: String in targets:
		assert_true(_reaches(_path(courtyard, targets[label]), targets[label]), label)


func test_doorways_reachable() -> void:
	var corridor: Vector3 = Vector3(20, 0, 0)
	var rooms: Dictionary[String, Vector3] = {
		"room A": Vector3(30, 0, -7), "room B": Vector3(40, 0, 7), "passage": Vector3(20, 0, 11.75),
	}
	for label: String in rooms:
		assert_true(_reaches(_path(corridor, rooms[label]), rooms[label]), label)


func test_balcony_to_courtyard_uses_drop_links() -> void:
	var courtyard: Vector3 = Vector3(0, 0, 0)
	for from: Vector3 in [Vector3(0, 8, -8.5), Vector3(0, 4, -8.5), Vector3(-5, 4, 8.5)]:
		var path: PackedVector3Array = _path(from, courtyard)
		assert_true(_reaches(path, courtyard), "%s reaches the courtyard" % from)
		assert_true(_has_drop(path), "%s drops instead of walking round (%.0f m)" % [from, _length(path)])


func test_new_areas_reachable_from_courtyard() -> void:
	var courtyard: Vector3 = Vector3(0, 0, 0)
	var targets: Dictionary[String, Vector3] = {
		"maze far corner": Vector3(-45, 0, -20), "maze middle": Vector3(-27, 0, -2),
		"maze south": Vector3(-39, 0, 10), "north hall": Vector3(10, 0, -15.75),
		"room C": Vector3(4, 0, -20.5), "room D": Vector3(18, 0, -20.5),
	}
	for label: String in targets:
		assert_true(_reaches(_path(courtyard, targets[label]), targets[label]), label)


func test_every_maze_cell_reachable() -> void:
	var start: Vector3 = Vector3(-27, 0, -2)
	for i: int in 6:
		for j: int in 6:
			var cell: Vector3 = Vector3(-45 + 6 * i, 0, -20 + 6 * j)
			assert_true(_reaches(_path(start, cell), cell), "maze cell %d,%d" % [i, j])


func test_atrium_west_gate_is_the_short_way_into_the_maze() -> void:
	var path: PackedVector3Array = _path(Vector3(-5, 0, 0), Vector3(-15, 0, 0))
	assert_true(_reaches(path, Vector3(-15, 0, 0)))
	assert_lt(_length(path), 15.0)


func test_north_hall_reaches_room_a_second_door() -> void:
	var path: PackedVector3Array = _path(Vector3(25, 0, -15.75), Vector3(30, 0, -7))
	assert_true(_reaches(path, Vector3(30, 0, -7)))
	assert_lt(_length(path), 15.0, "through the new north door, not round the corridor")


func test_loop_passage_connects_back_to_atrium() -> void:
	var path: PackedVector3Array = _path(Vector3(47.5, 0, 11.75), Vector3(3.5, 0, 8))
	assert_true(_reaches(path, Vector3(3.5, 0, 8)))
	assert_lt(_length(path), 55.0, "goes through the passage, not back round the corridor")


func test_courtyard_ramp_climbs_to_balcony_1() -> void:
	var target: Vector3 = Vector3(8.5, 4, 0)
	var path: PackedVector3Array = _path(Vector3(0, 0, 0), target)
	assert_true(_reaches(path, target))
	assert_lt(_length(path), 32.0, "up the courtyard ramp (~28 m), not round by the stairwell (~45 m)")


func test_rooms_loop_instead_of_dead_ending() -> void:
	var b_to_passage: PackedVector3Array = _path(Vector3(40, 0, 7), Vector3(40, 0, 11.75))
	assert_true(_reaches(b_to_passage, Vector3(40, 0, 11.75)))
	assert_lt(_length(b_to_passage), 8.0, "Room B's south door")
	var c_to_d: PackedVector3Array = _path(Vector3(4, 0, -20.5), Vector3(18, 0, -20.5))
	assert_true(_reaches(c_to_d, Vector3(18, 0, -20.5)))
	assert_lt(_length(c_to_d), 18.0, "through the link, not back out to the hall")
