extends SceneTree
## Renders one preview image per map for the map-select screen (needs a display, not --headless).
##   "$GODOT" --path . --resolution 1280x720 --script res://assets/textures/maps/render_map_previews.gd
## Rebuild the maps first if their layout changed.

const SETTLE_FRAMES: int = 20
const PREVIEW_SIZE: Vector2i = Vector2i(640, 360)
## Map scene -> [output png, camera position, look-at point].
const SHOTS: Dictionary[String, Array] = {
	"res://game/levels/village/village.tscn": [
		"res://assets/textures/maps/village.png", Vector3(-2, 1.8, 9.5), Vector3(3, 2.5, -10)],
	"res://game/levels/graybox/graybox.tscn": [
		"res://assets/textures/maps/atrium.png", Vector3(-3, 1.8, 8.5), Vector3(3, 4.5, -8)],
	"res://game/levels/backrooms/backrooms.tscn": [
		"res://assets/textures/maps/backrooms.png", Vector3(15, 1.6, 15), Vector3(13, 1.4, 4)],
	"res://game/levels/garage/garage.tscn": [
		"res://assets/textures/maps/garage.png", Vector3(31, 2.2, 23), Vector3(4, 3.5, 2)],
}


func _initialize() -> void:
	_render_all.call_deferred()


func _render_all() -> void:
	for scene_path: String in SHOTS:
		var shot: Array = SHOTS[scene_path]
		var level: Node = (load(scene_path) as PackedScene).instantiate()
		for ui: String in ["NextbotDirector", "GameOverMenu", "PauseMenu", "DebugOverlay", "Player", "ScreenEffects", "CameraEffects"]:
			level.get_node(ui).free()
		root.add_child(level)
		var camera: Camera3D = Camera3D.new()
		camera.fov = 70.0
		level.add_child(camera)
		camera.look_at_from_position(shot[1], shot[2])
		camera.current = true
		for _i: int in SETTLE_FRAMES:
			await process_frame
		var image: Image = root.get_viewport().get_texture().get_image()
		image.resize(PREVIEW_SIZE.x, PREVIEW_SIZE.y, Image.INTERPOLATE_LANCZOS)
		var error: Error = image.save_png(ProjectSettings.globalize_path(shot[0]))
		print("%s %s" % ["wrote" if error == OK else "FAILED", shot[0]])
		level.free()
	quit()
