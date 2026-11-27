extends Node
## Session-wide state: lives and how long each lasted (playtest target: median 20–40 s).

## Lives started this session, including the current one.
var lives_this_session: int = 0
var current_life_time: float = 0.0
## Length of every finished life, in order.
var life_times: Array[float] = []
var is_alive: bool = false


func _process(delta: float) -> void:
	if is_alive:
		current_life_time += delta


func start_life() -> void:
	lives_this_session += 1
	current_life_time = 0.0
	is_alive = true


func end_life() -> void:
	if not is_alive:
		return
	is_alive = false
	life_times.append(current_life_time)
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
