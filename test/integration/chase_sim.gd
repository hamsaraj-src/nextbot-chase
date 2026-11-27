extends Node
## Headless chase simulation (not a GUT test; real bodies, real time steps). Places a standing
## player in each zone, lets the director spawn the pack, and records how long until a catch,
## how many unstuck teleports happened and the longest stuck time.
##   "$GODOT" --headless --path . --fixed-fps 60 res://test/integration/chase_sim.tscn
## Exit code 1 if any scenario is never caught within TIMEOUT, or if a respawned player is caught
## again sooner than MIN_LIFE_AFTER_RESPAWN (the pack must not camp the spawn).

const GRAYBOX: String = "res://game/levels/graybox/graybox.tscn"
const BACKROOMS: String = "res://game/levels/backrooms/backrooms.tscn"
const GARAGE: String = "res://game/levels/garage/garage.tscn"
const VILLAGE: String = "res://game/levels/village/village.tscn"
const TIMEOUT: float = 30.0
const PHYSICS_DELTA: float = 1.0 / 60.0
## Frames to let the director spawn before optionally moving the pack.
const SETTLE_FRAMES: int = 4
## Pack is >= 25 m away after a respawn and moves 8.5 m/s, so a standing player lives ~3 s.
const MIN_LIFE_AFTER_RESPAWN: float = 2.0

const SCENARIOS: Array[Dictionary] = [
	{"name": "courtyard spawn", "player": Vector3(0, 0, 3)},
	{"name": "room A (doorway)", "player": Vector3(30, 0, -7.5)},
	{"name": "stair landing (stairs up)", "player": Vector3(12, 4, -3.5)},
	{"name": "balcony 2 north (ramp up)", "player": Vector3(0, 8, -8.5)},
	{"name": "loop passage", "player": Vector3(20, 0, 11.75)},
	{"name": "courtyard, pack on balcony 2 (drops)", "player": Vector3(0, 0, 0),
			"pack": Vector3(-3, 8, -8.5)},
	{"name": "courtyard, pack on balcony 1 (drops)", "player": Vector3(0, 0, 0),
			"pack": Vector3(-3, 4, 8.5)},
	{"name": "maze far corner", "player": Vector3(-45, 0, -20)},
	{"name": "room D (north hall)", "player": Vector3(18, 0, -20.5)},
	{"name": "respawn after catch at spawn", "player": Vector3(0, 0, 3), "respawn": true},
	{"name": "backrooms: spawn", "map": BACKROOMS, "player": Vector3(3, 0, 3)},
	{"name": "backrooms: south-west corner", "map": BACKROOMS, "player": Vector3(-27, 0, 27)},
	{"name": "backrooms: pillar hall", "map": BACKROOMS, "player": Vector3(15, 0, 9)},
	{"name": "garage: ground spawn", "map": GARAGE, "player": Vector3(4, 0, 2)},
	{"name": "garage: deck 1 (ramp up)", "map": GARAGE, "player": Vector3(10, 3.5, 10)},
	{"name": "garage: roof (two ramps up)", "map": GARAGE, "player": Vector3(4, 7, 4)},
	{"name": "garage: lot, pack on roof (drop)", "map": GARAGE, "player": Vector3(28, 0, 4),
			"pack": Vector3(20, 7, 0)},
	{"name": "village: plaza spawn", "map": VILLAGE, "player": Vector3(0, 0.06, 7)},
	{"name": "village: olive grove far corner", "map": VILLAGE, "player": Vector3(-56, 0, -26)},
	{"name": "village: church terrace (ramp up)", "map": VILLAGE, "player": Vector3(8, 3, -36)},
	{"name": "village: inside the open house", "map": VILLAGE, "player": Vector3(17.5, 0, 6.5)},
	{"name": "village: beach, pack in town (drop)", "map": VILLAGE, "player": Vector3(20, -2, 26),
			"pack": Vector3(20, 0, 15)},
]

var _failures: int = 0
var _caught_by: String = ""


func _ready() -> void:
	Events.player_caught.connect(_on_player_caught)
	_run_all.call_deferred()


func _run_all() -> void:
	for scenario: Dictionary in SCENARIOS:
		await _run(scenario)
	print("[sim] %s" % ("ALL PASSED" if _failures == 0 else "%d scenario check(s) FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _run(scenario: Dictionary) -> void:
	var level: Node3D = (load(scenario.get("map", GRAYBOX)) as PackedScene).instantiate() as Node3D
	add_child(level)
	var player: Player = level.get_node("Player") as Player
	player.global_position = scenario["player"]
	# Spawn checks need the camera to look somewhere sensible: face the level centre.
	player.look_at(Vector3(0, player.global_position.y, 0) if player.global_position.length() > 1.0
			else Vector3(0, 0, -10), Vector3.UP, true)
	player.rotation.x = 0.0
	player.rotation.z = 0.0
	var director: NextbotDirector = level.get_node("NextbotDirector") as NextbotDirector
	var unstuck_count: Array[int] = [0]
	director.child_entered_tree.connect(func(node: Node) -> void:
		var bot: Nextbot = node as Nextbot
		if bot:
			bot.unstuck_requested.connect(func(_b: Nextbot) -> void: unstuck_count[0] += 1))

	for _i: int in SETTLE_FRAMES:
		await get_tree().physics_frame
	if scenario.has("pack"):
		for bot: Node in get_tree().get_nodes_in_group("nextbots"):
			(bot as Nextbot).global_position = scenario["pack"]

	_caught_by = ""
	var elapsed: float = 0.0
	var max_stuck: float = 0.0
	while _caught_by.is_empty() and elapsed < TIMEOUT:
		await get_tree().physics_frame
		elapsed += PHYSICS_DELTA
		for node: Node in get_tree().get_nodes_in_group("nextbots"):
			max_stuck = maxf(max_stuck, (node as Nextbot).brain.stuck_time)

	if _caught_by.is_empty():
		_failures += 1
	elif scenario.get("respawn", false):
		await _check_respawn_safety()
	print("[sim] %-38s %s | unstuck teleports %d | longest stuck %.2f s" % [scenario["name"],
			"caught at %5.1f s by %s" % [elapsed, _caught_by] if not _caught_by.is_empty()
			else "NOT CAUGHT in %.0f s" % TIMEOUT, unstuck_count[0], max_stuck])
	level.queue_free()
	await get_tree().process_frame


## Regression: the pack used to crowd the body next to the spawn and re-catch every 0.0 s.
func _check_respawn_safety() -> void:
	await Events.player_respawned
	_caught_by = ""
	var life: float = 0.0
	while _caught_by.is_empty() and life < TIMEOUT:
		await get_tree().physics_frame
		life += PHYSICS_DELTA
	var safe: bool = life >= MIN_LIFE_AFTER_RESPAWN
	if not safe:
		_failures += 1
	print("[sim]   life after respawn %.1f s %s" % [life, "ok" if safe else "FAIL (spawn camped)"])


func _on_player_caught(bot: Node3D, _player: Node3D) -> void:
	_caught_by = (bot as Nextbot).data.display_name
