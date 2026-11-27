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


func test_catch_flings_a_ragdoll_with_the_death_camera() -> void:
	var bot: Node3D = Node3D.new()
	add_child_autofree(bot)
	bot.global_position = player.global_position + Vector3(0, 0, -2)
	Events.player_caught.emit(bot, player)
	assert_not_null(death.ragdoll)
	assert_true(death.ragdoll.camera.current, "death camera takes over")
	var pelvis: RigidBody3D = death.ragdoll.body("Pelvis")
	assert_gt(pelvis.linear_velocity.z, 0.0, "flung away from the bot")
	assert_gt(pelvis.linear_velocity.y, 0.0, "and upward")
	assert_between(pelvis.linear_velocity.length(), death.tuning.fling_speed_min - 0.01, death.tuning.fling_speed_max + 0.01)
	assert_eq(death.ragdoll.parts().size(), 15, "pelvis, torso, head + 2 × (upper arm, forearm, hand, thigh, shin, foot)")


func test_respawn_clears_ragdoll_and_restores_camera() -> void:
	Events.player_caught.emit(null, player)
	var ragdoll: Ragdoll = death.ragdoll
	death.advance(death.tuning.respawn_delay + 0.05)
	assert_null(death.ragdoll)
	assert_true(ragdoll.is_queued_for_deletion())
	assert_true(player.get_camera().current, "back to the player's eyes")


func test_fling_direction() -> void:
	var v: Vector3 = DeathSequence.fling_velocity(Vector3.ZERO, Vector3.FORWARD, Vector3(3, 0, 0), true, 10.0, 0.0)
	assert_almost_eq(v, Vector3(-10, 0, 0), Vector3.ONE * 0.001, "straight away from the bot")
	var no_bot: Vector3 = DeathSequence.fling_velocity(Vector3.ZERO, Vector3.FORWARD, Vector3.ZERO, false, 10.0, 1.0)
	assert_gt(no_bot.z, 0.0, "backwards when there is no bot")
	assert_almost_eq(no_bot.length(), 10.0, 0.001)
