extends Node
## Session-wide state: lives left in the current game, and how long each life lasted
## (playtest target: median 20–40 s). A game is one run of N lives; the session spans every game.

## Lives started this session, including the current one.
var lives_this_session: int = 0
var current_life_time: float = 0.0
## Length of every finished life, in order.
var life_times: Array[float] = []
var is_alive: bool = false
## Lives remaining in the current game, counting the one being played.
var lives_left: int = 0
## Length of every finished life in the current game.
var game_life_times: Array[float] = []


func _process(delta: float) -> void:
	if is_alive:
		current_life_time += delta


## Starts a fresh game with `lives` lives. Session stats are kept.
func new_game(lives: int) -> void:
	lives_left = lives
	game_life_times.clear()
	is_alive = false


func is_game_over() -> bool:
	return lives_left <= 0 and not is_alive


## Total time survived across every life of the current game, s.
func game_survival_time() -> float:
	var total: float = 0.0
	for life: float in game_life_times:
		total += life
	return total


func best_life_this_game() -> float:
	if game_life_times.is_empty():
		return 0.0
	return game_life_times.max()


func start_life() -> void:
	lives_this_session += 1
	current_life_time = 0.0
	is_alive = true


func end_life() -> void:
	if not is_alive:
		return
	is_alive = false
	life_times.append(current_life_time)
	game_life_times.append(current_life_time)
	lives_left = maxi(lives_left - 1, 0)
	print("[life] #%d lasted %.1f s | median %.1f s over %d lives" % [
			lives_this_session, current_life_time, median_life_time(), life_times.size()])


func median_life_time() -> float:
	return median(life_times)


static func median(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	var middle: int = floori(sorted.size() / 2.0)
	if sorted.size() % 2 == 1:
		return sorted[middle]
	return (sorted[middle - 1] + sorted[middle]) * 0.5
