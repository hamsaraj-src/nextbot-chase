extends GutTest
## GameState life tracking and the median used for playtest reports.

const GameStateScript: GDScript = preload("res://game/autoload/game_state.gd")

var state: Node


func before_each() -> void:
	state = autofree(GameStateScript.new())


func test_median_odd_even_empty() -> void:
	assert_eq(GameStateScript.median([] as Array[float]), 0.0)
	assert_eq(GameStateScript.median([41.0, 25.0, 99.0] as Array[float]), 41.0)
	assert_eq(GameStateScript.median([41.0, 25.0, 99.0, 12.0] as Array[float]), 33.0)


func test_reference_video_lives_median() -> void:
	# Lives from docs/reference/lives_timeline.png.
	var lives: Array[float] = [41.0, 25.0, 99.0, 12.0, 25.0, 25.0]
	assert_eq(GameStateScript.median(lives), 25.0)


func test_lives_are_recorded() -> void:
	state.start_life()
	state._process(10.0)
	state.end_life()
	state.start_life()
	state._process(4.0)
	assert_eq(state.lives_this_session, 2)
	assert_eq(state.life_times, [10.0] as Array[float])
	assert_eq(state.current_life_time, 4.0)


func test_end_life_twice_records_once() -> void:
	state.start_life()
	state.end_life()
	state.end_life()
	assert_eq(state.life_times.size(), 1)


func test_time_frozen_while_dead() -> void:
	state.start_life()
	state._process(3.0)
	state.end_life()
	state._process(5.0)
	assert_eq(state.current_life_time, 3.0)


func test_new_game_sets_lives_and_keeps_session_stats() -> void:
	state.start_life()
	state._process(5.0)
	state.end_life()
	state.new_game(3)
	assert_eq(state.lives_left, 3)
	assert_true(state.game_life_times.is_empty())
	assert_eq(state.life_times.size(), 1, "session history kept")


func test_each_death_costs_a_life_until_game_over() -> void:
	state.new_game(3)
	for expected_left: int in [2, 1, 0]:
		state.start_life()
		assert_false(state.is_game_over())
		state.end_life()
		assert_eq(state.lives_left, expected_left)
	assert_true(state.is_game_over())


func test_lives_never_go_negative() -> void:
	state.new_game(1)
	state.start_life()
	state.end_life()
	state.start_life()
	state.end_life()
	assert_eq(state.lives_left, 0)


func test_game_survival_time_and_best_life() -> void:
	state.new_game(3)
	for seconds: float in [12.0, 41.0, 7.0]:
		state.start_life()
		state._process(seconds)
		state.end_life()
	assert_eq(state.game_survival_time(), 60.0)
	assert_eq(state.best_life_this_game(), 41.0)
