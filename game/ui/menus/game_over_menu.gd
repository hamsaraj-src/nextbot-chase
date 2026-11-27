class_name GameOverMenu
extends CanvasLayer
## Lives feedback without a HUD: a short notice near the top at the start ("RUN · 3 lives") and on each
## catch ("CAUGHT · 2 lives left"). When the last life's death cam ends (Events.game_over) it shows
## the game-over panel: time survived, then New Game, Main Menu or Quit (desktop only).

@export_file("*.tscn") var main_menu_scene: String
@export_group("Notice")
## Seconds the notice takes to appear, stays fully visible, and fades out.
@export var notice_fade_in: float = 0.15
@export var notice_hold: float = 1.2
## Shorter hold for the "RUN" notice at the start, so it is out of the way quickly.
@export var start_notice_hold: float = 0.6
@export var notice_fade_out: float = 0.6

var _notice_tween: Tween

@onready var _notice: Control = $Notice
@onready var _notice_title: Label = %NoticeTitle
@onready var _notice_subtitle: Label = %NoticeSubtitle
@onready var _panel: Control = $Panel
@onready var _stats: Label = %Stats
@onready var _new_game: Button = %NewGame
@onready var _main_menu: Button = %MainMenuButton
@onready var _quit: Button = %Quit


func _ready() -> void:
	_panel.visible = false
	_notice.modulate.a = 0.0
	Events.life_lost.connect(_on_life_lost)
	Events.game_over.connect(show_game_over)
	_new_game.pressed.connect(_on_new_game)
	_main_menu.pressed.connect(_on_main_menu)
	_quit.pressed.connect(get_tree().quit)
	_quit.visible = OS.has_feature("pc")
	Audio.wire_buttons(_panel)
	# Deferred so the death sequence has started the game and set the lives first.
	_show_start_notice.call_deferred()


func is_showing_game_over() -> bool:
	return _panel.visible


func show_game_over() -> void:
	if _notice_tween and _notice_tween.is_valid():
		_notice_tween.kill()
	_notice.modulate.a = 0.0
	_stats.text = stats_text(GameState.game_survival_time(), GameState.best_life_this_game(),
			GameState.game_life_times.size())
	_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_new_game.grab_focus()


func show_notice(title: String, subtitle: String, hold: float = -1.0) -> void:
	_notice_title.text = title
	_notice_subtitle.text = subtitle
	if _notice_tween and _notice_tween.is_valid():
		_notice_tween.kill()
	_notice_tween = create_tween()
	_notice_tween.tween_property(_notice, "modulate:a", 1.0, notice_fade_in)
	_notice_tween.tween_interval(notice_hold if hold < 0.0 else hold)
	_notice_tween.tween_property(_notice, "modulate:a", 0.0, notice_fade_out)


static func lives_text(lives_left: int) -> String:
	if lives_left <= 0:
		return "No lives left"
	if lives_left == 1:
		return "1 life left"
	return "%d lives left" % lives_left


static func stats_text(survived: float, best_life: float, lives_used: int) -> String:
	return "You survived %s over %d %s.\nLongest life %.1f s." % [
			format_duration(survived), lives_used, "life" if lives_used == 1 else "lives", best_life]


## "1:23" for a duration in seconds.
static func format_duration(seconds: float) -> String:
	var whole: int = floori(maxf(seconds, 0.0))
	return "%d:%02d" % [floori(whole / 60.0), whole % 60]


func _show_start_notice() -> void:
	var lives: int = GameState.lives_left
	show_notice("RUN", "%d %s" % [lives, "life" if lives == 1 else "lives"], start_notice_hold)


func _on_life_lost(lives_left: int) -> void:
	show_notice("CAUGHT", lives_text(lives_left))


func _on_new_game() -> void:
	get_tree().reload_current_scene()


func _on_main_menu() -> void:
	get_tree().change_scene_to_file(main_menu_scene)
