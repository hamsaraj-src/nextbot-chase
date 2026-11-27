extends GutTest
## 3D chasers: every bot has an original look, figures build, hands meet on the clap, claps
## happen at the look's rate and fire the clapped signal.

const BOT_PATHS: Array[String] = [
	"res://game/nextbot/bots/placeholder_a.tres",
	"res://game/nextbot/bots/placeholder_b.tres",
	"res://game/nextbot/bots/placeholder_c.tres",
]


func _figure(look: ChaserLook) -> ChaserFigure:
	var figure: ChaserFigure = ChaserFigure.new()
	add_child_autofree(figure)
	figure.build(look)
	return figure


func test_every_bot_is_a_3d_figure_with_a_clap_sound() -> void:
	for path: String in BOT_PATHS:
		var data: NextbotData = load(path) as NextbotData
		assert_not_null(data.figure, path)
		assert_not_null(data.clap_sound, path)


func test_hands_meet_at_the_clap() -> void:
	for path: String in BOT_PATHS:
		var look: ChaserLook = (load(path) as NextbotData).figure
		var yaw: float = ChaserFigure.clap_closed_yaw(look)
		var arm: Basis = Basis.from_euler(Vector3(deg_to_rad(look.clap_raise), yaw, 0.0))
		var hand: Vector3 = Vector3(look.shoulder_width, 0, 0) + arm * Vector3(0, -look.arm_reach(), 0)
		assert_lt(absf(hand.x), 0.05, "%s: right hand reaches the middle" % path)
		assert_lt(hand.z, 0.0, "%s: in front of the chest" % path)


func test_creatures_fit_through_doorways() -> void:
	for path: String in BOT_PATHS:
		var figure: ChaserFigure = _figure((load(path) as NextbotData).figure)
		figure.animate(0.1, 0.0)
		var top: float = 0.0
		for node: Node in figure.find_children("*", "MeshInstance3D", true, false):
			var mesh: MeshInstance3D = node as MeshInstance3D
			var box: AABB = mesh.global_transform * mesh.get_aabb()
			top = maxf(top, box.end.y)
		assert_between(top, 1.9, 2.4, "%s: tall and gaunt but under a 2.4 m door (%.2f m)" % [path, top])


func test_claps_at_the_look_rate() -> void:
	var look: ChaserLook = (load(BOT_PATHS[0]) as NextbotData).figure
	var figure: ChaserFigure = _figure(look)
	watch_signals(figure)
	for _i: int in 120:
		figure.animate(1.0 / 60.0, 8.0)
	assert_between(get_signal_emit_count(figure, "clapped"), int(look.clap_rate * 2.0) - 1, int(look.clap_rate * 2.0) + 1)


func test_openness_closed_at_clap_open_halfway() -> void:
	assert_almost_eq(ChaserFigure.clap_openness(0.0), 0.0, 0.0001)
	assert_almost_eq(ChaserFigure.clap_openness(PI), 1.0, 0.0001)


func test_floating_figure_has_no_legs() -> void:
	var ghost: ChaserFigure = _figure((load(BOT_PATHS[2]) as NextbotData).figure)
	var walker: ChaserFigure = _figure((load(BOT_PATHS[0]) as NextbotData).figure)
	assert_gt(walker.get_child_count(), ghost.get_child_count(), "walkers have two leg pivots")
