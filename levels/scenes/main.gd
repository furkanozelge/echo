extends Node2D

## Runs the M5 L1-L4 validation slice in order. Each level is a standalone
## LevelRunner scene; on completion this advances to the next one after a
## brief pause so the "Complete" HUD feedback is actually visible.
##
## This is NOT the M7 level pipeline (typed level Resources, stable level
## IDs, editor tooling) — it's the smallest structure that lets a handful
## of small prototype levels run in sequence without becoming four
## unrelated codebases. Do not grow this into a level-select/meta screen.

const LEVELS: Array[PackedScene] = [
	preload("res://levels/scenes/l1_movement.tscn"),
	preload("res://levels/scenes/l2_loop.tscn"),
	preload("res://levels/scenes/l3_observe_echo.tscn"),
	preload("res://levels/scenes/l4_first_cooperation.tscn"),
	preload("res://levels/scenes/l5_plate_timing.tscn"),
	preload("res://levels/scenes/l6_route_variation.tscn"),
	preload("res://levels/scenes/l7_simultaneous_intentions.tscn"),
	preload("res://levels/scenes/l8_two_echo.tscn"),
	preload("res://levels/scenes/l9_timed_laser.tscn"),
	preload("res://levels/scenes/l10_combination.tscn"),
]

const COMPLETION_PAUSE_SECONDS := 1.2

var _index: int = 0
var _current: Node = null

func _ready() -> void:
	_load_level(0)

func _load_level(index: int) -> void:
	_index = index
	if _current:
		_current.queue_free()
	_current = LEVELS[_index].instantiate()
	_current.level_finished.connect(_on_level_finished)
	add_child(_current)

func _on_level_finished() -> void:
	var next_index := _index + 1
	if next_index >= LEVELS.size():
		return # sequence complete; stay on the last level's own completion state.
	await get_tree().create_timer(COMPLETION_PAUSE_SECONDS).timeout
	_load_level(next_index)
