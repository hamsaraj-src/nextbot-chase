class_name NextbotDirector
extends Node3D
## Spawns the pack out of the player's view and far away, and teleports stuck bots.

const NAVIGATION_LAYERS: int = 1

@export var tuning: DirectorTuning
@export var nextbot_scene: PackedScene
## Bot looks/stats, assigned round-robin across the pack.
@export var bots: Array[NextbotData] = []
@export var player: Player
## Parent of the NextbotSpawn Marker3D nodes.
@export var spawn_points_root: Node3D

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	Events.player_respawned.connect(_on_player_respawned)
	# Let CSG collision and the navigation map settle before checking visibility and paths.
	await get_tree().physics_frame
	await get_tree().physics_frame
	spawn_pack()


func spawn_pack() -> void:
	var points: Array[Vector3] = select_spawn_points(_spawn_candidates(), player.global_position,
			tuning.min_spawn_distance, is_visible_to_player, tuning.pack_size, _rng)
	var uses: Dictionary[Vector3, int] = {}
	for i: int in points.size():
		var point: Vector3 = points[i]
		var shared_index: int = uses.get(point, 0)
		uses[point] = shared_index + 1
		var bot: Nextbot = nextbot_scene.instantiate() as Nextbot
		bot.data = bots[i % bots.size()]
		bot.target = player
		bot.position = to_local(point + Vector3.RIGHT * tuning.clump_spacing * shared_index)
		add_child(bot)
		bot.unstuck_requested.connect(_on_bot_unstuck_requested, CONNECT_DEFERRED)
		Events.nextbot_spawned.emit(bot)


## A random navmesh point out of the player's view and far enough away; falls back to markers.
func find_teleport_point() -> Vector3:
	var map: RID = player.get_world_3d().navigation_map
	for _attempt: int in tuning.teleport_attempts:
		var point: Vector3 = NavigationServer3D.map_get_random_point(map, NAVIGATION_LAYERS, false)
		if is_valid_spawn_point(point, player.global_position, tuning.min_spawn_distance, is_visible_to_player):
			return point
	return select_spawn_points(_spawn_candidates(), player.global_position,
			tuning.min_spawn_distance, is_visible_to_player, 1, _rng)[0]


## Visible if any probe height above the point is inside the camera frustum with no wall between.
func is_visible_to_player(point: Vector3) -> bool:
	var camera: Camera3D = player.get_camera()
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	for height: float in tuning.visibility_probe_heights:
		var probe: Vector3 = point + Vector3.UP * height
		if not camera.is_position_in_frustum(probe):
			continue
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				camera.global_position, probe, PhysicsLayers.WORLD)
		if space.intersect_ray(query).is_empty():
			return true
	return false


static func is_valid_spawn_point(point: Vector3, player_position: Vector3, min_distance: float,
		visibility_check: Callable) -> bool:
	return point.distance_to(player_position) >= min_distance and not visibility_check.call(point)


## Picks `count` points: hidden and far first (shuffled); if there are fewer than `count`,
## bots share points (packs travel in clumps). With no valid point, the farthest hidden
## candidate is used, then the farthest of all.
static func select_spawn_points(candidates: Array[Vector3], player_position: Vector3,
		min_distance: float, visibility_check: Callable, count: int,
		rng: RandomNumberGenerator) -> Array[Vector3]:
	var result: Array[Vector3] = []
	if candidates.is_empty() or count <= 0:
		return result

	var valid: Array[Vector3] = []
	var hidden_near: Array[Vector3] = []
	for point: Vector3 in candidates:
		if visibility_check.call(point):
			continue
		if point.distance_to(player_position) >= min_distance:
			valid.append(point)
		else:
			hidden_near.append(point)

	var pool: Array[Vector3] = valid
	if pool.is_empty():
		pool = hidden_near if not hidden_near.is_empty() else candidates.duplicate()
		var by_distance_desc: Callable = func(a: Vector3, b: Vector3) -> bool:
			return a.distance_to(player_position) > b.distance_to(player_position)
		pool.sort_custom(by_distance_desc)
		pool = [pool[0]]
	else:
		_shuffle(pool, rng)

	for i: int in count:
		result.append(pool[i % pool.size()])
	return result


static func _shuffle(points: Array[Vector3], rng: RandomNumberGenerator) -> void:
	for i: int in range(points.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: Vector3 = points[i]
		points[i] = points[j]
		points[j] = swap


func _spawn_candidates() -> Array[Vector3]:
	var candidates: Array[Vector3] = []
	for child: Node in spawn_points_root.get_children():
		var marker: Marker3D = child as Marker3D
		if marker:
			candidates.append(marker.global_position)
	return candidates


## Bots crowd the body after a catch; never let them sit on the respawn point.
func _on_player_respawned(_player: Node3D) -> void:
	for bot: Nextbot in bots_within(_bots(), player.global_position, tuning.respawn_clear_radius):
		bot.teleport_to(find_teleport_point())


static func bots_within(candidates: Array[Nextbot], center: Vector3, radius: float) -> Array[Nextbot]:
	var close: Array[Nextbot] = []
	for bot: Nextbot in candidates:
		if bot.global_position.distance_to(center) < radius:
			close.append(bot)
	return close


func _bots() -> Array[Nextbot]:
	var result: Array[Nextbot] = []
	for child: Node in get_children():
		var bot: Nextbot = child as Nextbot
		if bot:
			result.append(bot)
	return result


func _on_bot_unstuck_requested(bot: Nextbot) -> void:
	bot.teleport_to(find_teleport_point())
