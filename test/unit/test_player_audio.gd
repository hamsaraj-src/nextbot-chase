extends GutTest
## PlayerAudio maths (exertion, breath crossfade, step/landing levels, step variety) and its files.

const DELTA: float = 1.0 / 60.0

var t: PlayerAudioTuning


func before_each() -> void:
	t = load("res://game/player/player_audio_tuning.tres") as PlayerAudioTuning


func test_tuning_has_sounds_and_breath_loops() -> void:
	assert_eq(t.steps.size(), 4)
	assert_not_null(t.land)
	for loop: AudioStream in [t.breath_calm, t.breath_heavy]:
		assert_eq((loop as AudioStreamWAV).loop_mode, AudioStreamWAV.LOOP_FORWARD)


func test_exertion_builds_while_sprinting_and_recovers() -> void:
	var e: float = 0.0
	for _i: int in 60 * 3:
		e = PlayerAudio.exertion_step(e, 1.0, DELTA, t)
	assert_almost_eq(e, 3.0 * t.exertion_rise_rate, 0.01, "3 s of sprinting")
	var peak: float = e
	for _i: int in 60:
		e = PlayerAudio.exertion_step(e, 0.0, DELTA, t)
	assert_almost_eq(e, peak - t.exertion_recover_rate, 0.01, "1 s standing")


func test_exertion_ignores_slow_movement_and_clamps() -> void:
	assert_eq(PlayerAudio.exertion_step(0.0, t.exertion_speed_fraction * 0.9, 1.0, t), 0.0)
	assert_eq(PlayerAudio.exertion_step(0.99, 1.0, 10.0, t), 1.0)
	assert_eq(PlayerAudio.exertion_step(0.01, 0.0, 10.0, t), 0.0)


func test_breath_crossfade_is_equal_power() -> void:
	assert_almost_eq(PlayerAudio.breath_gains(0.0), Vector2(1, 0), Vector2.ONE * 0.0001)
	assert_almost_eq(PlayerAudio.breath_gains(1.0), Vector2(0, 1), Vector2.ONE * 0.0001)
	var middle: Vector2 = PlayerAudio.breath_gains(0.5)
	assert_almost_eq(middle.length_squared(), 1.0, 0.0001)


func test_steps_louder_when_faster() -> void:
	assert_eq(PlayerAudio.step_volume_db(1.0, t), t.step_volume_db)
	assert_eq(PlayerAudio.step_volume_db(0.0, t), t.step_volume_db + t.step_quiet_db)
	assert_gt(PlayerAudio.step_volume_db(0.8, t), PlayerAudio.step_volume_db(0.4, t))


func test_landing_louder_from_higher() -> void:
	assert_eq(PlayerAudio.land_volume_db(t.land_full_fall_speed * 2.0, t), t.land_volume_db)
	assert_gt(PlayerAudio.land_volume_db(10.0, t), PlayerAudio.land_volume_db(4.0, t))


func test_step_variant_never_repeats() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	var previous: int = -1
	var seen: Dictionary[int, bool] = {}
	for _i: int in 200:
		var index: int = PlayerAudio.pick_step(4, previous, rng)
		assert_ne(index, previous)
		assert_between(index, 0, 3)
		seen[index] = true
		previous = index
	assert_eq(seen.size(), 4, "every variant gets used")
	assert_eq(PlayerAudio.pick_step(1, 0, rng), 0)


func test_player_has_audio_component() -> void:
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	add_child_autofree(player)
	var audio: PlayerAudio = player.get_node("Audio") as PlayerAudio
	assert_not_null(audio)
	audio.update(1.0, 1.0, true)
	assert_gt(audio.exertion, 0.0)
