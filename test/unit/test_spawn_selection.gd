extends GutTest
## NextbotDirector.select_spawn_points: never visible, never near when a far hidden point exists.

const PLAYER_POSITION: Vector3 = Vector3.ZERO
const MIN_DISTANCE: float = 25.0
const NEAR_HIDDEN: Vector3 = Vector3(10, 0, 0)
const FAR_VISIBLE: Vector3 = Vector3(40, 0, 0)
const FAR_HIDDEN_A: Vector3 = Vector3(0, 0, 30)
const FAR_HIDDEN_B: Vector3 = Vector3(-35, 0, 0)

var rng: RandomNumberGenerator


func before_each() -> void:
	rng = RandomNumberGenerator.new()
	rng.seed = 1234


func _visible_only(points: Array[Vector3]) -> Callable:
	return func(point: Vector3) -> bool: return points.has(point)


func _select(candidates: Array[Vector3], visible: Array[Vector3], count: int) -> Array[Vector3]:
	return NextbotDirector.select_spawn_points(candidates, PLAYER_POSITION, MIN_DISTANCE,
			_visible_only(visible), count, rng)


func test_rejects_visible_and_near_points() -> void:
	var candidates: Array[Vector3] = [NEAR_HIDDEN, FAR_VISIBLE, FAR_HIDDEN_A]
	var picked: Array[Vector3] = _select(candidates, [FAR_VISIBLE], 1)
	assert_eq(picked, [FAR_HIDDEN_A] as Array[Vector3])


func test_returns_count_points_from_valid_pool() -> void:
	var candidates: Array[Vector3] = [NEAR_HIDDEN, FAR_VISIBLE, FAR_HIDDEN_A, FAR_HIDDEN_B]
	var picked: Array[Vector3] = _select(candidates, [FAR_VISIBLE], 3)
	assert_eq(picked.size(), 3)
	for point: Vector3 in picked:
		assert_true(point == FAR_HIDDEN_A or point == FAR_HIDDEN_B, "picked %s" % point)


func test_uses_every_valid_point_before_sharing() -> void:
	var candidates: Array[Vector3] = [FAR_HIDDEN_A, FAR_HIDDEN_B]
	var picked: Array[Vector3] = _select(candidates, [], 2)
	assert_true(picked.has(FAR_HIDDEN_A) and picked.has(FAR_HIDDEN_B))


func test_falls_back_to_farthest_hidden_when_none_far() -> void:
	var near_far_hidden: Vector3 = Vector3(20, 0, 0)
	var candidates: Array[Vector3] = [NEAR_HIDDEN, near_far_hidden, FAR_VISIBLE]
	var picked: Array[Vector3] = _select(candidates, [FAR_VISIBLE], 2)
	assert_eq(picked, [near_far_hidden, near_far_hidden] as Array[Vector3])


func test_all_visible_falls_back_to_farthest() -> void:
	var candidates: Array[Vector3] = [NEAR_HIDDEN, FAR_VISIBLE]
	var picked: Array[Vector3] = _select(candidates, candidates, 1)
	assert_eq(picked, [FAR_VISIBLE] as Array[Vector3])


func test_empty_candidates() -> void:
	assert_eq(_select([], [], 3).size(), 0)


func test_is_valid_spawn_point() -> void:
	var visible: Callable = _visible_only([FAR_VISIBLE])
	assert_true(NextbotDirector.is_valid_spawn_point(FAR_HIDDEN_A, PLAYER_POSITION, MIN_DISTANCE, visible))
	assert_false(NextbotDirector.is_valid_spawn_point(FAR_VISIBLE, PLAYER_POSITION, MIN_DISTANCE, visible))
	assert_false(NextbotDirector.is_valid_spawn_point(NEAR_HIDDEN, PLAYER_POSITION, MIN_DISTANCE, visible))
