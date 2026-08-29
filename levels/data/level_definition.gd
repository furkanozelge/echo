class_name LevelDefinition
extends Resource

## Typed data for one level, derived only from patterns L1-L10 actually
## demonstrate: a single room (+ optional obstacle walls), zero or more
## divider/Door pairs, Pressure Plates gating Doors, TimedLaser hazards,
## a spawn point, and an Exit. DataLevelRunner builds the whole level from
## this at runtime — no unique gameplay code needed for a level shaped
## like these ten.
##
## Deliberately does NOT model keys/enemies/boxes/moving platforms/
## collectibles/story — nothing L1-L10 needs.

@export var id: StringName = &""
@export var loop_duration_ticks: int = 480

@export var arena_rect: Rect2 = Rect2(90, 300, 900, 1500)
@export var extra_walls: Array[Rect2] = [] # standalone obstacles, e.g. L6.

@export var dividers: Array[LevelDivider] = [] # index-aligned with the Doors they create.
## Index-aligned with `dividers`/Doors. 0=AND (default, every gating
## source must be active), 1=OR (any one gating source is enough). Kept as
## a plain int rather than an enum Resource field so most levels (AND) never
## need to author anything here — array defaults to empty, treated as AND.
@export var door_logic: Array[int] = []
@export var plates: Array[LevelPlateDef] = []
@export var toggles: Array[LevelToggleDef] = [] # same AND-gate wiring as plates.
@export var lasers: Array[LevelLaserDef] = []
@export var moving_lasers: Array[LevelMovingLaserDef] = []
@export var windows: Array[LevelWindowDef] = [] # self-contained pad+gate, no divider/Door wiring.
@export var sensors: Array[LevelSensorDef] = [] # self-contained event-time gate, no divider/Door wiring.
@export var one_ways: Array[LevelOneWayDef] = [] # static directional walls, no reset state.
@export var rotating_hazards: Array[LevelRotatingHazardDef] = []
@export var cycling_walls: Array[LevelCyclingWallDef] = []
@export var moving_obstacles: Array[LevelMovingObstacleDef] = []
@export var echo_anchors: Array[LevelEchoAnchorDef] = [] # V5 new mechanic — same AND-gate wiring as plates/toggles.
@export var signal_inverters: Array[LevelSignalInverterDef] = [] # V5 new mechanic — inverted source for a Door.
@export var sync_nodes: Array[LevelSyncNodeDef] = [] # V5.1 new mechanic — Player+Echo arrive together.
@export var routers: Array[LevelRouterDef] = [] # V5.1 new mechanic — live switch routes a wrapped source's signal.
@export var relays: Array[LevelRelayDef] = [] # V7 — Delay/Pulse/XOR/Counter/Latch signal transformers.
@export var beacons: Array[LevelBeaconDef] = [] # V7 — free-running periodic pulse, the level's metronome.
@export var resonances: Array[LevelResonanceDef] = [] # V7 — needs N actors present simultaneously.
@export var conveyors: Array[LevelConveyorDef] = [] # V7 — deterministic directional push on the live Player.
@export var teleports: Array[LevelTeleportDef] = [] # V7 — one-directional pad, changes connectivity.

## V5 development-only difficulty metadata (Part AB) — never shown to
## players. 1-5, -1 = not authored/unrated. Purely descriptive; never
## read by gameplay or progression logic.
@export var reasoning_difficulty: int = -1
@export var execution_difficulty: int = -1
@export var temporal_depth: int = -1

## Optional level-specific challenges (Phase 5, breadth-pass-2): informational
## and NEVER gate normal progression. -1 / false = not authored for this level.
@export var challenge_max_echoes: int = -1
@export var challenge_no_death: bool = false

@export var spawn_position: Vector2 = Vector2.ZERO
@export var exit_position: Vector2 = Vector2.ZERO
@export var exit_requires_loop: bool = false # L2/L3: Exit inert until loop_index >= 1.
## Optional mastery target (Phase 13A): "can this be solved using N Echoes?"
## -1 = no par authored for this level; HUD/completion simply doesn't show one.
## Never gates progression — informational only.
@export var echo_par: int = -1

## V4.2 Phase 14 — End Loop is meaningless on a level with no cooperation
## (nothing gates on a committed Echo). Defaults true so every existing
## level keeps showing the control unchanged; only the movement tutorial
## sets this false.
@export var loop_control_relevant: bool = true

## Relay rules DataLevelRunner knows how to build. Kept here so an unknown
## mode is caught at author time by validate(), not as a silent no-op node.
const RELAY_MODES := ["delay", "pulse", "xor", "count", "latch"]

## Small, targeted development-time checks — not a generic validation
## framework. Returns a human-readable error per problem found; empty
## means the definition is structurally sound (says nothing about whether
## the puzzle is actually solvable).
func validate() -> Array[String]:
	var errors: Array[String] = []
	if String(id).is_empty():
		errors.append("id is empty")
	if loop_duration_ticks <= 0:
		errors.append("loop_duration_ticks must be positive, got %d" % loop_duration_ticks)
	if arena_rect.size.x <= 0.0 or arena_rect.size.y <= 0.0:
		errors.append("arena_rect must have positive size, got %s" % arena_rect.size)

	for i in dividers.size():
		var d: LevelDivider = dividers[i]
		if d.gap_width <= 0.0 or d.gap_width >= arena_rect.size.x:
			errors.append("divider[%d] gap_width %f is not within the arena width" % [i, d.gap_width])

	var door_count := dividers.size()
	for i in plates.size():
		var p: LevelPlateDef = plates[i]
		for door_idx in p.controls_door_indices:
			if door_idx < 0 or door_idx >= door_count:
				errors.append("plate[%d] references door index %d, but only %d door(s) exist" % [i, door_idx, door_count])

	for i in toggles.size():
		var tg: LevelToggleDef = toggles[i]
		for door_idx in tg.controls_door_indices:
			if door_idx < 0 or door_idx >= door_count:
				errors.append("toggle[%d] references door index %d, but only %d door(s) exist" % [i, door_idx, door_count])
		for req in tg.requires_before:
			if req < 0 or req >= toggles.size():
				errors.append("toggle[%d] requires_before references toggle index %d, but only %d toggle(s) exist" % [i, req, toggles.size()])
			elif req == i:
				errors.append("toggle[%d] requires_before references itself" % i)

	for i in door_logic.size():
		if door_logic[i] != 0 and door_logic[i] != 1:
			errors.append("door_logic[%d] must be 0 (AND) or 1 (OR), got %d" % [i, door_logic[i]])
	if door_logic.size() > dividers.size():
		errors.append("door_logic has %d entries but only %d door(s) exist" % [door_logic.size(), dividers.size()])

	for i in sensors.size():
		var s: LevelSensorDef = sensors[i]
		if s.delay_ticks < 0:
			errors.append("sensor[%d] delay_ticks must be non-negative, got %d" % [i, s.delay_ticks])
		if s.open_ticks <= 0:
			errors.append("sensor[%d] open_ticks must be positive, got %d" % [i, s.open_ticks])

	for i in moving_lasers.size():
		var m: LevelMovingLaserDef = moving_lasers[i]
		if m.period_ticks <= 0:
			errors.append("moving_laser[%d] period_ticks must be positive, got %d" % [i, m.period_ticks])

	for i in rotating_hazards.size():
		var rh: LevelRotatingHazardDef = rotating_hazards[i]
		if rh.period_ticks <= 0:
			errors.append("rotating_hazard[%d] period_ticks must be positive, got %d" % [i, rh.period_ticks])
		if rh.arm_count != 1 and rh.arm_count != 2:
			errors.append("rotating_hazard[%d] arm_count must be 1 or 2, got %d" % [i, rh.arm_count])

	for i in cycling_walls.size():
		var cw: LevelCyclingWallDef = cycling_walls[i]
		if cw.cycle_ticks <= 0:
			errors.append("cycling_wall[%d] cycle_ticks must be positive, got %d" % [i, cw.cycle_ticks])
		elif cw.open_ticks < 0 or cw.open_ticks > cw.cycle_ticks:
			errors.append("cycling_wall[%d] open_ticks must be within [0, cycle_ticks]" % i)

	for i in moving_obstacles.size():
		var mo: LevelMovingObstacleDef = moving_obstacles[i]
		if mo.period_ticks <= 0:
			errors.append("moving_obstacle[%d] period_ticks must be positive, got %d" % [i, mo.period_ticks])

	for i in windows.size():
		var w: LevelWindowDef = windows[i]
		if w.window_ticks <= 0:
			errors.append("window[%d] window_ticks must be positive, got %d" % [i, w.window_ticks])

	for i in relays.size():
		var rl: LevelRelayDef = relays[i]
		if not RELAY_MODES.has(rl.mode):
			errors.append("relay[%d] mode '%s' is not one of %s" % [i, rl.mode, RELAY_MODES])
		if rl.sources.is_empty():
			errors.append("relay[%d] has no source" % i)
		if rl.mode == "xor" and rl.sources.size() != 2:
			errors.append("relay[%d] mode 'xor' needs exactly 2 sources, got %d" % [i, rl.sources.size()])
		if (rl.mode == "delay" or rl.mode == "pulse") and rl.param_ticks <= 0:
			errors.append("relay[%d] mode '%s' needs a positive param_ticks" % [i, rl.mode])
		if rl.mode == "count" and rl.param_ticks < 1:
			errors.append("relay[%d] mode 'count' needs param_ticks >= 1 (the pulse count)" % i)
		for door_idx in rl.controls_door_indices:
			if door_idx < 0 or door_idx >= door_count:
				errors.append("relay[%d] references door index %d, but only %d door(s) exist" % [i, door_idx, door_count])

	for i in beacons.size():
		var bc: LevelBeaconDef = beacons[i]
		if bc.period_ticks <= 0:
			errors.append("beacon[%d] period_ticks must be positive, got %d" % [i, bc.period_ticks])
		elif bc.pulse_ticks <= 0 or bc.pulse_ticks >= bc.period_ticks:
			errors.append("beacon[%d] pulse_ticks must be within (0, period_ticks)" % i)

	for i in resonances.size():
		var rs: LevelResonanceDef = resonances[i]
		if rs.required_actors < 2:
			errors.append("resonance[%d] required_actors must be at least 2 (1 is just a Plate), got %d" % [i, rs.required_actors])
		for door_idx in rs.controls_door_indices:
			if door_idx < 0 or door_idx >= door_count:
				errors.append("resonance[%d] references door index %d, but only %d door(s) exist" % [i, door_idx, door_count])

	for i in conveyors.size():
		var cv: LevelConveyorDef = conveyors[i]
		if cv.push_direction == Vector2.ZERO:
			errors.append("conveyor[%d] push_direction must be non-zero" % i)
		if cv.size.x <= 0.0 or cv.size.y <= 0.0:
			errors.append("conveyor[%d] size must be positive, got %s" % [i, cv.size])

	for i in teleports.size():
		var tp: LevelTeleportDef = teleports[i]
		if tp.target_position == Vector2.ZERO:
			errors.append("teleport[%d] has no target_position" % i)
		if tp.radius <= 0.0:
			errors.append("teleport[%d] radius must be positive, got %f" % [i, tp.radius])
		if tp.position.distance_to(tp.target_position) < tp.radius * 2.0:
			errors.append("teleport[%d] target overlaps its own pad — the jump would be invisible" % i)

	for i in lasers.size():
		var l: LevelLaserDef = lasers[i]
		if l.cycle_ticks > 0:
			var safe: int = maxi(l.safe_ticks, 0)
			var warning: int = maxi(l.warning_ticks, 0)
			if safe + warning >= l.cycle_ticks:
				errors.append("laser[%d] safe_ticks + warning_ticks must be less than cycle_ticks" % i)

	return errors
