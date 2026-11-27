extends GutTest
## BodyRig pose maths: run cycle, swing size, air pose, opposite limbs, landing dip, look sway.

const DELTA: float = 1.0 / 60.0

var t: BodyTuning


func before_each() -> void:
	t = BodyTuning.new()


func test_tuning_file_loads() -> void:
	assert_not_null(load("res://game/player/body_tuning.tres") as BodyTuning)


func test_cycle_rate_follows_speed_and_caps() -> void:
	assert_eq(BodyRig.cycle_rate(0.0, t), 0.0)
	assert_almost_eq(BodyRig.cycle_rate(t.stride_length, t), 1.0, 0.0001)
	assert_eq(BodyRig.cycle_rate(1000.0, t), t.max_cycle_rate)


func test_swing_scales_up_to_full_speed() -> void:
	assert_eq(BodyRig.swing_target(0.0, t), 0.0)
	assert_almost_eq(BodyRig.swing_target(t.full_swing_speed * 0.5, t), 0.5, 0.0001)
	assert_eq(BodyRig.swing_target(t.full_swing_speed * 3.0, t), 1.0)


func test_air_pose_off_on_floor_half_rising_full_falling() -> void:
	assert_eq(BodyRig.air_target(true, -20.0, t), 0.0)
	assert_almost_eq(BodyRig.air_target(false, 5.0, t), 0.5, 0.0001)
	assert_eq(BodyRig.air_target(false, -t.full_air_fall_speed, t), 1.0)


func test_arms_pump_opposite_each_other() -> void:
	var phase: float = PI * 0.5
	var right: Vector2 = BodyRig.arm_angles(phase, 1.0, 0.0, BodyRig.RIGHT, t)
	var left: Vector2 = BodyRig.arm_angles(phase, 1.0, 0.0, BodyRig.LEFT, t)
	assert_almost_eq(right.x, t.shoulder_pitch + t.arm_swing, 0.0001)
	assert_almost_eq(left.x, t.shoulder_pitch - t.arm_swing, 0.0001)


func test_arms_at_rest_when_standing() -> void:
	var rest: Vector2 = BodyRig.arm_angles(1.3, 0.0, 0.0, BodyRig.RIGHT, t)
	assert_almost_eq(rest, Vector2(t.shoulder_pitch, t.elbow_bend), Vector2.ONE * 0.0001)


func test_arms_reach_forward_in_air() -> void:
	var air: Vector2 = BodyRig.arm_angles(0.0, 0.0, 1.0, BodyRig.RIGHT, t)
	assert_gt(air.x, t.shoulder_pitch)
	assert_lt(air.y, t.elbow_bend)


func test_leg_swings_opposite_to_same_side_arm() -> void:
	var phase: float = PI * 0.5
	var arm: Vector2 = BodyRig.arm_angles(phase, 1.0, 0.0, BodyRig.RIGHT, t)
	var leg: Vector2 = BodyRig.leg_angles(phase, 1.0, 0.0, BodyRig.RIGHT, t)
	assert_gt(arm.x, t.shoulder_pitch, "right arm forward")
	assert_lt(leg.x, 0.0, "right leg back")


func test_knee_folds_only_while_leg_swings_forward() -> void:
	# Right leg hip angle is -sin(phase): moving forward when phase is near PI.
	var recovering: Vector2 = BodyRig.leg_angles(PI, 1.0, 0.0, BodyRig.RIGHT, t)
	var pushing: Vector2 = BodyRig.leg_angles(0.0, 1.0, 0.0, BodyRig.RIGHT, t)
	assert_almost_eq(recovering.y, t.knee_bend, 0.0001)
	assert_eq(pushing.y, 0.0)


func test_land_dip_scales_and_caps() -> void:
	assert_eq(BodyRig.land_dip(3.0, t), 0.0, "rising does not dip")
	assert_almost_eq(BodyRig.land_dip(-5.0, t), 5.0 * t.land_dip_per_speed, 0.0001)
	assert_eq(BodyRig.land_dip(-1000.0, t), t.land_dip_max)


func test_look_sway_lags_turn_and_settles() -> void:
	var sway: Vector2 = BodyRig.sway_step(Vector2.ZERO, Vector2(4.0, 0.0), DELTA, t)
	assert_gt(sway.x, 0.0, "turning right swings the arms left (positive yaw)")
	assert_lte(sway.length(), t.look_sway_max)
	for _i: int in 120:
		sway = BodyRig.sway_step(sway, Vector2.ZERO, DELTA, t)
	assert_almost_eq(sway.length(), 0.0, 0.001)


func test_approach_is_frame_rate_independent() -> void:
	var a: float = BodyRig.approach(0.0, 1.0, 5.0, 0.1)
	var b: float = BodyRig.approach(BodyRig.approach(0.0, 1.0, 5.0, 0.05), 1.0, 5.0, 0.05)
	assert_almost_eq(a, b, 0.0001)


func test_crossed_step_at_zero_and_pi() -> void:
	assert_true(BodyRig.crossed_step(PI - 0.1, PI + 0.1), "passing PI")
	assert_true(BodyRig.crossed_step(TAU - 0.1, 0.05), "wrapping past TAU")
	assert_false(BodyRig.crossed_step(0.2, 0.4))
	assert_false(BodyRig.crossed_step(1.0, 1.0), "standing still")


func _rig() -> BodyRig:
	var rig: BodyRig = BodyRig.new()
	rig.tuning = t
	add_child_autofree(rig)
	return rig


func test_running_steps_twice_per_cycle() -> void:
	var rig: BodyRig = _rig()
	watch_signals(rig)
	var speed: float = 8.0
	for _i: int in 120:  # 2 s
		rig.animate(DELTA, speed, true, 0.0, Vector2.ZERO, true)
	var expected: float = 2.0 * BodyRig.cycle_rate(speed, t) * 2.0
	var count: int = get_signal_emit_count(rig, "stepped")
	assert_between(count, int(expected) - 2, int(expected) + 1, "~%.0f steps in 2 s" % expected)


func test_no_steps_standing_or_airborne() -> void:
	var rig: BodyRig = _rig()
	watch_signals(rig)
	for _i: int in 60:
		rig.animate(DELTA, 0.0, true, 0.0, Vector2.ZERO, true)
	for _i: int in 60:
		rig.animate(DELTA, 8.0, false, -2.0, Vector2.ZERO, true)
	assert_signal_not_emitted(rig, "stepped")


func test_landing_reports_fall_speed() -> void:
	var rig: BodyRig = _rig()
	watch_signals(rig)
	rig.animate(DELTA, 0.0, false, -9.0, Vector2.ZERO, true)
	rig.animate(DELTA, 0.0, true, 0.0, Vector2.ZERO, true)
	assert_signal_emitted_with_parameters(rig, "landed", [9.0])
