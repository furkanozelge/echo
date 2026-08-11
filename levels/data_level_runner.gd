class_name DataLevelRunner
extends LevelRunner

## M7 level pipeline: builds a level entirely from a typed LevelDefinition
## Resource — walls/dividers/Doors/Plates/lasers/Exit — instead of a
## per-level GDScript override. A normal new level (shaped like L1-L10) is
## authored as data/layout: set `definition` on this scene's exported
## Resource, nothing else. Levels needing genuinely unique behavior may
## still subclass LevelRunner directly, same as before this pipeline.

const PLATE_SCENE: PackedScene = preload("res://interactions/pressure_plate.tscn")
const TOGGLE_SCENE: PackedScene = preload("res://interactions/toggle_switch.tscn")
const DOOR_SCENE: PackedScene = preload("res://interactions/door.tscn")
const LASER_SCENE: PackedScene = preload("res://hazards/timed_laser.tscn")
const WINDOW_SCENE: PackedScene = preload("res://hazards/timed_window_gate.tscn")
const EXIT_SCENE: PackedScene = preload("res://interactions/exit.tscn")

@export var definition: LevelDefinition

var _doors: Array[Door] = []
var _door_gates: Array[Dictionary] = [] # index-aligned with _doors; Dictionary[Node, bool] (Plate or Toggle source).
var _door: Door # convenience: first Door, for the common single-door case.
var _plate: PressurePlate # convenience: first Plate, for the common single-plate case.

func _build_level() -> void:
	assert(definition != null, "DataLevelRunner requires a LevelDefinition")
	var errors := definition.validate()
	assert(errors.is_empty(), "Invalid LevelDefinition '%s': %s" % [definition.id, errors])

	loop_duration_ticks = definition.loop_duration_ticks
	spawn_position = definition.spawn_position

	_add_room_walls(definition.arena_rect)
	for rect in definition.extra_walls:
		_add_wall(rect)

	_build_dividers_and_doors()
	_build_plates()
	_build_toggles()
	_build_lasers()
	_build_windows()
	_build_exit()

func _build_dividers_and_doors() -> void:
	var arena := definition.arena_rect
	for divider in definition.dividers:
		var gap_left := arena.get_center().x - divider.gap_width / 2.0
		var gap_right := arena.get_center().x + divider.gap_width / 2.0
		var divider_top := divider.y - WALL_THICKNESS / 2.0
		_add_wall(Rect2(arena.position.x, divider_top, gap_left - arena.position.x, WALL_THICKNESS))
		_add_wall(Rect2(gap_right, divider_top, arena.end.x - gap_right, WALL_THICKNESS))

		var door: Door = DOOR_SCENE.instantiate()
		door.size = Vector2(divider.gap_width, WALL_THICKNESS)
		door.position = Vector2(arena.get_center().x, divider.y)
		add_child(door)
		register_resettable(door.set_open.bind(false))
		_doors.append(door)
		_door_gates.append({})
		if _door == null:
			_door = door

func _build_plates() -> void:
	for plate_def in definition.plates:
		var plate: PressurePlate = PLATE_SCENE.instantiate()
		plate.position = plate_def.position
		plate.actor_filter = plate_def.actor_filter as PressurePlate.ActorFilter
		add_child(plate)
		if _plate == null:
			_plate = plate
		if plate_def.radius > 0.0:
			plate.radius = plate_def.radius
			var shape := CircleShape2D.new() # fresh shape — never mutate the shared .tscn one.
			shape.radius = plate_def.radius
			plate.get_node("CollisionShape2D").shape = shape
		register_resettable(plate.force_reset)

		for door_idx in plate_def.controls_door_indices:
			_door_gates[door_idx][plate] = false
			plate.activated.connect(_on_gate_changed.bind(door_idx, plate, true))
			plate.deactivated.connect(_on_gate_changed.bind(door_idx, plate, false))
			register_resettable(_reset_gate.bind(door_idx, plate))

func _build_toggles() -> void:
	for toggle_def in definition.toggles:
		var toggle: ToggleSwitch = TOGGLE_SCENE.instantiate()
		toggle.position = toggle_def.position
		add_child(toggle)
		register_resettable(toggle.force_reset)

		for door_idx in toggle_def.controls_door_indices:
			_door_gates[door_idx][toggle] = false
			toggle.activated.connect(_on_gate_changed.bind(door_idx, toggle, true))
			toggle.deactivated.connect(_on_gate_changed.bind(door_idx, toggle, false))
			register_resettable(_reset_gate.bind(door_idx, toggle))

func _on_gate_changed(door_idx: int, source: Node, active: bool) -> void:
	_door_gates[door_idx][source] = active
	_update_door(door_idx)

func _reset_gate(door_idx: int, source: Node) -> void:
	_door_gates[door_idx][source] = false
	_update_door(door_idx)

func _update_door(door_idx: int) -> void:
	var gate: Dictionary = _door_gates[door_idx]
	var all_active := not gate.is_empty()
	for active in gate.values():
		if not active:
			all_active = false
			break
	_doors[door_idx].set_open(all_active)

func _build_lasers() -> void:
	for laser_def in definition.lasers:
		var laser: TimedLaser = LASER_SCENE.instantiate()
		laser.position = laser_def.position
		laser.beam_length = laser_def.beam_length if laser_def.beam_length > 0.0 else definition.arena_rect.size.x
		if laser_def.cycle_ticks > 0:
			laser.cycle_ticks = laser_def.cycle_ticks
		if laser_def.safe_ticks >= 0:
			laser.safe_ticks = laser_def.safe_ticks
		if laser_def.warning_ticks >= 0:
			laser.warning_ticks = laser_def.warning_ticks
		laser.player_killed.connect(_session.die_and_retry)
		add_child(laser)
		register_hazard(laser)

func _build_windows() -> void:
	for window_def in definition.windows:
		var window: TimedWindowGate = WINDOW_SCENE.instantiate()
		window.position = window_def.position
		window.pad_position = window_def.pad_offset
		window.gate_size = window_def.gate_size
		window.window_ticks = window_def.window_ticks
		add_child(window)
		register_resettable(window.force_reset)
		register_hazard(window) # needs the same per-tick driving Echoes/TimedLaser get.

func _build_exit() -> void:
	var exit_node: Exit = EXIT_SCENE.instantiate()
	exit_node.position = definition.exit_position
	if definition.exit_requires_loop:
		exit_node.player_reached.connect(_on_gated_exit_reached)
	else:
		exit_node.player_reached.connect(_session.complete_level)
	add_child(exit_node)

func _on_gated_exit_reached() -> void:
	if _session.loop_index >= 1:
		_session.complete_level()
