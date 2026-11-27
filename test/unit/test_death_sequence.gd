extends GutTest
## M1 catch → respawn: player frozen on catch, respawned at the spawn after respawn_delay.

var player: Player
var spawn: Marker3D
var death: DeathSequence


func before_each() -> void:
	var world: Node3D = add_child_autofree(Node3D.new())
	player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	world.add_child(player)
	spawn = Marker3D.new()
	world.add_child(spawn)
	spawn.position = Vector3(0, 0, 3)
	player.global_position = Vector3(20, 0, 0)
	death = DeathSequence.new()
	death.tuning = load("res://game/death/death_tuning.tres") as DeathTuning
	death.player = player
	death.player_spawn = spawn
	world.add_child(death)
	death.set_process(false)  # The test drives time with advance().


func test_catch_freezes_player() -> void:
	Events.player_caught.emit(null, player)
	assert_false(player.is_alive)
	assert_eq(player.collision_layer, 0, "untouchable while dead")
	assert_true(death.is_running())


func test_respawns_at_spawn_after_delay() -> void:
	watch_signals(Events)
	Events.player_caught.emit(null, player)
	death.advance(death.tuning.respawn_delay - 0.1)
	assert_false(player.is_alive, "still dead just before the delay")
	death.advance(0.15)
	assert_true(player.is_alive)
	assert_eq(player.collision_layer, PhysicsLayers.PLAYER)
	assert_almost_eq(player.global_position, spawn.global_position, Vector3.ONE * 0.001)
	assert_signal_emitted(Events, "player_respawned")


func test_respawn_grace_blocks_catches_briefly() -> void:
	Events.player_caught.emit(null, player)
	death.advance(death.tuning.respawn_delay + 0.05)
	assert_true(player.is_alive)
	assert_false(player.is_catchable(), "grace period right after respawn")
	player._physics_process(death.tuning.respawn_grace_time + 0.05)
	assert_true(player.is_catchable())


func test_second_catch_while_dead_is_ignored() -> void:
	Events.player_caught.emit(null, player)
	death.advance(1.0)
	Events.player_caught.emit(null, player)
	death.advance(death.tuning.respawn_delay - 1.0 + 0.05)
	assert_true(player.is_alive, "timer was not restarted by the second catch")


func test_game_starts_with_tuned_lives() -> void:
	assert_eq(GameState.lives_left, death.tuning.lives_per_game)


func _die_and_wait() -> void:
	Events.player_caught.emit(null, player)
	death.advance(death.tuning.respawn_delay + 0.05)


func test_each_catch_costs_a_life() -> void:
	watch_signals(Events)
	_die_and_wait()
	assert_signal_emitted_with_parameters(Events, "life_lost", [2])
	assert_true(player.is_alive, "respawned with lives left")
	_die_and_wait()
	assert_signal_emitted_with_parameters(Events, "life_lost", [1])
	assert_true(player.is_alive)
	assert_signal_not_emitted(Events, "game_over")


func test_last_life_ends_in_game_over_not_respawn() -> void:
	watch_signals(Events)
	_die_and_wait()
	_die_and_wait()
	Events.player_caught.emit(null, player)
	assert_signal_emitted_with_parameters(Events, "life_lost", [0])
	death.advance(death.tuning.respawn_delay - 0.1)
	assert_signal_not_emitted(Events, "game_over", "death cam still plays first")
	death.advance(0.15)
	assert_signal_emitted(Events, "game_over")
	assert_false(player.is_alive, "no respawn after the last life")
	assert_true(GameState.is_game_over())
	assert_eq(get_signal_emit_count(Events, "player_respawned"), 2)
