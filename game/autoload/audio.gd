extends Node
## Music with crossfades on the Music bus and menu sounds on the SFX bus. Runs while the game is
## paused. Menus call wire_buttons(self) once to get hover and click sounds on every button.

const TUNING: AudioTuning = preload("res://game/autoload/audio_tuning.tres")
const MUSIC_BUS: StringName = &"Music"
const SFX_BUS: StringName = &"SFX"
const UI_VOICES: int = 4
const SILENT_DB: float = -80.0
## Headless runs use this driver; it outputs nothing and reports looping streams still playing at
## quit as leaks (see DECISIONS.md, Godot 4.7.2), so nothing is played on it.
const SILENT_AUDIO_DRIVER: String = "Dummy"

var _music_players: Array[AudioStreamPlayer] = []
var _active_music: int = 0
var _ui_players: Array[AudioStreamPlayer] = []
var _next_ui: int = 0
var _fade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in 2:
		_music_players.append(_new_player("Music%d" % i, MUSIC_BUS))
	for i: int in UI_VOICES:
		_ui_players.append(_new_player("Ui%d" % i, SFX_BUS))


## Fades to `stream`. Does nothing if it is already the current track.
func play_music(stream: AudioStream) -> void:
	if stream == null or not can_play():
		return
	var current: AudioStreamPlayer = _music_players[_active_music]
	if current.stream == stream and current.playing:
		return
	_active_music = 1 - _active_music
	var next: AudioStreamPlayer = _music_players[_active_music]
	next.stream = stream
	next.volume_db = SILENT_DB
	next.play()
	_crossfade(current, next)


func stop_music() -> void:
	_crossfade(_music_players[_active_music], null)


func current_music() -> AudioStream:
	var current: AudioStreamPlayer = _music_players[_active_music]
	return current.stream if current.playing else null


func click() -> void:
	_play_ui(TUNING.ui_click, TUNING.ui_click_volume_db)


func hover() -> void:
	_play_ui(TUNING.ui_hover, TUNING.ui_hover_volume_db)


## Connects hover/focus and press sounds on every button under `root`.
func wire_buttons(root: Node) -> void:
	for node: Node in root.find_children("*", "BaseButton", true, false):
		var button: BaseButton = node as BaseButton
		button.mouse_entered.connect(hover)
		button.focus_entered.connect(hover)
		button.pressed.connect(click)


func can_play() -> bool:
	return AudioServer.get_driver_name() != SILENT_AUDIO_DRIVER


func _crossfade(from: AudioStreamPlayer, to: AudioStreamPlayer) -> void:
	if _fade and _fade.is_valid():
		_fade.kill()
	_fade = create_tween().set_parallel()
	if to:
		_fade.tween_property(to, "volume_db", TUNING.music_volume_db, TUNING.crossfade_time)
	if from and from != to and from.playing:
		_fade.tween_property(from, "volume_db", SILENT_DB, TUNING.crossfade_time)
		_fade.chain().tween_callback(from.stop)


func _play_ui(stream: AudioStream, volume_db: float) -> void:
	if stream == null or not can_play():
		return
	var player: AudioStreamPlayer = _ui_players[_next_ui]
	_next_ui = (_next_ui + 1) % _ui_players.size()
	player.stream = stream
	player.volume_db = volume_db
	player.play()


func _new_player(player_name: String, bus: StringName) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.name = player_name
	player.bus = bus
	add_child(player)
	return player
