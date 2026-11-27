extends CanvasLayer
## F3 overlay: FPS, player speed, each bot's state and distance, life time and lives.

const RECENT_LIVES_SHOWN: int = 5

@onready var _label: Label = $Label


func _ready() -> void:
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		visible = not visible


func _process(_delta: float) -> void:
	if visible:
		_label.text = build_text()


func build_text() -> String:
	var lines: PackedStringArray = []
	lines.append("FPS %d" % Engine.get_frames_per_second())
	var player: Player = get_tree().get_first_node_in_group("player") as Player
	if player:
		lines.append("Speed %.1f m/s%s" % [player.horizontal_speed(), "" if player.is_alive else "  (caught)"])
	lines.append("Life %.1f s | lives left %d | lives this session %d | median %.1f s" % [
			GameState.current_life_time, GameState.lives_left, GameState.lives_this_session,
			GameState.median_life_time()])
	var recent: Array[float] = GameState.life_times.slice(-RECENT_LIVES_SHOWN)
	if not recent.is_empty():
		var parts: PackedStringArray = []
		for life: float in recent:
			parts.append("%.1f" % life)
		lines.append("Last lives: " + ", ".join(parts))
	for node: Node in get_tree().get_nodes_in_group("nextbots"):
		var bot: Nextbot = node as Nextbot
		if bot and bot.brain:
			lines.append("%s  %-7s %5.1f m%s" % [bot.data.display_name, bot.brain.state_name(),
					bot.distance_to_target(),
					"  stuck %.1f s" % bot.brain.stuck_time if bot.brain.stuck_time > 0.0 else ""])
	return "\n".join(lines)
