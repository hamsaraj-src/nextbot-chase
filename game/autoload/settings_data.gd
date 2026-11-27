class_name SettingsData
extends Resource
## Player-facing options. Defaults live in default_settings.tres; the player's choices are saved
## to user://settings.cfg by the Settings autoload. The settings menu reads each range hint below
## to set up its sliders, so change ranges here, not in the menu.

const DEFAULTS_PATH: String = "res://game/autoload/default_settings.tres"
const SECTION: String = "settings"
const SILENT_DB: float = -80.0

@export_group("Audio")
## Overall volume, 0..1 (linear, converted to dB on the Master bus).
@export_range(0.0, 1.0, 0.05) var master_volume: float = 0.8
@export var music_enabled: bool = true
@export_range(0.0, 1.0, 0.05) var music_volume: float = 0.6
@export var sfx_enabled: bool = true
@export_range(0.0, 1.0, 0.05) var sfx_volume: float = 0.8

@export_group("Controls")
## Multiplier on PlayerTuning.mouse_sensitivity.
@export_range(0.2, 3.0, 0.05) var mouse_sensitivity: float = 1.0
@export var invert_y: bool = false

@export_group("Display")
## Horizontal field of view, degrees. Sprint FOV bonus (M2) adds on top.
@export_range(75.0, 120.0, 1.0) var fov: float = 110.0
## Fisheye lens and turn motion blur. Off for anyone who finds them uncomfortable.
@export var camera_effects: bool = true
## Desktop only.
@export var fullscreen: bool = false
## Desktop only.
@export var vsync: bool = true


## Names of every saved option, in declaration order.
static func option_names() -> PackedStringArray:
	var names: PackedStringArray = []
	for property: Dictionary in (SettingsData.new() as SettingsData).get_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE and usage & PROPERTY_USAGE_STORAGE:
			names.append(property["name"])
	return names


## (min, max, step) from an option's @export_range hint; Vector3.ZERO if it has none.
static func option_range(option: String) -> Vector3:
	for property: Dictionary in (SettingsData.new() as SettingsData).get_property_list():
		if property["name"] == option and property["hint"] == PROPERTY_HINT_RANGE:
			var parts: PackedStringArray = (property["hint_string"] as String).split(",")
			return Vector3(parts[0].to_float(), parts[1].to_float(), parts[2].to_float())
	return Vector3.ZERO


## A fresh copy of default_settings.tres.
static func defaults() -> SettingsData:
	return (load(DEFAULTS_PATH) as SettingsData).duplicate() as SettingsData


## Defaults overlaid with whatever valid values the file holds. A missing file, unknown keys or
## values of the wrong type fall back to defaults.
static func load_from(path: String) -> SettingsData:
	var result: SettingsData = defaults()
	var file: ConfigFile = ConfigFile.new()
	if file.load(path) != OK:
		return result
	for option: String in option_names():
		if not file.has_section_key(SECTION, option):
			continue
		var value: Variant = file.get_value(SECTION, option)
		var expected: Variant = result.get(option)
		if typeof(value) == TYPE_INT and typeof(expected) == TYPE_FLOAT:
			value = float(value)
		if typeof(value) == typeof(expected):
			result.set(option, value)
	return result


static func save_to(settings: SettingsData, path: String) -> Error:
	var file: ConfigFile = ConfigFile.new()
	for option: String in option_names():
		file.set_value(SECTION, option, settings.get(option))
	return file.save(path)


## Linear 0..1 volume to bus decibels; 0 is silent.
static func volume_db(linear: float) -> float:
	if linear <= 0.0:
		return SILENT_DB
	return maxf(linear_to_db(linear), SILENT_DB)
