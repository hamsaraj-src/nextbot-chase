extends Node
## Owns the player's options (SettingsData): loads them from user://settings.cfg at start, applies
## them (audio buses, window, players in the "player" group) and saves them on request.
## Menus edit `data`, then call apply() for a live preview and save() when closing.

signal changed

const SAVE_PATH: String = "user://settings.cfg"

var data: SettingsData
## Overridden by tests so they never touch the real file.
var save_path: String = SAVE_PATH


func _ready() -> void:
	data = SettingsData.load_from(save_path)
	apply()


func apply() -> void:
	_set_bus(&"Master", data.master_volume, true)
	_set_bus(&"Music", data.music_volume, data.music_enabled)
	_set_bus(&"SFX", data.sfx_volume, data.sfx_enabled)
	_apply_window()
	get_tree().call_group("player", "apply_settings", data)
	changed.emit()


func save() -> Error:
	return SettingsData.save_to(data, save_path)


func reset_to_defaults() -> void:
	data = SettingsData.defaults()
	apply()


func _set_bus(bus_name: StringName, linear: float, enabled: bool) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, SettingsData.volume_db(linear))
	AudioServer.set_bus_mute(index, not enabled or linear <= 0.0)


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless" or not OS.has_feature("pc"):
		return
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	var is_fullscreen: bool = mode == DisplayServer.WINDOW_MODE_FULLSCREEN \
			or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if data.fullscreen != is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if data.fullscreen
				else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if data.vsync
			else DisplayServer.VSYNC_DISABLED)
