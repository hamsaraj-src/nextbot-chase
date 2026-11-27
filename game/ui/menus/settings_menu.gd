class_name SettingsMenu
extends Control
## Settings overlay shared by the main menu and the pause menu. Rows are built from SettingsData
## (slider ranges come from its @export_range hints). Changes apply live; Back saves.

signal closed

const DIM_COLOR: Color = Color(0, 0, 0, 0.55)
const PANEL_MIN_SIZE: Vector2 = Vector2(680, 0)
const LIST_MIN_HEIGHT: float = 430.0
const SLIDER_MIN_WIDTH: float = 260.0
const VALUE_MIN_WIDTH: float = 76.0
const SECTION_COLOR: Color = Color(0.95, 0.18, 0.14)
const TITLE_FONT_SIZE: int = 40
const SECTION_FONT_SIZE: int = 16
const DISABLED_ALPHA: float = 0.35

## Option -> (label, value format). Format "%" shows 0..1 as a percentage.
const SLIDERS: Dictionary[String, Array] = {
	"master_volume": ["Master volume", "%"],
	"music_volume": ["Music volume", "%"],
	"sfx_volume": ["Sound effects volume", "%"],
	"mouse_sensitivity": ["Mouse sensitivity", "%.2f×"],
	"fov": ["Field of view", "%d°"],
}
const TOGGLES: Dictionary[String, String] = {
	"music_enabled": "Music",
	"sfx_enabled": "Sound effects",
	"invert_y": "Invert look up/down",
	"fullscreen": "Fullscreen",
	"vsync": "V-Sync",
	"camera_effects": "Lens & motion blur",
}
## Volume slider -> the toggle that mutes it (slider greys out when the toggle is off).
const SLIDER_ENABLED_BY: Dictionary[String, String] = {
	"music_volume": "music_enabled",
	"sfx_volume": "sfx_enabled",
}
## Section title -> options in display order. Desktop-only options are skipped on mobile.
const SECTIONS: Dictionary[String, Array] = {
	"AUDIO": ["master_volume", "music_enabled", "music_volume", "sfx_enabled", "sfx_volume"],
	"CONTROLS": ["mouse_sensitivity", "invert_y"],
	"DISPLAY": ["fov", "camera_effects", "fullscreen", "vsync"],
}
const DESKTOP_ONLY: Array[String] = ["fullscreen", "vsync"]

var _sliders: Dictionary[String, HSlider] = {}
var _value_labels: Dictionary[String, Label] = {}
var _toggles: Dictionary[String, CheckButton] = {}
var _row_labels: Dictionary[String, Label] = {}
var _back_button: Button
var _refreshing: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	_refresh()
	visible = true
	_back_button.grab_focus()


func close() -> void:
	Settings.save()
	visible = false
	closed.emit()


func _build() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = DIM_COLOR
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = PANEL_MIN_SIZE
	center.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	panel.add_child(column)

	var title: Label = Label.new()
	title.text = "SETTINGS"
	title.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	column.add_child(title)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, LIST_MIN_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	var is_desktop: bool = OS.has_feature("pc")
	for section: String in SECTIONS:
		_add_section(grid, section)
		for option: String in SECTIONS[section]:
			if option in DESKTOP_ONLY and not is_desktop:
				continue
			if SLIDERS.has(option):
				_add_slider(grid, option)
			else:
				_add_toggle(grid, option)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 12)
	column.add_child(buttons)
	var reset: Button = Button.new()
	reset.name = "Reset"
	reset.text = "Reset to defaults"
	reset.pressed.connect(_on_reset)
	buttons.add_child(reset)
	_back_button = Button.new()
	_back_button.name = "Back"
	_back_button.text = "Back"
	_back_button.pressed.connect(close)
	buttons.add_child(_back_button)


func _add_section(grid: GridContainer, title: String) -> void:
	var label: Label = Label.new()
	label.text = title
	label.add_theme_color_override("font_color", SECTION_COLOR)
	label.add_theme_font_size_override("font_size", SECTION_FONT_SIZE)
	grid.add_child(label)
	grid.add_child(Control.new())
	grid.add_child(Control.new())


func _add_slider(grid: GridContainer, option: String) -> void:
	var range_hint: Vector3 = SettingsData.option_range(option)
	_row_labels[option] = _row_label(grid, SLIDERS[option][0])
	var slider: HSlider = HSlider.new()
	slider.name = option
	slider.min_value = range_hint.x
	slider.max_value = range_hint.y
	slider.step = range_hint.z
	slider.custom_minimum_size = Vector2(SLIDER_MIN_WIDTH, 0)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(_on_slider_changed.bind(option))
	grid.add_child(slider)
	_sliders[option] = slider
	var value: Label = Label.new()
	value.custom_minimum_size = Vector2(VALUE_MIN_WIDTH, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(value)
	_value_labels[option] = value


func _add_toggle(grid: GridContainer, option: String) -> void:
	_row_labels[option] = _row_label(grid, TOGGLES[option])
	var toggle: CheckButton = CheckButton.new()
	toggle.name = option
	toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	toggle.toggled.connect(_on_toggled.bind(option))
	grid.add_child(toggle)
	_toggles[option] = toggle
	grid.add_child(Control.new())


func _row_label(grid: GridContainer, text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	grid.add_child(label)
	return label


func _refresh() -> void:
	_refreshing = true
	var data: SettingsData = Settings.data
	for option: String in _sliders:
		_sliders[option].value = data.get(option)
		_value_labels[option].text = format_value(data.get(option), SLIDERS[option][1])
	for option: String in _toggles:
		_toggles[option].button_pressed = data.get(option)
	for slider_option: String in SLIDER_ENABLED_BY:
		var enabled: bool = data.get(SLIDER_ENABLED_BY[slider_option])
		_sliders[slider_option].editable = enabled
		_sliders[slider_option].modulate.a = 1.0 if enabled else DISABLED_ALPHA
		_row_labels[slider_option].modulate.a = 1.0 if enabled else DISABLED_ALPHA
		_value_labels[slider_option].modulate.a = 1.0 if enabled else DISABLED_ALPHA
	_refreshing = false


static func format_value(value: float, value_format: String) -> String:
	if value_format == "%":
		return "%d%%" % roundi(value * 100.0)
	if value_format.contains("%d"):
		return value_format % roundi(value)
	return value_format % value


func _on_slider_changed(value: float, option: String) -> void:
	if _refreshing:
		return
	Settings.data.set(option, value)
	Settings.apply()
	_refresh()


func _on_toggled(pressed: bool, option: String) -> void:
	if _refreshing:
		return
	Settings.data.set(option, pressed)
	Settings.apply()
	_refresh()


func _on_reset() -> void:
	Settings.reset_to_defaults()
	_refresh()

