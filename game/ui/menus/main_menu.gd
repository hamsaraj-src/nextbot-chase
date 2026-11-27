class_name MainMenu
extends Control
## Title screen: Start, Settings, Credits, Quit (desktop only). A Nextbot face drifts and flickers
## behind the title; menu music plays through the Audio autoload. Start opens the map picker;
## picking a map fades to black and loads it.

const CREDITS_PATH: String = "res://CREDITS.md"

@export var music: AudioStream
@export var faces: Array[Texture2D] = []
@export_group("Feel")
## Fade to/from black, s.
@export var fade_time: float = 0.6
## Background face wander, px, and its period, s.
@export var face_drift: float = 24.0
@export var face_drift_period: float = 14.0
## Background face scale pulse (fraction) and its period, s.
@export var face_breath: float = 0.03
@export var face_breath_period: float = 5.0
## Chance per second of a glitch flicker, and how long one lasts, s.
@export var flicker_chance: float = 0.35
@export var flicker_time: float = 0.09
## Glitch jump, px.
@export var flicker_jump: float = 40.0

var _time: float = 0.0
var _flicker_left: float = 0.0
var _face_rest_position: Vector2 = Vector2.ZERO
var _face_alpha: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _leaving: bool = false

@onready var _face: TextureRect = $Face
@onready var _start: Button = %Start
@onready var _settings_button: Button = %SettingsButton
@onready var _credits_button: Button = %CreditsButton
@onready var _quit: Button = %Quit
@onready var _settings_menu: SettingsMenu = $SettingsMenu
@onready var _map_select: MapSelect = $MapSelect
@onready var _credits: Control = $Credits
@onready var _credits_text: RichTextLabel = %CreditsText
@onready var _credits_back: Button = %CreditsBack
@onready var _fade: ColorRect = $Fade


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_rng.randomize()
	_face_rest_position = _face.position
	_face_alpha = _face.modulate.a
	if not faces.is_empty():
		_face.texture = faces[0]

	_start.pressed.connect(_on_start)
	_settings_button.pressed.connect(_on_settings)
	_credits_button.pressed.connect(_on_credits)
	_quit.pressed.connect(_on_quit)
	_quit.visible = OS.has_feature("pc")
	_credits_back.pressed.connect(_close_credits)
	_settings_menu.closed.connect(_settings_button.grab_focus)
	_map_select.map_chosen.connect(start_map)
	_map_select.closed.connect(_start.grab_focus)
	_credits.visible = false
	_credits_text.text = credits_bbcode(_read_credits())
	Audio.wire_buttons(self)
	Audio.play_music(music)

	_fade.modulate.a = 1.0
	create_tween().tween_property(_fade, "modulate:a", 0.0, fade_time)
	_start.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _credits.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_credits()


func _process(delta: float) -> void:
	_time += delta
	var drift: Vector2 = Vector2(sin(TAU * _time / face_drift_period),
			cos(TAU * _time / (face_drift_period * 1.3))) * face_drift
	var breath: float = 1.0 + face_breath * sin(TAU * _time / face_breath_period)
	_face.scale = Vector2.ONE * breath

	if _flicker_left <= 0.0 and _rng.randf() < flicker_chance * delta:
		_flicker_left = flicker_time
		if faces.size() > 1:
			_face.texture = faces[_rng.randi_range(0, faces.size() - 1)]
	if _flicker_left > 0.0:
		_flicker_left -= delta
		var jump: Vector2 = Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * flicker_jump
		_face.position = _face_rest_position + drift + jump
		_face.modulate.a = _face_alpha * 2.5
	else:
		_face.position = _face_rest_position + drift
		_face.modulate.a = _face_alpha


func _on_start() -> void:
	_map_select.open()


## Fades to black and loads `map`'s scene.
func start_map(map: MapInfo) -> void:
	if _leaving or map == null:
		return
	_leaving = true
	for button: Button in [_start, _settings_button, _credits_button, _quit]:
		button.disabled = true
	for card: Button in _map_select.cards():
		card.disabled = true
	var tween: Tween = create_tween()
	tween.tween_property(_fade, "modulate:a", 1.0, fade_time)
	tween.tween_callback(get_tree().change_scene_to_file.bind(map.scene))


func _on_settings() -> void:
	_settings_menu.open()


func _on_credits() -> void:
	_credits.visible = true
	_credits_back.grab_focus()


func _close_credits() -> void:
	_credits.visible = false
	_credits_button.grab_focus()


func _on_quit() -> void:
	get_tree().quit()


func _read_credits() -> String:
	if not FileAccess.file_exists(CREDITS_PATH):
		return ""
	return FileAccess.get_file_as_string(CREDITS_PATH)


## Rows of the CREDITS.md table as [what, source, licence, used for]; header and divider skipped.
static func parse_credits(markdown: String) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	var header_seen: bool = false
	for line: String in markdown.split("\n"):
		var trimmed: String = line.strip_edges()
		if not trimmed.begins_with("|"):
			continue
		if not header_seen:
			header_seen = true
			continue
		if trimmed.replace("|", "").replace("-", "").replace(" ", "").is_empty():
			continue
		var cells: PackedStringArray = []
		for cell: String in trimmed.trim_prefix("|").trim_suffix("|").split("|"):
			cells.append(cell.strip_edges())
		if cells.size() >= 4:
			rows.append(cells)
	return rows


## Credits screen text. Dev-only tools (not shipped) are left out.
static func credits_bbcode(markdown: String) -> String:
	var text: String = "[b]NEXTBOT CHASE[/b]\nAn original game. Placeholder art, music and sounds are original and generated for this project.\n\n[b]Built with[/b]\n"
	for row: PackedStringArray in parse_credits(markdown):
		if row[3].to_lower().contains("dev only"):
			continue
		text += "• %s — %s\n   [color=#8a8a90]%s[/color]\n" % [row[0], row[2], row[1]]
	return text
