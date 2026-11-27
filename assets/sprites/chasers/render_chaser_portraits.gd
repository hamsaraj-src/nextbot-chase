extends SceneTree
## Renders a full-body portrait (transparent background) of each chaser creature, used by the main
## menu and as the bots' flat billboard fallback. Needs a display (not --headless).
##   "$GODOT" --path . --script res://assets/sprites/chasers/render_chaser_portraits.gd

const SIZE: Vector2i = Vector2i(400, 560)
const SETTLE_FRAMES: int = 8
## Bot data -> output image.
const PORTRAITS: Dictionary[String, String] = {
	"res://game/nextbot/bots/placeholder_a.tres": "res://assets/sprites/chasers/stretcher.png",
	"res://game/nextbot/bots/placeholder_b.tres": "res://assets/sprites/chasers/watcher.png",
	"res://game/nextbot/bots/placeholder_c.tres": "res://assets/sprites/chasers/hollow.png",
}


func _initialize() -> void:
	_render_all.call_deferred()


func _render_all() -> void:
	for data_path: String in PORTRAITS:
		var viewport: SubViewport = SubViewport.new()
		viewport.size = SIZE
		viewport.transparent_bg = true
		viewport.own_world_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)

		var environment: Environment = Environment.new()
		environment.background_mode = Environment.BG_CLEAR_COLOR
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color = Color(0.75, 0.75, 0.8)
		environment.ambient_light_energy = 0.6
		var world: WorldEnvironment = WorldEnvironment.new()
		world.environment = environment
		viewport.add_child(world)
		var key: DirectionalLight3D = DirectionalLight3D.new()
		key.rotation_degrees = Vector3(-35, -30, 0)
		key.light_energy = 1.2
		viewport.add_child(key)

		var figure: ChaserFigure = ChaserFigure.new()
		viewport.add_child(figure)
		figure.build((load(data_path) as NextbotData).figure)
		# Pose: arms half open, mid-stride, head straight.
		for _i: int in 9:
			figure.animate(1.0 / 30.0, 2.0)

		var camera: Camera3D = Camera3D.new()
		camera.fov = 32.0
		viewport.add_child(camera)
		camera.look_at_from_position(Vector3(0.4, 1.3, -5.6), Vector3(0, 1.2, 0))  # Creatures face -Z.
		camera.current = true
		for _i: int in SETTLE_FRAMES:
			await process_frame
		var image: Image = viewport.get_texture().get_image()
		var error: Error = image.save_png(ProjectSettings.globalize_path(PORTRAITS[data_path]))
		print("%s %s" % ["wrote" if error == OK else "FAILED", PORTRAITS[data_path]])
		viewport.queue_free()
		await process_frame
	quit()
