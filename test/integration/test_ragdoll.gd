extends GutTest
## The ragdoll never falls through the floor, even flung hard into the ground on every map.

const CATALOG: String = "res://game/levels/map_catalog.tres"
const SETTLE_SECONDS: float = 1.5
const FLOOR_TOLERANCE: float = 0.3


func test_hard_fling_stays_above_the_floor_on_every_map() -> void:
	var catalog: MapCatalog = load(CATALOG) as MapCatalog
	for map: MapInfo in catalog.maps:
		var level: Node3D = (load(map.scene) as PackedScene).instantiate() as Node3D
		level.get_node("NextbotDirector").free()
		add_child(level)
		await wait_physics_frames(3)
		var spawn: Transform3D = (level.get_node("PlayerSpawn") as Marker3D).global_transform
		var ragdoll: Ragdoll = (load("res://game/death/ragdoll.gd") as GDScript).new() as Ragdoll
		ragdoll.tuning = load("res://game/death/death_tuning.tres") as DeathTuning
		ragdoll.body_tuning = load("res://game/player/body_tuning.tres") as BodyTuning
		level.add_child(ragdoll)
		ragdoll.setup(spawn, Vector3(4, -25, 0), Vector3(3, 0, 5), 90.0)
		await wait_seconds(SETTLE_SECONDS)
		for part: RigidBody3D in ragdoll.parts():
			assert_gt(part.global_position.y, spawn.origin.y - FLOOR_TOLERANCE, "%s: %s above the floor" % [map.id, part.name])
		level.free()
		await wait_physics_frames(2)
