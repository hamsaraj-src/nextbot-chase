extends GutTest
## NextbotBrain transitions: Spawn→Chase, Chase→Kill on contact, Kill→Chase after the kill
## duration, Chase→Unstuck after no progress, Unstuck→Chase, optional Search, repath cadence.

const TICK: float = 1.0 / 60.0
const FAR_TARGET: Vector3 = Vector3(30, 0, 0)

var data: NextbotData
var brain: NextbotBrain


func before_each() -> void:
	data = NextbotData.new()
	brain = NextbotBrain.new(data)


func _run(seconds: float, position: Vector3 = Vector3.ZERO, wants_to_move: bool = true,
		sees: bool = true) -> void:
	var elapsed: float = 0.0
	while elapsed < seconds - 0.0001:
		brain.update(TICK, position, wants_to_move, sees, FAR_TARGET)
		elapsed += TICK


func _run_moving(seconds: float, speed: float) -> void:
	var elapsed: float = 0.0
	while elapsed < seconds - 0.0001:
		brain.update(TICK, Vector3(speed * elapsed, 0, 0), true, true, FAR_TARGET)
		elapsed += TICK


func test_spawn_goes_to_chase_immediately() -> void:
	assert_eq(brain.state, NextbotBrain.State.SPAWN)
	brain.update(TICK, Vector3.ZERO, true, true, FAR_TARGET)
	assert_eq(brain.state, NextbotBrain.State.CHASE)


func test_contact_in_chase_kills() -> void:
	_run(TICK)
	assert_true(brain.on_contact())
	assert_eq(brain.state, NextbotBrain.State.KILL)


func test_contact_ignored_outside_chase() -> void:
	assert_false(brain.on_contact(), "spawn")
	_run(TICK)
	brain.on_contact()
	assert_false(brain.on_contact(), "already killing")


func test_kill_returns_to_chase_after_kill_duration() -> void:
	_run(TICK)
	brain.on_contact()
	_run(data.kill_state_duration - 0.1)
	assert_eq(brain.state, NextbotBrain.State.KILL)
	_run(0.2)
	assert_eq(brain.state, NextbotBrain.State.CHASE)


func test_kill_state_never_goes_unstuck() -> void:
	_run(TICK)
	brain.on_contact()
	_run(data.kill_state_duration * 0.9)
	assert_eq(brain.state, NextbotBrain.State.KILL)


func test_chase_goes_unstuck_after_no_progress() -> void:
	_run(TICK)
	_run(data.stuck_time_before_teleport - 0.1)
	assert_eq(brain.state, NextbotBrain.State.CHASE)
	_run(0.2)
	assert_eq(brain.state, NextbotBrain.State.UNSTUCK)


func test_moving_never_goes_unstuck() -> void:
	_run(TICK)
	_run_moving(data.stuck_time_before_teleport * 3.0, data.speed)
	assert_eq(brain.state, NextbotBrain.State.CHASE)


func test_slow_shuffle_counts_as_stuck() -> void:
	_run(TICK)
	# Moves 0.2 m/s: never leaves the 0.5 m progress radius within 2 s.
	_run_moving(data.stuck_time_before_teleport + 0.1, 0.2)
	assert_eq(brain.state, NextbotBrain.State.UNSTUCK)


func test_standing_still_with_nothing_to_chase_is_not_stuck() -> void:
	_run(TICK)
	_run(data.stuck_time_before_teleport * 3.0, Vector3.ZERO, false)
	assert_eq(brain.state, NextbotBrain.State.CHASE)


func test_unstuck_returns_to_chase_when_finished() -> void:
	_run(TICK)
	_run(data.stuck_time_before_teleport + 0.1)
	assert_eq(brain.state, NextbotBrain.State.UNSTUCK)
	_run(1.0)
	assert_eq(brain.state, NextbotBrain.State.UNSTUCK, "waits for the teleport")
	brain.finish_unstuck()
	assert_eq(brain.state, NextbotBrain.State.CHASE)
	assert_eq(brain.stuck_time, 0.0)


func test_state_changed_signal() -> void:
	watch_signals(brain)
	_run(TICK)
	assert_signal_emitted_with_parameters(brain, "state_changed",
			[NextbotBrain.State.SPAWN, NextbotBrain.State.CHASE])


func test_repath_every_interval() -> void:
	_run(TICK)
	assert_true(brain.consume_repath(), "repath right after a state change")
	assert_false(brain.consume_repath(), "consumed")
	var repaths: int = 0
	var elapsed: float = 0.0
	while elapsed < 1.0 - 0.0001:
		_run_moving(TICK, data.speed)
		if brain.consume_repath():
			repaths += 1
		elapsed += TICK
	assert_almost_eq(repaths, int(1.0 / data.repath_interval), 1)


func test_no_search_by_default() -> void:
	_run(TICK)
	var elapsed: float = 0.0
	while elapsed < data.lose_sight_time * 2.0:
		brain.update(TICK, Vector3(data.speed * elapsed, 0, 0), true, false, FAR_TARGET)
		elapsed += TICK
	assert_eq(brain.state, NextbotBrain.State.CHASE)


func test_search_when_target_can_be_lost() -> void:
	data.can_lose_target = true
	brain.update(TICK, Vector3.ZERO, true, true, FAR_TARGET)
	var elapsed: float = 0.0
	while elapsed < data.lose_sight_time + 0.1:
		brain.update(TICK, Vector3(data.speed * elapsed, 0, 0), true, false, FAR_TARGET)
		elapsed += TICK
	assert_eq(brain.state, NextbotBrain.State.SEARCH)
	assert_eq(brain.last_seen_position, FAR_TARGET)
	brain.update(TICK, Vector3.ZERO, true, true, FAR_TARGET)
	assert_eq(brain.state, NextbotBrain.State.CHASE)
