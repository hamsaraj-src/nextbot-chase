extends GutTest
## Settings: defaults, save/load round trip, bad file values ignored, volume maths, range hints.

const TEST_PATH: String = "user://test_settings.cfg"


func after_each() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_defaults_file_matches_script_defaults() -> void:
	var defaults: SettingsData = load("res://game/autoload/default_settings.tres") as SettingsData
	assert_not_null(defaults)
	assert_eq(defaults.master_volume, 0.8)
	assert_true(defaults.music_enabled)
	assert_true(defaults.sfx_enabled)
	assert_eq(defaults.fov, 110.0)
	assert_true(defaults.camera_effects)


func test_missing_file_gives_defaults() -> void:
	var data: SettingsData = SettingsData.load_from("user://does_not_exist.cfg")
	assert_eq(data.music_volume, 0.6)
	assert_eq(data.mouse_sensitivity, 1.0)


func test_round_trip() -> void:
	var data: SettingsData = SettingsData.load_from(TEST_PATH)
	data.music_enabled = false
	data.sfx_volume = 0.25
	data.fov = 110.0
	data.invert_y = true
	assert_eq(SettingsData.save_to(data, TEST_PATH), OK)
	var loaded: SettingsData = SettingsData.load_from(TEST_PATH)
	assert_false(loaded.music_enabled)
	assert_eq(loaded.sfx_volume, 0.25)
	assert_eq(loaded.fov, 110.0)
	assert_true(loaded.invert_y)


func test_wrong_types_and_unknown_keys_are_ignored() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value(SettingsData.SECTION, "music_enabled", "yes")
	file.set_value(SettingsData.SECTION, "fov", 90)
	file.set_value(SettingsData.SECTION, "not_an_option", 3)
	file.save(TEST_PATH)
	var loaded: SettingsData = SettingsData.load_from(TEST_PATH)
	assert_true(loaded.music_enabled, "string ignored, default kept")
	assert_eq(loaded.fov, 90.0, "int accepted for a float option")


func test_volume_db() -> void:
	assert_eq(SettingsData.volume_db(1.0), 0.0)
	assert_eq(SettingsData.volume_db(0.0), SettingsData.SILENT_DB)
	assert_almost_eq(SettingsData.volume_db(0.5), -6.02, 0.01)


func test_option_names_cover_every_option() -> void:
	var names: PackedStringArray = SettingsData.option_names()
	for option: String in ["master_volume", "music_enabled", "music_volume", "sfx_enabled", "sfx_volume",
			"mouse_sensitivity", "invert_y", "fov", "camera_effects", "fullscreen", "vsync"]:
		assert_has(names, option)
	assert_eq(names.size(), 11)


func test_option_range_reads_export_hint() -> void:
	assert_eq(SettingsData.option_range("fov"), Vector3(75.0, 120.0, 1.0))
	assert_eq(SettingsData.option_range("music_enabled"), Vector3.ZERO)


func test_apply_mutes_music_bus() -> void:
	var saved: SettingsData = Settings.data
	Settings.data = saved.duplicate() as SettingsData
	Settings.data.music_enabled = false
	Settings.apply()
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")))
	Settings.data = saved
	Settings.apply()
	assert_eq(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), not saved.music_enabled)
