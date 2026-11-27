extends GutTest
## Player.accelerate_horizontal: ground acceleration and air momentum.

const DELTA: float = 1.0 / 60.0


func test_ground_accelerates_toward_target_speed() -> void:
	var v: Vector3 = Player.accelerate_horizontal(Vector3.ZERO, Vector3.FORWARD, 8.0, 60.0, DELTA, true)
	assert_almost_eq(v.length(), 1.0, 0.0001)
	for _i: int in 60:
		v = Player.accelerate_horizontal(v, Vector3.FORWARD, 8.0, 60.0, DELTA, true)
	assert_almost_eq(v, Vector3.FORWARD * 8.0, Vector3.ONE * 0.0001)


func test_ground_stops_without_input() -> void:
	var v: Vector3 = Vector3.FORWARD * 8.0
	for _i: int in 60:
		v = Player.accelerate_horizontal(v, Vector3.ZERO, 8.0, 60.0, DELTA, true)
	assert_eq(v, Vector3.ZERO)


func test_air_keeps_momentum_without_input() -> void:
	var v: Vector3 = Vector3.FORWARD * 8.0
	v = Player.accelerate_horizontal(v, Vector3.ZERO, 8.0, 42.0, DELTA, false)
	assert_eq(v, Vector3.FORWARD * 8.0)


func test_air_steers_with_input() -> void:
	var v: Vector3 = Vector3.FORWARD * 8.0
	v = Player.accelerate_horizontal(v, Vector3.RIGHT, 8.0, 42.0, DELTA, false)
	assert_gt(v.x, 0.0)
