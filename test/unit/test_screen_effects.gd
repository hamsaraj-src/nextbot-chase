extends GutTest
## ScreenEffects: danger curve, vignette pulse, catch flash and respawn fades.

var t: ScreenEffectsTuning


func before_each() -> void:
	t = load("res://game/ui/effects/screen_effects_tuning.tres") as ScreenEffectsTuning


func test_danger_rises_as_a_bot_closes_in() -> void:
	assert_eq(ScreenEffects.danger_level(30.0, 14.0, 4.0), 0.0)
	assert_eq(ScreenEffects.danger_level(14.0, 14.0, 4.0), 0.0)
	assert_eq(ScreenEffects.danger_level(4.0, 14.0, 4.0), 1.0)
	assert_eq(ScreenEffects.danger_level(1.0, 14.0, 4.0), 1.0)
	var previous: float = 0.0
	for d: int in range(14, 3, -1):
		var level: float = ScreenEffects.danger_level(float(d), 14.0, 4.0)
		assert_gte(level, previous, "closer at %d m is not less dangerous" % d)
		previous = level


func test_vignette_hidden_when_safe_and_capped_when_close() -> void:
	assert_eq(ScreenEffects.vignette_alpha(0.0, 1.23, t), 0.0)
	for time: float in [0.0, 0.1, 0.37, 0.8]:
		var alpha: float = ScreenEffects.vignette_alpha(1.0, time, t)
		assert_between(alpha, t.danger_max_alpha * (1.0 - t.danger_pulse_depth), t.danger_max_alpha)


func test_catch_flashes_and_fades_around_respawn() -> void:
	var effects: ScreenEffects = (load("res://game/ui/effects/screen_effects.tscn") as PackedScene).instantiate() as ScreenEffects
	add_child_autofree(effects)
	var flash: ColorRect = effects.get_node("Flash") as ColorRect
	var fade: ColorRect = effects.get_node("Fade") as ColorRect
	assert_eq(fade.modulate.a, 1.0, "starts black")
	Events.life_lost.emit(2)
	assert_almost_eq(flash.modulate.a, t.flash_alpha, 0.01, "red flash on catch")
	await wait_seconds(effects.death_tuning.respawn_delay + 0.1)
	assert_almost_eq(fade.modulate.a, 1.0, 0.01, "black as the death cam ends")
	Events.player_respawned.emit(null)
	await wait_seconds(t.respawn_fade_in_time + 0.1)
	assert_almost_eq(fade.modulate.a, 0.0, 0.01, "fades back in after respawn")


func test_sprint_fov_scales_between_walk_and_run() -> void:
	assert_eq(Player.sprint_fov(100.0, 10.0, 0.0, 10.0, 16.0), 100.0)
	assert_eq(Player.sprint_fov(100.0, 10.0, 10.0, 10.0, 16.0), 100.0)
	assert_almost_eq(Player.sprint_fov(100.0, 10.0, 13.0, 10.0, 16.0), 105.0, 0.001)
	assert_eq(Player.sprint_fov(100.0, 10.0, 30.0, 10.0, 16.0), 110.0)


func test_bots_have_a_floor_shadow() -> void:
	var bot: Node3D = (load("res://game/nextbot/nextbot.tscn") as PackedScene).instantiate() as Node3D
	var shadow: Decal = bot.get_node_or_null("Shadow") as Decal
	assert_not_null(shadow)
	assert_eq(shadow.cull_mask & (bot.get_node("Sprite") as VisualInstance3D).layers, 0,
			"the shadow doesn't paint on the bot's own sprite")
	bot.free()


func test_lens_blur_follows_turns_and_is_capped() -> void:
	var lens: CameraEffectsTuning = load("res://game/ui/effects/camera_effects_tuning.tres") as CameraEffectsTuning
	var still: Vector2 = CameraEffects.blur_vector(Basis.IDENTITY, Basis.IDENTITY, lens)
	assert_almost_eq(still, Vector2.ZERO, Vector2.ONE * 0.00001)
	var small: Vector2 = CameraEffects.blur_vector(Basis.IDENTITY, Basis(Vector3.UP, deg_to_rad(2.0)), lens)
	assert_almost_eq(absf(small.x), 2.0 * lens.blur_per_degree, 0.0005, "yaw blurs sideways")
	assert_almost_eq(small.y, 0.0, 0.0001)
	var huge: Vector2 = CameraEffects.blur_vector(Basis.IDENTITY, Basis(Vector3.UP, deg_to_rad(90.0)), lens)
	assert_almost_eq(huge.length(), lens.blur_max, 0.0001, "capped")
