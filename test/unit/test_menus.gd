extends GutTest
## Main menu, settings menu and pause menu: build, open/close, credits parsing, value formatting.

const TEST_PATH: String = "user://test_menu_settings.cfg"
const CREDITS_SAMPLE: String = """# Credits

| What | Source | Licence | Used for |
| --- | --- | --- | --- |
| Godot Engine | https://godotengine.org | MIT | Engine |
| GUT | https://github.com/bitwes/Gut | MIT | Tests; dev only, not shipped |
"""

var _real_save_path: String


func before_each() -> void:
	_real_save_path = Settings.save_path
	Settings.save_path = TEST_PATH


func after_each() -> void:
	Settings.save_path = _real_save_path
	get_tree().paused = false
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_parse_credits_rows() -> void:
	var rows: Array[PackedStringArray] = MainMenu.parse_credits(CREDITS_SAMPLE)
	assert_eq(rows.size(), 2)
	assert_eq(rows[0][0], "Godot Engine")
	assert_eq(rows[0][2], "MIT")


func test_credits_text_skips_dev_only() -> void:
	var text: String = MainMenu.credits_bbcode(CREDITS_SAMPLE)
	assert_string_contains(text, "Godot Engine")
	assert_false(text.contains("GUT"), "dev-only rows are hidden")


func test_credits_file_parses() -> void:
	var rows: Array[PackedStringArray] = MainMenu.parse_credits(FileAccess.get_file_as_string("res://CREDITS.md"))
	assert_gt(rows.size(), 0)


func test_format_value() -> void:
	assert_eq(SettingsMenu.format_value(0.6, "%"), "60%")
	assert_eq(SettingsMenu.format_value(100.0, "%d°"), "100°")
	assert_eq(SettingsMenu.format_value(1.25, "%.2f×"), "1.25×")


func test_main_menu_builds_and_opens_settings() -> void:
	var menu: MainMenu = (load("res://game/ui/menus/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	add_child_autofree(menu)
	var settings: SettingsMenu = menu.get_node("SettingsMenu") as SettingsMenu
	assert_false(settings.visible)
	(menu.get_node("%SettingsButton") as Button).pressed.emit()
	assert_true(settings.visible)
	settings.close()
	assert_false(settings.visible)
	assert_true(FileAccess.file_exists(TEST_PATH), "closing settings saves")


func test_settings_menu_has_a_row_per_option() -> void:
	var menu: SettingsMenu = (load("res://game/ui/menus/settings_menu.tscn") as PackedScene).instantiate() as SettingsMenu
	add_child_autofree(menu)
	for option: String in ["master_volume", "music_enabled", "music_volume", "sfx_enabled", "sfx_volume",
			"mouse_sensitivity", "invert_y", "fov"]:
		assert_not_null(menu.find_child(option, true, false), option)


func test_settings_slider_changes_data_live() -> void:
	var saved: SettingsData = Settings.data
	Settings.data = saved.duplicate() as SettingsData
	var menu: SettingsMenu = (load("res://game/ui/menus/settings_menu.tscn") as PackedScene).instantiate() as SettingsMenu
	add_child_autofree(menu)
	menu.open()
	(menu.find_child("music_volume", true, false) as HSlider).value = 0.3
	assert_almost_eq(Settings.data.music_volume, 0.3, 0.001)
	(menu.find_child("music_enabled", true, false) as CheckButton).button_pressed = false
	assert_false(Settings.data.music_enabled)
	assert_false((menu.find_child("music_volume", true, false) as HSlider).editable, "slider greys out")
	Settings.data = saved
	Settings.apply()


func test_pause_menu_pauses_and_resumes() -> void:
	var pause: PauseMenu = (load("res://game/ui/menus/pause_menu.tscn") as PackedScene).instantiate() as PauseMenu
	add_child_autofree(pause)
	assert_true(ResourceLoader.exists(pause.main_menu_scene))
	assert_false(pause.is_paused())
	pause.pause()
	assert_true(get_tree().paused)
	assert_true(pause.is_paused())
	pause.resume()
	assert_false(get_tree().paused)
	assert_false(pause.is_paused())


func test_lives_text() -> void:
	assert_eq(GameOverMenu.lives_text(2), "2 lives left")
	assert_eq(GameOverMenu.lives_text(1), "1 life left")
	assert_eq(GameOverMenu.lives_text(0), "No lives left")


func test_stats_text() -> void:
	var text: String = GameOverMenu.stats_text(83.0, 41.25, 3)
	assert_string_contains(text, "1:23")
	assert_string_contains(text, "3 lives")
	assert_string_contains(text, "41.2")


func test_game_over_menu_shows_on_game_over() -> void:
	var menu: GameOverMenu = (load("res://game/ui/menus/game_over_menu.tscn") as PackedScene).instantiate() as GameOverMenu
	add_child_autofree(menu)
	assert_true(ResourceLoader.exists(menu.main_menu_scene))
	assert_false(menu.is_showing_game_over())
	Events.game_over.emit()
	assert_true(menu.is_showing_game_over())
	assert_true((menu.get_node("%NewGame") as Button).has_focus())


func test_format_duration() -> void:
	assert_eq(GameOverMenu.format_duration(0.0), "0:00")
	assert_eq(GameOverMenu.format_duration(83.7), "1:23")
	assert_eq(GameOverMenu.format_duration(600.0), "10:00")


func test_start_opens_map_select_with_a_card_per_map() -> void:
	var menu: MainMenu = (load("res://game/ui/menus/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	add_child_autofree(menu)
	var picker: MapSelect = menu.get_node("MapSelect") as MapSelect
	assert_false(picker.visible)
	(menu.get_node("%Start") as Button).pressed.emit()
	assert_true(picker.visible)
	assert_eq(picker.cards().size(), picker.catalog.maps.size())
	assert_true(picker.cards()[0].has_focus())
	picker.close()
	assert_false(picker.visible)


func test_picking_a_map_starts_leaving() -> void:
	var menu: MainMenu = (load("res://game/ui/menus/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	add_child_autofree(menu)
	var picker: MapSelect = menu.get_node("MapSelect") as MapSelect
	picker.open()
	watch_signals(picker)
	picker.cards()[1].pressed.emit()
	assert_signal_emitted(picker, "map_chosen")
	assert_true((menu.get_node("%Start") as Button).disabled, "menu locks while fading out")
