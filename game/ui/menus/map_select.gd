class_name MapSelect
extends Control
## Map picker shown after Start Game: one card per map in the catalog (preview, name, blurb).
## Emits map_chosen with the picked MapInfo, or closed on Back / Esc.

signal map_chosen(map: MapInfo)
signal closed

const DIM_COLOR: Color = Color(0, 0, 0, 0.6)
const CARD_SIZE: Vector2 = Vector2(320, 0)
const PREVIEW_SIZE: Vector2 = Vector2(296, 166)
const TITLE_FONT_SIZE: int = 40
const CARD_TITLE_FONT_SIZE: int = 26
const CARD_TEXT_FONT_SIZE: int = 16
const CARD_TEXT_COLOR: Color = Color(0.62, 0.62, 0.66)
const CARD_MARGIN: int = 12
## Room under the preview for the map name and a three-line blurb, px.
const CARD_TEXT_HEIGHT: float = 140.0

@export var catalog: MapCatalog

var _cards: Array[Button] = []
var _back: Button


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
	visible = true
	if not _cards.is_empty():
		_cards[0].grab_focus()


func close() -> void:
	visible = false
	closed.emit()


func cards() -> Array[Button]:
	return _cards


func _build() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = DIM_COLOR
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	panel.add_child(column)

	var title: Label = Label.new()
	title.text = "CHOOSE A MAP"
	title.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	column.add_child(title)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	if catalog:
		for map: MapInfo in catalog.maps:
			var card: Button = _card(map)
			row.add_child(card)
			_cards.append(card)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(buttons)
	_back = Button.new()
	_back.name = "Back"
	_back.text = "Back"
	_back.pressed.connect(close)
	buttons.add_child(_back)


## A tall button holding the preview, the map name and its blurb.
func _card(map: MapInfo) -> Button:
	var card: Button = Button.new()
	card.name = String(map.id)
	card.custom_minimum_size = CARD_SIZE
	card.pressed.connect(func() -> void: map_chosen.emit(map))
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, CARD_MARGIN)
	card.add_child(margin)
	var stack: VBoxContainer = VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 8)
	margin.add_child(stack)

	var preview: TextureRect = TextureRect.new()
	preview.texture = map.preview
	preview.custom_minimum_size = PREVIEW_SIZE
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(preview)
	var name_label: Label = Label.new()
	name_label.text = map.title
	name_label.add_theme_font_size_override("font_size", CARD_TITLE_FONT_SIZE)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(name_label)
	var blurb: Label = Label.new()
	blurb.text = map.tagline
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.custom_minimum_size = Vector2(PREVIEW_SIZE.x, 0)
	blurb.add_theme_font_size_override("font_size", CARD_TEXT_FONT_SIZE)
	blurb.add_theme_color_override("font_color", CARD_TEXT_COLOR)
	blurb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(blurb)
	# The button sizes to its content: grow to fit the stack.
	card.custom_minimum_size.y = PREVIEW_SIZE.y + CARD_MARGIN * 2 + CARD_TEXT_HEIGHT
	return card
