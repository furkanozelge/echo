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
const ONE_WAY_SCENE: PackedScene = preload("res://interactions/one_way_gate.tscn")
const LASER_SCENE: PackedScene = preload("res://hazards/timed_laser.tscn")
const MOVING_LASER_SCENE: PackedScene = preload("res://hazards/moving_laser.tscn")
const WINDOW_SCENE: PackedScene = preload("res://hazards/timed_window_gate.tscn")
const SENSOR_SCENE: PackedScene = preload("res://hazards/timed_sensor_gate.tscn")
const ROTATING_HAZARD_SCENE: PackedScene = preload("res://hazards/rotating_hazard.tscn")
const CYCLING_WALL_SCENE: PackedScene = preload("res://hazards/cycling_wall.tscn")
const MOVING_OBSTACLE_SCENE: PackedScene = preload("res://hazards/moving_obstacle.tscn")
const EXIT_SCENE: PackedScene = preload("res://interactions/exit.tscn")
const SYNC_NODE_SCENE: PackedScene = preload("res://interactions/sync_node.tscn")
const ROUTER_SCENE: PackedScene = preload("res://interactions/temporal_router.tscn")

@export var definition: LevelDefinition

var _doors: Array[Door] = []
var _door_gates: Array[Dictionary] = [] # index-aligned with _doors; Dictionary[Node, bool] (Plate/Toggle/EchoAnchor/SignalInverter source).
var _door: Door # convenience: first Door, for the common single-door case.
var _plate: PressurePlate # convenience: first Plate, for the common single-plate case.
var _plates: Array[PressurePlate] = [] # V5: index-aligned with definition.plates, for SignalInverter source lookup.
var _sensors: Array[TimedSensorGate] = [] # V5.1: index-aligned with definition.sensors, for TemporalRouter source lookup.
var _echo_anchors: Array[EchoAnchor] = [] # V5 new mechanic.

func _build_level() -> void:
	assert(definition != null, "DataLevelRunner requires a LevelDefinition")
	var errors := definition.validate()
	assert(errors.is_empty(), "Invalid LevelDefinition '%s': %s" % [definition.id, errors])

	loop_duration_ticks = definition.loop_duration_ticks
	spawn_position = definition.spawn_position
	echo_par = definition.echo_par
	level_id = definition.id
	challenge_max_echoes = definition.challenge_max_echoes
	challenge_no_death = definition.challenge_no_death
	loop_control_relevant = definition.loop_control_relevant

	_add_room_walls(definition.arena_rect)
	var full_bounds := definition.arena_rect
	for rect in definition.extra_walls:
		_add_wall(rect)
		full_bounds = full_bounds.merge(rect) # some levels (e.g. v3_l12) have alcove walls poking outside arena_rect.
	_frame_camera(full_bounds)

	_build_dividers_and_doors()
	_build_plates()
	_build_sensors() # before routers: a router may wrap a sensor as its source.
	_build_toggles()
	_build_echo_anchors()
	_build_signal_inverters()
	_build_sync_nodes()
	_build_routers()
	# V5: force each Door's condition-slot visualization to its real initial
	# state immediately — _update_door() previously only ran reactively
	# (first _on_gate_changed/_reset_gate call), which never happens before
	# a source first activates, since PressurePlate/ToggleSwitch.force_reset()
	# only emits `deactivated` if already active. Left every Door showing
	# ZERO required slots until first touched — the one moment a player most
	# needs to see "this needs 2 things," a real bug found via screenshot.
	for door_idx in _doors.size():
		_update_door(door_idx)
	_build_lasers()
	_build_moving_lasers()
	_build_windows()
	_build_one_ways()
	_build_rotating_hazards()
	_build_cycling_walls()
	_build_moving_obstacles()
	_build_exit()

func _build_dividers_and_doors() -> void:
	var arena := definition.arena_rect
	for divider in definition.dividers:
		var gap_center := arena.get_center().x + divider.gap_center_x_offset
		var gap_left := gap_center - divider.gap_width / 2.0
		var gap_right := gap_center + divider.gap_width / 2.0
		var divider_top := divider.y - WALL_THICKNESS / 2.0
		_add_wall(Rect2(arena.position.x, divider_top, gap_left - arena.position.x, WALL_THICKNESS))
		_add_wall(Rect2(gap_right, divider_top, arena.end.x - gap_right, WALL_THICKNESS))

		var door: Door = DOOR_SCENE.instantiate()
		door.size = Vector2(divider.gap_width, WALL_THICKNESS)
		door.position = Vector2(gap_center, divider.y)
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
		_plates.append(plate)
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
			_add_causal_link(plate.position, _doors[door_idx].position, plate)

func _build_toggles() -> void:
	var toggles: Array[ToggleSwitch] = []
	for toggle_def in definition.toggles:
		var toggle: ToggleSwitch = TOGGLE_SCENE.instantiate()
		toggle.position = toggle_def.position
		add_child(toggle)
		if not toggle_def.persistent: # PERSISTENT STATE EXPERIMENT: skip loop-boundary reset entirely.
			register_resettable(toggle.force_reset)
		toggles.append(toggle)

		for door_idx in toggle_def.controls_door_indices:
			_door_gates[door_idx][toggle] = false
			toggle.activated.connect(_on_gate_changed.bind(door_idx, toggle, true))
			toggle.deactivated.connect(_on_gate_changed.bind(door_idx, toggle, false))
			register_resettable(_reset_gate.bind(door_idx, toggle))
			_add_causal_link(toggle.position, _doors[door_idx].position, toggle)

	# ORDER wiring: a toggle with requires_before starts locked and stays
	# locked until every required sibling toggle is active. Event-driven so
	# it stays correct through any reset ordering — once every required
	# toggle has force_reset() back to inactive, this toggle relocks.
	for i in definition.toggles.size():
		var req: Array[int] = definition.toggles[i].requires_before
		if req.is_empty():
			continue
		var dependent := toggles[i]
		dependent.set_locked(true) # V5: direct field assignment bypassed the pin-retract animation setup.
		for req_idx in req:
			var required := toggles[req_idx]
			required.activated.connect(_recompute_lock.bind(dependent, toggles, req))
			required.deactivated.connect(_recompute_lock.bind(dependent, toggles, req))

func _recompute_lock(dependent: ToggleSwitch, all_toggles: Array[ToggleSwitch], required_indices: Array[int]) -> void:
	var all_active := true
	for idx in required_indices:
		if not all_toggles[idx].is_active:
			all_active = false
			break
	dependent.set_locked(not all_active)

## V5 new mechanic: same AND-gate wiring shape as _build_plates()/
## _build_toggles(), but EchoAnchor's own active state is driven by
## _recompute_echo_anchors() (called on commit/undo/restart), not by
## body_entered/area_entered — it has none.
func _build_echo_anchors() -> void:
	for anchor_def in definition.echo_anchors:
		var anchor := EchoAnchor.new()
		anchor.position = anchor_def.position
		if anchor_def.radius > 0.0:
			anchor.radius = anchor_def.radius
		add_child(anchor)
		_echo_anchors.append(anchor)

		for door_idx in anchor_def.controls_door_indices:
			_door_gates[door_idx][anchor] = false
			anchor.activated.connect(_on_gate_changed.bind(door_idx, anchor, true))
			anchor.deactivated.connect(_on_gate_changed.bind(door_idx, anchor, false))
			_add_causal_link(anchor.position, _doors[door_idx].position, anchor)
			# Deliberately NOT register_resettable(_reset_gate...): an
			# Anchor's state is a fact about committed_recordings, which
			# persist across loop boundaries within the same attempt —
			# recomputed explicitly in _recompute_echo_anchors(), not
			# blindly cleared to false every loop like occupancy-based
			# triggers.

## V5 new mechanic: SignalInverter wraps one Plate (by index) and mirrors
## the existing AND-gate wiring — it never touches Door/_update_door's
## own logic, it just looks like any other trigger to whatever it gates.
func _build_signal_inverters() -> void:
	for inv_def in definition.signal_inverters:
		if inv_def.source_plate_index < 0 or inv_def.source_plate_index >= _plates.size():
			continue
		var inverter := SignalInverter.new()
		inverter.position = inv_def.position
		add_child(inverter)
		inverter.attach_to_source(_plates[inv_def.source_plate_index])

		for door_idx in inv_def.controls_door_indices:
			_door_gates[door_idx][inverter] = inverter.is_active
			inverter.activated.connect(_on_gate_changed.bind(door_idx, inverter, true))
			inverter.deactivated.connect(_on_gate_changed.bind(door_idx, inverter, false))
			# Registered AFTER the source plate's own force_reset (build
			# order: _build_plates() runs before _build_signal_inverters()),
			# so by the time this runs the plate is already in its
			# post-reset state — force_reset() here recomputes directly
			# from that rather than assuming a signal fired.
			register_resettable(inverter.force_reset)
			_add_causal_link(inverter.position, _doors[door_idx].position, inverter)

## V5.1 new mechanic: same AND-gate wiring shape as the others. SyncNode
## needs the same per-tick driving Echoes/hazards already get (its window-
## expiry check is tick-driven, never a Timer) — register_hazard(), not
## register_resettable() for that part; force_reset() IS registered
## separately for the loop-boundary reset, same Toggle-like persistence
## pattern as EchoAnchor/SignalInverter.
func _build_sync_nodes() -> void:
	for sync_def in definition.sync_nodes:
		var sync: SyncNode = SYNC_NODE_SCENE.instantiate()
		sync.position = sync_def.position
		if sync_def.radius > 0.0:
			sync.radius = sync_def.radius
			var shape := CircleShape2D.new()
			shape.radius = sync_def.radius
			sync.get_node("CollisionShape2D").shape = shape
		if sync_def.tolerance_ticks > 0:
			sync.tolerance_ticks = sync_def.tolerance_ticks
		add_child(sync)
		register_hazard(sync)
		register_resettable(sync.force_reset)

		for door_idx in sync_def.controls_door_indices:
			_door_gates[door_idx][sync] = false
			sync.activated.connect(_on_gate_changed.bind(door_idx, sync, true))
			sync.deactivated.connect(_on_gate_changed.bind(door_idx, sync, false))
			_add_causal_link(sync.position, _doors[door_idx].position, sync)

## V5.1 new mechanic: TemporalRouter wraps a source Plate (same pattern
## as SignalInverter) and forwards its live state to whichever of two
## branches is currently selected. Each branch gets its own AND-gate
## wiring into `_door_gates`/_on_gate_changed, exactly like every other
## source — the router just has two independent "activated" identities
## (branch_a/branch_b) instead of one.
func _build_routers() -> void:
	for router_def in definition.routers:
		var use_sensor := router_def.source_sensor_index >= 0 and router_def.source_sensor_index < _sensors.size()
		var use_plate := router_def.source_plate_index >= 0 and router_def.source_plate_index < _plates.size()
		if not use_sensor and not use_plate:
			continue
		var router: TemporalRouter = ROUTER_SCENE.instantiate()
		router.position = router_def.position
		if router_def.radius > 0.0:
			router.radius = router_def.radius
			var shape := CircleShape2D.new()
			shape.radius = router_def.radius
			router.get_node("CollisionShape2D").shape = shape
		add_child(router)
		register_resettable(router.force_reset)
		if use_sensor:
			var sensor := _sensors[router_def.source_sensor_index]
			sensor.gate_opened.connect(router.on_source_changed.bind(true))
			sensor.gate_closed.connect(router.on_source_changed.bind(false))
		else:
			_plates[router_def.source_plate_index].activated.connect(router.on_source_changed.bind(true))
			_plates[router_def.source_plate_index].deactivated.connect(router.on_source_changed.bind(false))

		for door_idx in router_def.branch_a_door_indices:
			_door_gates[door_idx][router] = false
			router.branch_a_activated.connect(_on_gate_changed.bind(door_idx, router, true))
			router.branch_a_deactivated.connect(_on_gate_changed.bind(door_idx, router, false))
			_add_causal_link(router.position, _doors[door_idx].position, router, &"branch_a_activated")
		for door_idx in router_def.branch_b_door_indices:
			_door_gates[door_idx][router] = false
			router.branch_b_activated.connect(_on_gate_changed.bind(door_idx, router, true))
			router.branch_b_deactivated.connect(_on_gate_changed.bind(door_idx, router, false))
			_add_causal_link(router.position, _doors[door_idx].position, router, &"branch_b_activated")

## V5 Part: an EchoAnchor's active state is a fact about
## GameSession.committed_recordings, recomputed from scratch on every
## commit/undo/restart rather than tracked incrementally — matches the
## brief's own guidance ("Anchor state should derive from committed Echo
## final positions each loop... Undo last Echo: updates Anchor state
## immediately") and avoids bespoke incremental bookkeeping.
func _recompute_echo_anchors() -> void:
	for anchor in _echo_anchors:
		var found := false
		for recording in _session.committed_recordings:
			if recording.is_empty():
				continue
			if recording[recording.size() - 1].distance_to(anchor.position) <= anchor.radius:
				found = true
				break
		anchor.set_active_from_committed(found)

func _on_loop_committed(loop_index: int, recording: PackedVector2Array, was_manual: bool = false) -> void:
	super._on_loop_committed(loop_index, recording, was_manual)
	_recompute_echo_anchors()

func _on_echo_undone(removed_loop_index: int) -> void:
	super._on_echo_undone(removed_loop_index)
	_recompute_echo_anchors()

func _on_full_restarted() -> void:
	super._on_full_restarted()
	_recompute_echo_anchors()

func _on_gate_changed(door_idx: int, source: Node, active: bool) -> void:
	_door_gates[door_idx][source] = active
	_update_door(door_idx)

func _reset_gate(door_idx: int, source: Node) -> void:
	_door_gates[door_idx][source] = false
	_update_door(door_idx)

func _update_door(door_idx: int) -> void:
	var gate: Dictionary = _door_gates[door_idx]
	var is_or := door_idx < definition.door_logic.size() and definition.door_logic[door_idx] == 1
	var satisfied_count := 0
	for active in gate.values():
		if active:
			satisfied_count += 1
	var should_open: bool
	if is_or:
		should_open = satisfied_count > 0
	else:
		should_open = not gate.is_empty() and satisfied_count == gate.size()
	_doors[door_idx].set_open(should_open)
	_doors[door_idx].set_condition_state(gate.size(), satisfied_count, is_or) # V5 Phase 16-18.

## V5 Phase 3: one CausalLink per (trigger, door) pair, pulsing on the
## trigger's own `activated` signal — a second, independent connection
## alongside `_on_gate_changed`'s gameplay bookkeeping, never replacing it.
func _add_causal_link(from_point: Vector2, to_point: Vector2, source: Node, activated_signal: StringName = &"activated") -> void:
	var link := CausalLink.new()
	link.from_point = from_point
	link.to_point = to_point
	add_child(link)
	source.connect(activated_signal, link.pulse)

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

func _build_moving_lasers() -> void:
	for laser_def in definition.moving_lasers:
		var laser: MovingLaser = MOVING_LASER_SCENE.instantiate()
		laser.position = laser_def.position
		laser.travel_offset = laser_def.travel_offset
		laser.period_ticks = laser_def.period_ticks
		laser.beam_radius = laser_def.beam_radius
		laser.player_killed.connect(_session.die_and_retry)
		add_child(laser)
		register_hazard(laser) # position is a pure function of tick; no force_reset needed.

func _build_sensors() -> void:
	for sensor_def in definition.sensors:
		var sensor: TimedSensorGate = SENSOR_SCENE.instantiate()
		sensor.position = sensor_def.position
		sensor.sensor_offset = sensor_def.sensor_offset
		sensor.gate_size = sensor_def.gate_size
		sensor.delay_ticks = sensor_def.delay_ticks
		sensor.open_ticks = sensor_def.open_ticks
		sensor.actor_filter = sensor_def.actor_filter as TimedSensorGate.ActorFilter
		add_child(sensor)
		register_resettable(sensor.force_reset)
		register_hazard(sensor)
		_sensors.append(sensor)

func _build_one_ways() -> void:
	for one_way_def in definition.one_ways:
		var gate: OneWayGate = ONE_WAY_SCENE.instantiate()
		gate.position = one_way_def.position
		gate.size = one_way_def.size
		gate.passable_direction = one_way_def.passable_direction
		add_child(gate) # purely static geometry: no resettable, no hazard tick-driving.

func _build_rotating_hazards() -> void:
	for def in definition.rotating_hazards:
		var hazard: RotatingHazard = ROTATING_HAZARD_SCENE.instantiate()
		hazard.position = def.position
		hazard.arm_length = def.arm_length
		hazard.arm_width = def.arm_width
		hazard.arm_count = def.arm_count
		hazard.period_ticks = def.period_ticks
		hazard.player_killed.connect(_session.die_and_retry)
		add_child(hazard)
		register_hazard(hazard) # angle is a pure function of tick; no force_reset needed.

func _build_cycling_walls() -> void:
	for def in definition.cycling_walls:
		var wall: CyclingWall = CYCLING_WALL_SCENE.instantiate()
		wall.position = def.position
		wall.size = def.size
		wall.cycle_ticks = def.cycle_ticks
		wall.open_ticks = def.open_ticks
		wall.phase_offset_ticks = def.phase_offset_ticks
		add_child(wall)
		register_hazard(wall) # open/closed state is a pure function of tick; no force_reset needed.

func _build_moving_obstacles() -> void:
	for def in definition.moving_obstacles:
		var obstacle: MovingObstacle = MOVING_OBSTACLE_SCENE.instantiate()
		obstacle.position = def.position
		obstacle.travel_offset = def.travel_offset
		obstacle.period_ticks = def.period_ticks
		obstacle.size = def.size
		add_child(obstacle)
		register_hazard(obstacle) # position is a pure function of tick; no force_reset needed.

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
