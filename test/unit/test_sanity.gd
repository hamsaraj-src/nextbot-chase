extends GutTest
## Proves GUT runs and the M0 project setup holds (renderer, physics, autoloads, inputs, layers).

const INPUT_ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right",
	&"jump", &"crouch", &"grapple", &"sprint", &"toggle_debug",
]
const PHYSICS_LAYERS: Array[String] = [
	"world", "player", "nextbot", "ragdoll", "grapple_surface", "nextbot_kill_zone",
]


func test_gut_runs() -> void:
	assert_eq(1 + 1, 2)


func test_mobile_renderer() -> void:
	assert_eq(ProjectSettings.get_setting("rendering/renderer/rendering_method"), "mobile")


func test_jolt_physics_at_60_ticks() -> void:
	assert_eq(ProjectSettings.get_setting("physics/3d/physics_engine"), "Jolt Physics")
	assert_eq(Engine.physics_ticks_per_second, 60)


func test_autoloads_present() -> void:
	for autoload_name: String in ["Events", "GameState", "Settings"]:
		assert_not_null(get_tree().root.get_node_or_null(autoload_name), autoload_name)


func test_events_declares_signals() -> void:
	var events: Node = get_tree().root.get_node("Events")
	for signal_name: String in ["player_caught", "player_respawned", "nextbot_spawned"]:
		assert_true(events.has_signal(signal_name), signal_name)


func test_input_actions_defined() -> void:
	for action: StringName in INPUT_ACTIONS:
		assert_true(InputMap.has_action(action), action)
		assert_gt(InputMap.action_get_events(action).size(), 0, "%s has a binding" % action)


func test_physics_layers_named() -> void:
	for i: int in PHYSICS_LAYERS.size():
		var key: String = "layer_names/3d_physics/layer_%d" % (i + 1)
		assert_eq(ProjectSettings.get_setting(key), PHYSICS_LAYERS[i], key)


func test_untyped_declaration_is_error() -> void:
	assert_eq(ProjectSettings.get_setting("debug/gdscript/warnings/untyped_declaration"), 2)
