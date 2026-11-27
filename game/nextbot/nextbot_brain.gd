class_name NextbotBrain
extends RefCounted
## Pure Nextbot state machine (no nodes, so it is unit-testable). The Nextbot node feeds it
## positions each physics tick and acts on `state`. See docs/reference/nextbot_ai_states.png.

enum State { SPAWN, CHASE, KILL, UNSTUCK, SEARCH }

signal state_changed(from: State, to: State)

var data: NextbotData
var state: State = State.SPAWN
var time_in_state: float = 0.0
## Where the target was last seen (Search walks here).
var last_seen_position: Vector3 = Vector3.ZERO
## Longest continuous no-progress time seen this state; for the debug overlay and sims.
var stuck_time: float = 0.0

var _repath_timer: float = 0.0
var _repath_due: bool = true
var _progress_anchor: Vector3 = Vector3.ZERO
var _has_progress_anchor: bool = false
var _time_without_sight: float = 0.0


func _init(bot_data: NextbotData) -> void:
	data = bot_data


## Advance one tick. `wants_to_move` is false when there is nothing to chase (target dead or
## already in reach), so standing still then never counts as stuck.
func update(delta: float, bot_position: Vector3, wants_to_move: bool, can_see_target: bool,
		target_position: Vector3) -> void:
	time_in_state += delta
	_tick_repath(delta)
	if can_see_target:
		last_seen_position = target_position
		_time_without_sight = 0.0
	else:
		_time_without_sight += delta

	match state:
		State.SPAWN:
			_change(State.CHASE)
		State.CHASE:
			_track_progress(delta, bot_position, wants_to_move)
			if stuck_time >= data.stuck_time_before_teleport:
				_change(State.UNSTUCK)
			elif data.can_lose_target and _time_without_sight >= data.lose_sight_time:
				_change(State.SEARCH)
		State.SEARCH:
			if can_see_target:
				_change(State.CHASE)
			else:
				_track_progress(delta, bot_position, wants_to_move)
				if stuck_time >= data.stuck_time_before_teleport:
					_change(State.UNSTUCK)
		State.KILL:
			if time_in_state >= data.kill_state_duration:
				_change(State.CHASE)
		State.UNSTUCK:
			pass  # Waits for finish_unstuck() after the director teleports the bot.


## The kill zone touched a living player. Returns true if this bot catches them.
func on_contact() -> bool:
	if state == State.CHASE or state == State.SEARCH:
		_change(State.KILL)
		return true
	return false


## Called after the bot has been teleported out of view.
func finish_unstuck() -> void:
	if state == State.UNSTUCK:
		_change(State.CHASE)


## True once per repath_interval (and right after any state change).
func consume_repath() -> bool:
	if _repath_due:
		_repath_due = false
		return true
	return false


func state_name() -> String:
	return State.keys()[state]


func _tick_repath(delta: float) -> void:
	_repath_timer -= delta
	if _repath_timer <= 0.0:
		_repath_due = true
		_repath_timer = data.repath_interval


func _track_progress(delta: float, bot_position: Vector3, wants_to_move: bool) -> void:
	var moved_far: bool = (not _has_progress_anchor
			or bot_position.distance_to(_progress_anchor) > data.stuck_progress_distance)
	if not wants_to_move or moved_far:
		_progress_anchor = bot_position
		_has_progress_anchor = true
		stuck_time = 0.0
	else:
		stuck_time += delta


func _change(to: State) -> void:
	var from: State = state
	state = to
	time_in_state = 0.0
	stuck_time = 0.0
	_has_progress_anchor = false
	_repath_due = true
	_repath_timer = data.repath_interval
	state_changed.emit(from, to)
