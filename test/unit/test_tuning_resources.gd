extends GutTest
## Tuning .tres files load with the GAME_DESIGN.md §9 starting values, and the tuning maths holds.

const BOT_PATHS: Array[String] = [
	"res://game/nextbot/bots/placeholder_a.tres",
	"res://game/nextbot/bots/placeholder_b.tres",
	"res://game/nextbot/bots/placeholder_c.tres",
]


func test_player_tuning_defaults() -> void:
	var tuning: PlayerTuning = load("res://game/player/player_tuning.tres") as PlayerTuning
	assert_not_null(tuning)
	assert_eq(tuning.run_speed, 8.0)
	assert_eq(tuning.jump_height, 1.3)
	assert_eq(tuning.air_control, 0.7)
	assert_false(tuning.fall_damage)
	assert_eq(tuning.ledge_reach_above_head, 0.6)
	assert_eq(tuning.mantle_time, 0.35)
	assert_eq(tuning.grapple_range, 30.0)
	assert_eq(tuning.grapple_pull_speed, 18.0)
	assert_eq(tuning.grapple_max_time, 2.0)
	assert_eq(tuning.grapple_cooldown, 1.5)
	assert_eq(tuning.fov_base, 110.0)
	assert_eq(tuning.fov_sprint_bonus, 10.0)
	assert_eq(tuning.roll_turn_max, 15.0)
	assert_eq(tuning.roll_fall_max, 25.0)


func test_bots_share_stats_but_differ_in_look() -> void:
	var faces: Array[Texture2D] = []
	for path: String in BOT_PATHS:
		var bot: NextbotData = load(path) as NextbotData
		assert_not_null(bot, path)
		assert_eq(bot.speed, 8.5, path)
		assert_eq(bot.kill_radius, 1.0, path)
		assert_eq(bot.repath_interval, 0.25, path)
		assert_eq(bot.stuck_time_before_teleport, 2.0, path)
		assert_false(bot.can_lose_target, path)
		assert_eq(bot.lose_sight_time, 8.0, path)
		assert_eq(bot.sound_max_distance, 40.0, path)
		assert_eq(bot.height, 2.35, path)
		assert_not_null(bot.face, path)
		assert_true(bot.sound != null or bot.clap_sound != null, "%s makes some sound" % path)
		assert_false(faces.has(bot.face), "%s has its own face" % path)
		faces.append(bot.face)


func test_director_tuning_defaults() -> void:
	var tuning: DirectorTuning = load("res://game/director/director_graybox.tres") as DirectorTuning
	assert_eq(tuning.pack_size, 3)
	assert_eq(tuning.min_spawn_distance, 25.0)
	assert_eq(tuning.respawn_clear_radius, 25.0)


func test_death_tuning_defaults() -> void:
	var tuning: DeathTuning = load("res://game/death/death_tuning.tres") as DeathTuning
	assert_eq(tuning.respawn_delay, 2.2)
	assert_eq(tuning.respawn_grace_time, 1.0)
	assert_eq(tuning.lives_per_game, 3)


func test_bot_faster_than_player() -> void:
	var player: PlayerTuning = load("res://game/player/player_tuning.tres") as PlayerTuning
	var bot: NextbotData = load(BOT_PATHS[0]) as NextbotData
	assert_gt(bot.speed, player.run_speed, "bots win straight races (design pillar 2)")


func test_jump_velocity_reaches_jump_height() -> void:
	var tuning: PlayerTuning = PlayerTuning.new()
	var v: float = tuning.jump_velocity()
	assert_almost_eq(v * v / (2.0 * tuning.gravity), tuning.jump_height, 0.0001)


func test_air_acceleration_scales_with_air_control() -> void:
	var tuning: PlayerTuning = PlayerTuning.new()
	assert_almost_eq(tuning.air_acceleration(), tuning.ground_acceleration * tuning.air_control, 0.0001)
