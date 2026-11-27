extends GutTest
## Every map in the catalog: its scene exists and has the gameplay nodes, enough spawn points, and
## a baked navmesh on which every Nextbot spawn can walk (or drop) to the player spawn.

const CATALOG: String = "res://game/levels/map_catalog.tres"
const MIN_SPAWNS: int = 8
const REACH_TOLERANCE: float = 1.0
const MAP_SYNC_TIMEOUT: float = 5.0
const REQUIRED_NODES: Array[String] = ["Player", "PlayerSpawn", "NextbotSpawns", "NextbotDirector",
		"DeathSequence", "PauseMenu", "GameOverMenu", "ScreenEffects", "LevelMusic", "Navigation"]

var catalog: MapCatalog


func before_all() -> void:
	catalog = load(CATALOG) as MapCatalog


func test_catalog_entries_are_complete_and_unique() -> void:
	assert_gte(catalog.maps.size(), 3)
	var ids: Array[StringName] = []
	for map: MapInfo in catalog.maps:
		assert_false(map.id in ids, "unique id %s" % map.id)
		ids.append(map.id)
		assert_false(map.title.is_empty(), "%s has a title" % map.id)
		assert_false(map.tagline.is_empty(), "%s has a tagline" % map.id)
		assert_not_null(map.preview, "%s has a preview" % map.id)
		assert_true(ResourceLoader.exists(map.scene), "%s scene exists" % map.id)
	assert_eq(catalog.find(&"backrooms").title, "Backrooms")
	assert_null(catalog.find(&"nope"))


func test_every_map_is_playable() -> void:
	for map: MapInfo in catalog.maps:
		var level: Node3D = (load(map.scene) as PackedScene).instantiate() as Node3D
		for node_name: String in REQUIRED_NODES:
			assert_not_null(level.get_node_or_null(node_name), "%s has %s" % [map.id, node_name])
		level.get_node("NextbotDirector").free()
		add_child(level)
		var spawns: Array[Node] = level.get_node("NextbotSpawns").get_children()
		assert_gte(spawns.size(), MIN_SPAWNS, "%s spawn count" % map.id)
		var target: Vector3 = (level.get_node("PlayerSpawn") as Marker3D).global_position
		var nav_map: RID = level.get_world_3d().navigation_map
		var first: Vector3 = (spawns[0] as Marker3D).global_position
		await wait_until(func() -> bool:
				return not NavigationServer3D.map_get_path(nav_map, first, target, true).is_empty(),
				MAP_SYNC_TIMEOUT, "%s navigation sync" % map.id)
		for marker: Node in spawns:
			var from: Vector3 = (marker as Marker3D).global_position
			var path: PackedVector3Array = NavigationServer3D.map_get_path(nav_map, from, target, true)
			assert_true(_reaches(path, target), "%s: %s reaches the player spawn" % [map.id, marker.name])
		level.free()
		await wait_physics_frames(2)


func _reaches(path: PackedVector3Array, target: Vector3) -> bool:
	if path.is_empty():
		return false
	var end: Vector3 = path[path.size() - 1]
	return Vector2(end.x, end.z).distance_to(Vector2(target.x, target.z)) <= REACH_TOLERANCE \
			and absf(end.y - target.y) <= REACH_TOLERANCE
