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
const RELAY_SCENE: PackedScene = preload("res://interactions/signal_relay.tscn")
const BEACON_SCENE: PackedScene = preload("res://interactions/temporal_beacon.tscn")
const RESONANCE_SCENE: PackedScene = preload("res://interactions/resonance_plate.tscn")
const FLOW_STRIP_SCENE: PackedScene = preload("res://interactions/flow_strip.tscn")
const TELEPORT_SCENE: PackedScene = preload("res://interactions/teleport_pad.tscn")

@export var definition: LevelDefinition

var _doors: Array[Door] = []
var _door_gates: Array[Dictionary] = [] # index-aligned with _doors; Dictionary[Node, bool] (Plate/Toggle/EchoAnchor/SignalInverter source).
var _door: Door # convenience: first Door, for the common single-door case.
var _plate: PressurePlate # convenience: first Plate, for the common single-plate case.
var _plates: Array[PressurePlate] = [] # V5: index-aligned with definition.plates, for SignalInverter source lookup.
var _sensors: Array[TimedSensorGate] = [] # V5.1: index-aligned with definition.sensors, for TemporalRouter source lookup.
var _echo_anchors: Array[EchoAnchor] = [] # V5 new mechanic.
## V7: index-aligned source tables, so a SignalRelay can address any of them
## by name ("plate:0", "beacon:1", "relay:2") instead of every new mechanic
## needing a bespoke wiring path into every other one.
var _toggles: Array[ToggleSwitch] = []
var _sync_nodes: Array[SyncNode] = []
var _beacons: Array[TemporalBeacon] = []
var _resonances: Array[ResonancePlate] = []
var _relays: Array[SignalRelay] = []
var _teleports: Array[TeleportPad] = []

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
	_build_beacons()
	_build_resonances()
	_build_relays()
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
	_build_conveyors()
	_build_teleports()
	_build_exit()

## Read-only accessor for dev tooling only (the headless campaign solver in
## dev_tools/verify_campaign_200.gd), kept deliberately narrow in the same
## spirit as LevelRunner.get_hazards(): one lookup by mechanic kind, returning
## the built nodes in the same order the LevelDefinition declares them, so a
## solution route can say "wait until door 1 is open" without the verifier
## needing to know how doors are wired.
func get_built(kind: String) -> Array:
	match kind:
		"door": return _doors
		"plate": return _plates
		"toggle": return _toggles
		"sensor": return _sensors
		"anchor": return _echo_anchors
		"sync": return _sync_nodes
		"beacon": return _beacons
		"resonance": return _resonances
		"relay": return _relays
		"teleport": return _teleports
	return []

## Wires one source's state changes into one Door's AND-gate slot.
##
## Godot compares Callables by their base method and object and IGNORES bound
## arguments, so connecting `_on_gate_changed.bind(0, src, true)` and then
## `_on_gate_changed.bind(1, src, true)` to the same signal makes the second
## connect() a no-op with an error — a single Plate could only ever gate the
## FIRST Door it listed. Giving every (source, door) pair its own lambda makes
## each connection distinct, which is what this wiring always assumed.
func _wire_source_to_door(source: Node, door_idx: int,
		on_name: StringName = &"activated", off_name: StringName = &"deactivated") -> void:
	source.connect(on_name, func() -> void: _on_gate_changed(door_idx, source, true))
	source.connect(off_name, func() -> void: _on_gate_changed(door_idx, source, false))

func _build_dividers_and_doors() -> void:
	var arena := definition.arena_rect
	for divider in definition.dividers:
		var gap_center := arena.get_center().x + divider.gap_center_x_offset
		var gap_left := gap_center - divider.gap_width / 2.0
		var gap_right := gap_center + divider.gap_width / 2.0
		var divider_top := divider.y - WALL_THICKNESS / 2.0
		_add_wall(Rect2(arena.position.x, divider_top, gap_left - arena.position.x, WALL_THICKNESS), true, false)
		_add_wall(Rect2(gap_right, divider_top, arena.end.x - gap_right, WALL_THICKNESS), false, true)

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
		_link_plate_to_nearest_wall(plate)
		register_resettable(plate.force_reset)

		for door_idx in plate_def.controls_door_indices:
			_door_gates[door_idx][plate] = false
			_wire_source_to_door(plate, door_idx)
			register_resettable(_reset_gate.bind(door_idx, plate))
			_add_causal_link(plate.position, _doors[door_idx].position, plate)

## V14: presentation-only — tells the Plate which direction/how far its
## nearest arena wall is so it can draw a decorative conduit toward it
## (see PressurePlate.wall_link_dir). Only links when reasonably close
## (the reference's Plate is set INTO a wall, not connected across half
## the room); never touches collision or plate_def.position.
const WALL_LINK_MAX_DIST := 260.0

func _link_plate_to_nearest_wall(plate: PressurePlate) -> void:
	var arena := definition.arena_rect
	var p := plate.position
	var dists := {
		Vector2.LEFT: p.x - arena.position.x,
		Vector2.RIGHT: arena.end.x - p.x,
		Vector2.UP: p.y - arena.position.y,
		Vector2.DOWN: arena.end.y - p.y,
	}
	var best_dir := Vector2.ZERO
	var best_dist := INF
	for dir in dists:
		var d: float = dists[dir]
		if d < best_dist:
			best_dist = d
			best_dir = dir
	var housing_reach := plate.radius * 1.62 * 0.94
	var conduit_len := best_dist - housing_reach
	if best_dist <= WALL_LINK_MAX_DIST and conduit_len > 4.0:
		plate.wall_link_dir = best_dir
		plate.wall_link_length = conduit_len

func _build_toggles() -> void:
	var toggles: Array[ToggleSwitch] = _toggles
	for toggle_def in definition.toggles:
		var toggle: ToggleSwitch = TOGGLE_SCENE.instantiate()
		toggle.position = toggle_def.position
		add_child(toggle)
		if not toggle_def.persistent: # PERSISTENT STATE EXPERIMENT: skip loop-boundary reset entirely.
			register_resettable(toggle.force_reset)
		toggles.append(toggle)

		for door_idx in toggle_def.controls_door_indices:
			_door_gates[door_idx][toggle] = false
			_wire_source_to_door(toggle, door_idx)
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
			_wire_source_to_door(anchor, door_idx)
			_add_causal_link(anchor.position, _doors[door_idx].position, anchor)
			# Deliberately NOT register_resettable(_reset_gate...): an
			# Anchor's state is a fact about committed_recordings, which
			# persist across loop boundaries within the same attempt —
			# recomputed explicitly in _recompute_echo_anchors(), not
			# blindly cleared to false every loop like occupancy-based
			# triggers.
			#
			# But the DOOR is reset shut at every boundary like any other, and
			# set_active_from_committed() is edge-triggered, so a satisfied
			# Anchor emits nothing and the Door would stay shut for every loop
			# after the one that satisfied it. Recomputing the Door here (after
			# _build_dividers_and_doors registered its close, so this runs
			# second) is what makes an Anchor usable across more than one loop.
			var anchor_door_idx: int = door_idx
			register_resettable(func() -> void: _update_door(anchor_door_idx))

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
			_wire_source_to_door(inverter, door_idx)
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
		_sync_nodes.append(sync)
		register_hazard(sync)
		register_resettable(sync.force_reset)

		for door_idx in sync_def.controls_door_indices:
			_door_gates[door_idx][sync] = false
			_wire_source_to_door(sync, door_idx)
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
			_wire_source_to_door(router, door_idx, &"branch_a_activated", &"branch_a_deactivated")
			_add_causal_link(router.position, _doors[door_idx].position, router, &"branch_a_activated")
		for door_idx in router_def.branch_b_door_indices:
			_door_gates[door_idx][router] = false
			_wire_source_to_door(router, door_idx, &"branch_b_activated", &"branch_b_deactivated")
			_add_causal_link(router.position, _doors[door_idx].position, router, &"branch_b_activated")

## V7 — Temporal Beacon: a source driven by the authoritative tick alone.
## Same AND-gate wiring as every other source, plus register_hazard() so its
## phase advances with the clock rather than a Timer.
func _build_beacons() -> void:
	for beacon_def in definition.beacons:
		var beacon: TemporalBeacon = BEACON_SCENE.instantiate()
		beacon.position = beacon_def.position
		beacon.period_ticks = beacon_def.period_ticks
		beacon.pulse_ticks = beacon_def.pulse_ticks
		beacon.phase_offset_ticks = beacon_def.phase_offset_ticks
		add_child(beacon)
		_beacons.append(beacon)
		register_hazard(beacon)
		register_resettable(beacon.force_reset)

		for door_idx in beacon_def.controls_door_indices:
			_door_gates[door_idx][beacon] = false
			_wire_source_to_door(beacon, door_idx)
			register_resettable(_reset_gate.bind(door_idx, beacon))
			_add_causal_link(beacon.position, _doors[door_idx].position, beacon)

## V7 — Resonance Plate: occupancy like a Plate, but counting actors, so the
## same reset contract applies (cleared at every loop boundary, re-established
## as actors re-enter).
func _build_resonances() -> void:
	for reso_def in definition.resonances:
		var reso: ResonancePlate = RESONANCE_SCENE.instantiate()
		reso.position = reso_def.position
		reso.required_actors = reso_def.required_actors
		add_child(reso)
		if reso_def.radius > 0.0:
			reso.set_radius(reso_def.radius)
		_resonances.append(reso)
		register_resettable(reso.force_reset)

		for door_idx in reso_def.controls_door_indices:
			_door_gates[door_idx][reso] = false
			_wire_source_to_door(reso, door_idx)
			register_resettable(_reset_gate.bind(door_idx, reso))
			_add_causal_link(reso.position, _doors[door_idx].position, reso)

## V7 — the signal-transformer family (Delay/Pulse/XOR/Counter/Latch).
##
## Built in two passes so a relay may read ANOTHER relay: every relay node
## exists before any source wiring is resolved. Without that, "relay:2" would
## depend on declaration order in the .tres, which is an authoring trap rather
## than a rule.
const RELAY_MODE_BY_NAME := {
	"delay": SignalRelay.Mode.DELAY, "pulse": SignalRelay.Mode.PULSE,
	"xor": SignalRelay.Mode.XOR, "count": SignalRelay.Mode.COUNT,
	"latch": SignalRelay.Mode.LATCH,
}

func _build_relays() -> void:
	for relay_def in definition.relays:
		var relay: SignalRelay = RELAY_SCENE.instantiate()
		relay.position = relay_def.position
		relay.mode = RELAY_MODE_BY_NAME.get(relay_def.mode, SignalRelay.Mode.DELAY)
		relay.param_ticks = relay_def.param_ticks
		relay.persistent = relay_def.persistent
		relay.configure_source_count(relay_def.sources.size())
		add_child(relay)
		_relays.append(relay)
		register_hazard(relay) # DELAY/PULSE resolve against the authoritative tick.
		register_resettable(relay.force_reset)

	for i in definition.relays.size():
		var def: LevelRelayDef = definition.relays[i]
		var relay: SignalRelay = _relays[i]
		for slot in def.sources.size():
			# An explicit lambda, not set_source_active.bind(slot): Callable.bind()
			# appends its arguments AFTER the ones supplied at call time, so
			# chaining .bind(slot) then .bind(true) would call
			# set_source_active(true, slot) with the pair reversed.
			var slot_index: int = slot
			_connect_source(def.sources[slot],
				func(active: bool) -> void: relay.set_source_active(slot_index, active))
		if not def.reset_source.is_empty():
			_connect_source(def.reset_source,
				func(active: bool) -> void: relay.set_reset_source_active(active))

		for door_idx in def.controls_door_indices:
			_door_gates[door_idx][relay] = false
			_wire_source_to_door(relay, door_idx)
			if def.persistent:
				# A persistent relay keeps its output across the boundary and so
				# emits nothing there. Clearing its gate slot would strand the
				# Door shut with no signal left to re-open it; instead the slot
				# survives and the Door is recomputed from it. Registered here,
				# after _build_dividers_and_doors() registered door.set_open(false),
				# so it runs second and wins.
				var persistent_door_idx: int = door_idx
				register_resettable(func() -> void: _update_door(persistent_door_idx))
			else:
				register_resettable(_reset_gate.bind(door_idx, relay))
			_add_causal_link(relay.position, _doors[door_idx].position, relay)

## Resolves a source reference like "plate:0" / "beacon:1" / "relay:2" and
## connects its state changes to `sink`, a Callable taking exactly one bool
## (true on activation, false on deactivation).
##
## One table rather than a chain of ifs at each call site: every mechanic that
## can act as a source registers here once, so wiring a NEW consumer never
## means touching every producer.
func _connect_source(ref: String, sink: Callable) -> void:
	var parts: PackedStringArray = ref.split(":")
	if parts.size() != 2:
		push_warning("Level '%s': malformed source reference '%s'" % [definition.id, ref])
		return
	var idx: int = parts[1].to_int()
	var table: Array = []
	# Sensors expose their state as gate_opened/gate_closed rather than
	# activated/deactivated, so they carry their own signal names.
	var on_name: StringName = &"activated"
	var off_name: StringName = &"deactivated"
	match parts[0]:
		"plate": table = _plates
		"toggle": table = _toggles
		"anchor": table = _echo_anchors
		"sync": table = _sync_nodes
		"beacon": table = _beacons
		"resonance": table = _resonances
		"relay": table = _relays
		"sensor":
			table = _sensors
			on_name = &"gate_opened"
			off_name = &"gate_closed"
		_:
			push_warning("Level '%s': unknown source kind in '%s'" % [definition.id, ref])
			return
	if idx < 0 or idx >= table.size():
		push_warning("Level '%s': source '%s' is out of range (%d available)" % [definition.id, ref, table.size()])
		return
	var node: Node = table[idx]
	node.connect(on_name, func() -> void: sink.call(true))
	node.connect(off_name, func() -> void: sink.call(false))

## V7 — Flow Strip: no gate wiring at all. It is not a source; it changes what
## movement COSTS, and the Player reads it directly (see PlayerController.
## apply_movement).
func _build_conveyors() -> void:
	for conv_def in definition.conveyors:
		var strip: FlowStrip = FLOW_STRIP_SCENE.instantiate()
		strip.position = conv_def.position
		strip.push_direction = conv_def.push_direction
		strip.strength = conv_def.strength
		add_child(strip)
		strip.set_size_and_shape(conv_def.size)
		register_resettable(strip.force_reset)

## V7 — Teleport Pad: like the Flow Strip it gates nothing; it changes
## connectivity. register_hazard() drives its cooldown off the authoritative
## tick, and any pad sitting at another pad's destination is suppressed on
## arrival so a landing can never immediately re-fire.
func _build_teleports() -> void:
	for tele_def in definition.teleports:
		var pad: TeleportPad = TELEPORT_SCENE.instantiate()
		pad.position = tele_def.position
		pad.target_position = tele_def.target_position
		pad.cooldown_ticks = tele_def.cooldown_ticks
		add_child(pad)
		pad.set_radius(tele_def.radius)
		_teleports.append(pad)
		register_hazard(pad)
		register_resettable(pad.force_reset)

	for pad in _teleports:
		pad.teleported.connect(_on_teleported)

func _on_teleported(_from_position: Vector2, to_position: Vector2) -> void:
	# Whichever pads the Player has just landed inside must not fire on the
	# same arrival — otherwise two pads facing each other trap the Player in a
	# ping-pong the level never authored.
	var tick: int = _session.clock.current_tick
	for pad in _teleports:
		if pad.position.distance_to(to_position) <= pad.radius:
			pad.suppress_until(tick + pad.cooldown_ticks)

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
		sensor.required_direction = sensor_def.required_direction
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
