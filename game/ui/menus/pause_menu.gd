class_name PauseMenu
extends CanvasLayer
## In-game pause: Esc (or losing window/app focus) pauses the tree and shows Resume, Settings,
## Main Menu and Quit (desktop only). Runs while paused.

@export_file("*.tscn") var main_menu_scene: String

## Focus-loss pausing only starts once the window has had focus, so a window that opens
## unfocused (or a launch-time focus flicker) doesn't start the game paused.
var _had_focus: bool = false

@onready var _root: Control = $Root
@onready var _resume: Button = %Resume
@onready var _settings_button: Button = %SettingsButton
@onready var _main_menu: Button = %MainMenuButton
@onready var _quit: Button = %Quit
@onready var _settings_menu: SettingsMenu = $Root/SettingsMenu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.visible = false
	_resume.pressed.connect(resume)
	_settings_button.pressed.connect(_settings_menu.open)
	_main_menu.pressed.connect(_on_main_menu)
	_quit.pressed.connect(get_tree().quit)
	_quit.visible = OS.has_feature("pc")
	_settings_menu.closed.connect(_settings_button.grab_focus)
	Audio.wire_buttons(self)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or GameState.is_game_over():
		return
	get_viewport().set_input_as_handled()
	if is_paused():
		resume()
	else:
		pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_had_focus = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if _had_focus and is_inside_tree() and not is_paused() and not GameState.is_game_over():
			pause()


func is_paused() -> bool:
	return _root.visible


func pause() -> void:
	get_tree().paused = true
	_root.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_resume.grab_focus()


func resume() -> void:
	_settings_menu.visible = false
	_root.visible = false
	get_tree().paused = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_main_menu() -> void:
	_settings_menu.visible = false
	get_tree().paused = false
	get_tree().change_scene_to_file(main_menu_scene)
