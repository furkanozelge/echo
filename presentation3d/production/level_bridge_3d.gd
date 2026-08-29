class_name LevelBridge3D
extends Node3D

## Production 2D -> 3D VISUAL ADAPTER. Reads the already-running,
## authoritative 2D gameplay tree (a LevelRunner/DataLevelRunner instance
## and its children) and drives a parallel `presentation3d` scene from it
## every frame. Never writes back to gameplay state, never owns timing —
## it is read-only. See presentation3d/visual_world_3d.gd for the
## hand-placed art-direction prototype this generalizes from.
##
## Deliberately finds its inputs by TYPE-SCANNING `level_runner`'s
## children (StaticBody2D+RectangleShape2D for walls, Door, PressurePlate,
## Exit, a CharacterBody2D for Player, EchoPlayback) rather than requiring
## new getters on LevelRunner — every one of those nodes is already a
## plain child of the level (see level_runner.gd/data_level_runner.gd),
## so this needs zero gameplay-code changes and works for ANY LevelRunner
## subclass, hand-coded or data-driven.
##
## Door/PressurePlate/Exit/EchoPlayback are matched by SCRIPT PATH, not
## `is Door`/`is PressurePlate`/etc — a typed reference to those classes
## from a script that (like this one) can load outside the normal main-
## scene boot order forces GDScript to eagerly compile them before
## autoloads (GameAudio/AppSettings) are registered, which they reference
## at parse time. This is the exact "Identifier not found: GameAudio"
## trap dev_tools/scripted_playthrough_capture.gd's docstring already
## diagnosed and worked around the same way — duck-typing via
## get_script().resource_path instead of a typed `is` check.

const WALL_THICKNESS := 28.0 # matches LevelRunner.WALL_THICKNESS.

const DOOR_SCRIPT := "res://interactions/door.gd"
const PLATE_SCRIPT := "res://interactions/pressure_plate.gd"
const EXIT_SCRIPT := "res://interactions/exit.gd"
const ECHO_SCRIPT := "res://timeline/echo_playback.gd"
const TOGGLE_SCRIPT := "res://interactions/toggle_switch.gd"
const LASER_SCRIPT := "res://hazards/timed_laser.gd"
const MOVING_LASER_SCRIPT := "res://hazards/moving_laser.gd"
const WINDOW_SCRIPT := "res://hazards/timed_window_gate.gd"
const SENSOR_SCRIPT := "res://hazards/timed_sensor_gate.gd"
const ROTATING_HAZARD_SCRIPT := "res://hazards/rotating_hazard.gd"
const CYCLING_WALL_SCRIPT := "res://hazards/cycling_wall.gd"
const MOVING_OBSTACLE_SCRIPT := "res://hazards/moving_obstacle.gd"
const ONE_WAY_SCRIPT := "res://interactions/one_way_gate.gd"
const ECHO_ANCHOR_SCRIPT := "res://interactions/echo_anchor.gd"
const SIGNAL_INVERTER_SCRIPT := "res://interactions/signal_inverter.gd"
const SYNC_NODE_SCRIPT := "res://interactions/sync_node.gd"
const ROUTER_SCRIPT := "res://interactions/temporal_router.gd"
# V7 mechanics. Without these branches the nodes render as NOTHING in
# production: bind() hides the 2D presentation, so a mechanic with only a
# _draw() is invisible to a real player.
const SIGNAL_RELAY_SCRIPT := "res://interactions/signal_relay.gd"
const TEMPORAL_BEACON_SCRIPT := "res://interactions/temporal_beacon.gd"
const RESONANCE_PLATE_SCRIPT := "res://interactions/resonance_plate.gd"
const FLOW_STRIP_SCRIPT := "res://interactions/flow_strip.gd"
const TELEPORT_PAD_SCRIPT := "res://interactions/teleport_pad.gd"

var _level_runner: Node
var _arena_rect: Rect2
var _arena_center_px: Vector2

var _player_node: CharacterBody2D
var _player_visual: Node3D
var _player_facing: float = 0.0 # last known yaw (radians); held when idle.
## Full product convergence pass — real root cause of "Player scale bump
## never actually changes anything on screen": _sync_player() below
## reassigns _player_visual.transform.basis every frame to a pure
## rotation matrix (tilt_basis * yaw_basis, both unscaled), which silently
## discards whatever scale Player3D.build()'s one-time `root.scale =
## Vector3.ONE * VISUAL_SCALE` had baked into that same basis. Captured
## once at build time and reapplied every frame instead of assuming the
## basis still remembers it.
var _player_base_scale: float = 1.0

## Character rebuild pass ("the Player reads like a dead blob, no motion
## life"): presentation-only spring/ease state for the Player's
## Presentation sub-node (see Player3D.build() — the child that already
## carries per-shape display_scale, separate from root's rotation/
## VISUAL_SCALE basis so this never touches the scale-preservation fix
## above). Root position/collision are untouched every frame; only this
## child's local basis gets a subtle squash-stretch + backward lean +
## spring-damped turn settle, so control stays exactly as precise as
## before while the body reads as alive rather than a rigid dropped token.
var _player_visual_yaw: float = 0.0 # spring-damped facing, distinct from the instant _player_facing.
var _player_yaw_velocity: float = 0.0
var _player_stretch: float = 0.0 # 0..MAX_STRETCH, eased toward a speed-driven target.
var _player_lean_deg: float = 0.0 # 0..MAX_LEAN_DEG, eased toward a speed-driven target (the "lag" itself is this easing delay).
var _player_shape_scale: float = 1.0 # cached display_scale_for_shape(), reapplied alongside the motion basis each frame.

var _echo_visuals: Dictionary = {} # Node (EchoPlayback) -> Node3D
var _plate_visuals: Dictionary = {} # Node (PressurePlate) -> Node3D (has "Actuator" child)
var _plate_press_t: Dictionary = {} # Node (PressurePlate) -> float 0..1 (visual press progress)
var _door_visuals: Dictionary = {} # Node (Door) -> Node3D (has "Shutter" child)
var _door_open_t: Dictionary = {} # Node (Door) -> float 0..1 (visual open progress)
var _door_shutter_base_x: Dictionary = {} # Node (Door) -> float (Shutter's closed-state local X)
var _exit_visual: Node3D
var _shell_size: Vector2
var _plate_positions: Array[Vector2] = []
var _door_positions: Array[Vector2] = []
var _exit_position_px: Vector2 = Vector2.INF
var _toggle_visuals: Dictionary = {} # Node (ToggleSwitch) -> Node3D (has "Pin" child)
var _toggle_t: Dictionary = {} # Node (ToggleSwitch) -> float 0..1 (visual rotation progress)

# --- Hazard/window/sensor/one-way rollout (V7) --------------------------
# _door_visuals/_door_open_t/_door_shutter_base_x above are deliberately
# reused (not duplicated) for CyclingWall, TimedWindowGate and
# TimedSensorGate: all four share the identical "Shutter" slide-open
# visual (Door3D.build), the identical `is_open` bool, and the identical
# lerp animation — see _build_slider()/_sync_doors() below. Anything
# needing MORE than the slider (a window's pad, a sensor's threshold
# posts) gets its own small dictionary alongside.
var _laser_visuals: Dictionary = {} # Node (TimedLaser) -> Node3D (has "Beam" CSGBox3D child)
var _laser_phase: Dictionary = {} # Node (TimedLaser) -> last-applied TimedLaser.Phase (int)
var _moving_laser_visuals: Dictionary = {} # Node (MovingLaser) -> {root, base_px: Vector2, orb: Node3D}
var _moving_obstacle_visuals: Dictionary = {} # Node (MovingObstacle) -> {root, base_px: Vector2, box: Node3D}
var _rotating_visuals: Dictionary = {} # Node (RotatingHazard) -> Node3D root (rotation.y driven directly)
var _window_pads: Dictionary = {} # Node (TimedWindowGate) -> Node3D ("PadGem")
var _sensor_posts: Dictionary = {} # Node (TimedSensorGate) -> Array[Node3D] (2 posts)

# --- Prototype-pool mechanics (V5/V5.1) ----------------------------------
# Not used by the live 26-level campaign (CampaignRegistryFinal) as of
# this rollout, but reachable via dev-mode Prototype Select — given the
# same production presentation rather than left showing legacy 2D there.
var _marker_visuals: Dictionary = {} # Node (EchoAnchor/SyncNode) -> Node3D (has "Fill" child)
var _marker_t: Dictionary = {} # Node -> float 0..1 (visual resolve progress)
var _relay_visuals: Dictionary = {} # Node (SignalRelay) -> Node3D (has "Glyph"/"Fill")
var _beacon_visuals: Dictionary = {} # Node (TemporalBeacon) -> Node3D (has "Hand"/"Core")
var _resonance_visuals: Dictionary = {} # Node (ResonancePlate) -> Node3D (has "Notches"/"Fill")
var _resonance_t: Dictionary = {} # Node (ResonancePlate) -> float 0..1
var _flow_visuals: Dictionary = {} # Node (FlowStrip) -> Node3D (has "Chevrons")
var _flow_scroll: Dictionary = {} # Node (FlowStrip) -> float, distance travelled
var _teleport_visuals: Dictionary = {} # Node (TeleportPad) -> Node3D (has "Rings")
var _seesaw_visuals: Dictionary = {} # Node (SignalInverter/TemporalRouter) -> Node3D (has "Beam" child)
var _seesaw_t: Dictionary = {} # Node -> float 0..1 (visual tilt progress)

const PRESS_SPEED := 10.0 # 1/seconds — visual-only lerp rate, not gameplay timing.
const DOOR_SPEED := 6.0

static func _has_script(node: Node, path: String) -> bool:
	var script: Script = node.get_script()
	return script != null and script.resource_path == path

## Reads `level_runner`'s current children once, builds the matching 3D
## scene, and hides the old 2D presentation (level_runner.visible = false
## — CanvasItem visibility only suppresses drawing; physics/signals/
## scripts/timers underneath are completely unaffected, so gameplay is
## untouched). Call after the level has finished `_build_level()`.
func bind(level_runner: Node) -> void:
	_level_runner = level_runner
	_arena_rect = _resolve_arena_rect(level_runner)
	_arena_center_px = _arena_rect.get_center()

	_shell_size = _presentation_shell_size(_arena_rect.size)
	add_child(Board3D.build(_shell_size, VisualWorld3D.BOARD_WALL_THICKNESS))

	for child in level_runner.get_children():
		# Script-path checks MUST come first: Door is itself a StaticBody2D
		# (see interactions/door.gd), so a naive `is StaticBody2D` check
		# ordered first would swallow every Door into a plain Wall3D box
		# and the dedicated Door3D branch below would never run.
		if _has_script(child, DOOR_SCRIPT):
			_build_door(child)
		elif _has_script(child, CYCLING_WALL_SCRIPT):
			_build_cycling_wall(child)
		elif _has_script(child, PLATE_SCRIPT):
			_build_plate(child)
		elif _has_script(child, TOGGLE_SCRIPT):
			_build_toggle(child)
		elif _has_script(child, EXIT_SCRIPT):
			_build_exit(child)
		elif _has_script(child, ECHO_SCRIPT):
			_build_echo(child)
		elif _has_script(child, LASER_SCRIPT):
			_build_laser(child)
		elif _has_script(child, MOVING_LASER_SCRIPT):
			_build_moving_laser(child)
		elif _has_script(child, WINDOW_SCRIPT):
			_build_window(child)
		elif _has_script(child, SENSOR_SCRIPT):
			_build_sensor(child)
		elif _has_script(child, ROTATING_HAZARD_SCRIPT):
			_build_rotating_hazard(child)
		elif _has_script(child, MOVING_OBSTACLE_SCRIPT):
			_build_moving_obstacle(child)
		elif _has_script(child, ONE_WAY_SCRIPT):
			_build_one_way(child)
		elif _has_script(child, ECHO_ANCHOR_SCRIPT) or _has_script(child, SYNC_NODE_SCRIPT):
			_build_marker(child)
		elif _has_script(child, SIGNAL_INVERTER_SCRIPT) or _has_script(child, ROUTER_SCRIPT):
			_build_seesaw(child)
		elif _has_script(child, SIGNAL_RELAY_SCRIPT):
			_build_relay(child)
		elif _has_script(child, TEMPORAL_BEACON_SCRIPT):
			_build_beacon(child)
		elif _has_script(child, RESONANCE_PLATE_SCRIPT):
			_build_resonance(child)
		elif _has_script(child, FLOW_STRIP_SCRIPT):
			_build_flow_strip(child)
		elif _has_script(child, TELEPORT_PAD_SCRIPT):
			_build_teleport(child)
		elif child is StaticBody2D:
			_maybe_build_wall(child)
		elif child is CharacterBody2D:
			_build_player(child)

	_build_plate_bays()
	_build_grooves()

	level_runner.visible = false # hide old 2D presentation; gameplay logic keeps running.

func get_arena_rect() -> Rect2:
	return _arena_rect

## Size the camera should frame — the presentation shell, not the raw
## arena, so production gets the same generous margins as the hero.
func get_shell_size() -> Vector2:
	return _shell_size

## Converts a 2D world position (px) into this bridge's own local 3D
## space — the same `pos - _arena_center_px` -> `Geo3DUtils.point_to_3d`
## conversion every _sync_*()/_build_*() method already repeats inline,
## exposed so one-shot transient effects (e.g. DeathBurst3D) spawned from
## outside this file don't need `_arena_center_px` made public just for
## this one calculation.
func world_to_local_3d(pos_px: Vector2, elevation: float = Board3D.floor_top_y) -> Vector3:
	return Geo3DUtils.point_to_3d(pos_px - _arena_center_px, elevation)

## The visual shell may be LARGER than the playable arena.
##
## Production levels come in whatever aspect their puzzle needs (l4's
## arena is 0.60 wide/tall); the target's FINISHED BOARD (interior shell
## plus the wall thickness Board3D adds outside it) measures 0.497 wide/
## tall (dark-pixel bounding box on the reference image) — solving
## backward through Board3D's own wall padding for L4's fixed 900px-wide
## arena gives a shell-only aspect of ~0.476, not 0.515 (which undershot
## the target's actual on-screen board proportions once camera framing
## was re-measured against a real render). A board much squatter than
## this loses the tall-slab elegance no amount of material work
## recovers. Padding the shell — never the arena — pulls the visual
## proportion toward the target while every gameplay position stays
## exactly where the 2D simulation put it. Padding is symmetric, so the
## arena stays centred and nothing shifts.
const TARGET_SHELL_ASPECT := 0.476
const MAX_SHELL_PAD_RATIO := 0.22 # cap, so a wide level is not stretched absurdly.

func _presentation_shell_size(arena_size: Vector2) -> Vector2:
	var aspect: float = arena_size.x / arena_size.y
	if aspect <= TARGET_SHELL_ASPECT:
		return arena_size
	# Too wide: grow height toward the target aspect.
	var wanted_h: float = arena_size.x / TARGET_SHELL_ASPECT
	var max_h: float = arena_size.y * (1.0 + MAX_SHELL_PAD_RATIO * 2.0)
	return Vector2(arena_size.x, minf(wanted_h, max_h))

func _resolve_arena_rect(level_runner: Node) -> Rect2:
	if "definition" in level_runner and level_runner.definition != null:
		return level_runner.definition.arena_rect
	# Fallback for hand-coded (non-data-driven) LevelRunner subclasses:
	# derive bounds from the union of every wall rect actually built.
	var bounds := Rect2()
	var first := true
	for child in level_runner.get_children():
		if child is StaticBody2D:
			var rect_v: Variant = _wall_rect(child)
			if rect_v == null:
				continue
			var rect: Rect2 = rect_v
			if first:
				bounds = rect
				first = false
			else:
				bounds = bounds.merge(rect)
	return bounds.grow(-WALL_THICKNESS) if not first else Rect2(0, 0, 900, 1500)

func _wall_rect(body: StaticBody2D) -> Variant:
	for grandchild in body.get_children():
		if grandchild is CollisionShape2D and grandchild.shape is RectangleShape2D:
			var size: Vector2 = grandchild.shape.size
			return Rect2(body.position - size * 0.5, size)
	return null

## Board3D's shell already represents the arena perimeter — skip wall
## bodies that ARE that perimeter (built by LevelRunner's own
## _add_room_walls) and only generate Wall3D for genuinely interior
## geometry (dividers, extra_walls, plate-bay walls, etc). A perimeter
## wall spans the arena's FULL width or height edge-to-edge; a divider
## segment merely touches one edge but is interrupted by its door gap, so
## "touches the boundary" alone (e.g. a plain shrunk-rect containment
## check) misclassifies it — must check full-span, not mere contact.
func _is_perimeter_wall(rect: Rect2) -> bool:
	var eps := 0.5
	var spans_full_width := rect.position.x <= _arena_rect.position.x + eps and rect.end.x >= _arena_rect.end.x - eps
	var spans_full_height := rect.position.y <= _arena_rect.position.y + eps and rect.end.y >= _arena_rect.end.y - eps
	return spans_full_width or spans_full_height

func _maybe_build_wall(body: StaticBody2D) -> void:
	var rect_v: Variant = _wall_rect(body)
	if rect_v == null:
		return
	var rect: Rect2 = rect_v
	if not _is_perimeter_wall(rect):
		add_child(Wall3D.build(rect.size, rect.get_center() - _arena_center_px))

func _build_door(door: Node) -> void:
	var visual := Door3D.build(door.size)
	_register_slider(door, visual)
	_door_positions.append(door.position)

## CyclingWall shares Door's exact slide-open visual and `is_open` field
## (see the _door_* dictionaries' docstring above) — the only difference
## is it has no divider architecture around it, since it IS the wall.
func _build_cycling_wall(wall: Node) -> void:
	var visual := Door3D.build(wall.size)
	_register_slider(wall, visual)

## Shared by Door, CyclingWall, and the "Shutter" gate half of
## WindowGate3D/SensorGate3D — all four are `is_open` + a "Shutter" child
## animated the same way by _sync_doors().
func _register_slider(node: Node, visual: Node3D) -> void:
	visual.position = Geo3DUtils.point_to_3d(node.position - _arena_center_px, Board3D.floor_top_y)
	add_child(visual)
	_door_visuals[node] = visual
	_door_open_t[node] = 1.0 if node.is_open else 0.0
	_door_shutter_base_x[node] = visual.get_node("Shutter").position.x

func _build_plate(plate: Node) -> void:
	var visual := Plate3D.build(plate.radius)
	visual.position = Geo3DUtils.point_to_3d(plate.position - _arena_center_px, Board3D.floor_top_y)
	add_child(visual)
	_plate_visuals[plate] = visual
	_plate_positions.append(plate.position)
	_plate_press_t[plate] = 1.0 if plate.is_active else 0.0

func _build_toggle(toggle: Node) -> void:
	var visual := Toggle3D.build(toggle.radius)
	visual.position = Geo3DUtils.point_to_3d(toggle.position - _arena_center_px, Board3D.floor_top_y)
	add_child(visual)
	_toggle_visuals[toggle] = visual
	_toggle_t[toggle] = 1.0 if toggle.is_active else 0.0

func _build_laser(laser: Node) -> void:
	var visual := TimedLaser3D.build(laser.beam_length, laser.beam_width)
	visual.position = Geo3DUtils.point_to_3d(laser.position - _arena_center_px, Board3D.floor_top_y)
	visual.rotation.y = -laser.rotation # static per-level authoring, read once.
	add_child(visual)
	_laser_visuals[laser] = visual
	_laser_phase[laser] = -1 # forces the first _sync_lasers() tick to apply a material.

func _build_moving_laser(laser: Node) -> void:
	var base_px: Vector2 = laser.position # read at bind time, before any set_tick() moves it.
	var visual := MovingLaser3D.build(laser.travel_offset, laser.beam_radius)
	visual.position = Geo3DUtils.point_to_3d(base_px - _arena_center_px, Board3D.floor_top_y)
	visual.rotation.y = -laser.rotation
	add_child(visual)
	_moving_laser_visuals[laser] = {"root": visual, "base_px": base_px, "orb": visual.get_node("Carriage")}

func _build_window(window: Node) -> void:
	var visual := WindowGate3D.build(window.gate_size, window.pad_position, window.pad_radius)
	_register_slider(window, visual)
	_window_pads[window] = {
		"node": visual.get_node("Pad/PadGem"),
		"on": Materials3D.bronze(), "off": Materials3D.pad_dormant(),
	}

func _build_sensor(sensor: Node) -> void:
	var visual := SensorGate3D.build(sensor.gate_size, sensor.sensor_offset, sensor.sensor_radius)
	_register_slider(sensor, visual)
	_sensor_posts[sensor] = {
		"nodes": [visual.get_node("Sensor/SensorPostL"), visual.get_node("Sensor/SensorPostR")],
		"on": Materials3D.bronze(), "off": Materials3D.pad_dormant(),
	}

func _build_rotating_hazard(hazard: Node) -> void:
	var visual := RotatingHazard3D.build(hazard.arm_length, hazard.arm_width, hazard.arm_count)
	visual.position = Geo3DUtils.point_to_3d(hazard.position - _arena_center_px, Board3D.floor_top_y)
	add_child(visual)
	_rotating_visuals[hazard] = visual

func _build_moving_obstacle(obstacle: Node) -> void:
	var base_px: Vector2 = obstacle.position # read at bind time, before any set_tick() moves it.
	var visual := MovingObstacle3D.build(obstacle.travel_offset, obstacle.size)
	# Elevation 0, not floor_top_y: MovingObstacle3D's "Box" child is a
	# Wall3D instance, whose own root position already bakes in
	# Board3D.floor_y (see Wall3D.build) — stacking floor_top_y here too
	# would double-elevate it.
	visual.position = Geo3DUtils.point_to_3d(base_px - _arena_center_px, 0.0)
	add_child(visual)
	_moving_obstacle_visuals[obstacle] = {"root": visual, "base_px": base_px, "box": visual.get_node("Box")}

func _build_one_way(gate: Node) -> void:
	var visual := OneWayGate3D.build(gate.size, gate.passable_direction)
	# Elevation 0 — same reasoning as _build_moving_obstacle(): the nested
	# Wall3D child already carries Board3D.floor_y in its own position.
	visual.position = Geo3DUtils.point_to_3d(gate.position - _arena_center_px, 0.0)
	add_child(visual) # purely static — no dynamic state to sync, same as the 2D layer.

## EchoAnchor and SyncNode share is_active + TemporalMarker3D's "Fill"
## resolve-in animation.
func _build_marker(node: Node) -> void:
	var radius: float = node.radius if "radius" in node else 42.0
	var visual := TemporalMarker3D.build(radius)
	visual.position = Geo3DUtils.point_to_3d(node.position - _arena_center_px, Board3D.floor_top_y)
	add_child(visual)
	_marker_visuals[node] = visual
	_marker_t[node] = 1.0 if node.is_active else 0.0

## SignalInverter and TemporalRouter share a two-position bronze beam.
## TemporalRouter has no `is_active` (its state is branch_a_selected) and
## SignalInverter has no exported `radius` (only a private RADIUS=26.0
## constant) — a bare `SignalInverter.RADIUS` reference here would force
## GDScript to eagerly resolve interactions/signal_inverter.gd (which
## touches GameAudio at parse time), the exact autoload-ordering trap
## this whole file's script-path-not-`is`-check discipline exists to
## avoid — so the fallback is a plain literal instead.
func _build_seesaw(node: Node) -> void:
	var radius: float = node.radius if "radius" in node else 26.0
	var visual := SeesawSwitch3D.build(radius)
	visual.position = Geo3DUtils.point_to_3d(node.position - _arena_center_px, Board3D.floor_top_y)
	add_child(visual)
	_seesaw_visuals[node] = visual
	_seesaw_t[node] = 1.0 if _seesaw_active(node) else 0.0

func _seesaw_active(node: Node) -> bool:
	return node.branch_a_selected if "branch_a_selected" in node else node.is_active

## V7 builders. Each mirrors the established shape: build once from the
## gameplay node's own exported configuration, register it, and let the
## matching _sync_*() drive the one or two parts that move.
func _build_relay(node: Node) -> void:
	var visual := SignalRelay3D.build(int(node.mode), int(node.param_ticks))
	visual.position = Geo3DUtils.point_to_3d(node.position - _arena_center_px, Board3D.floor_top_y)
	add_child(visual)
	_relay_visuals[node] = visual

func _build_beacon(node: Node) -> void:
	var visual := TemporalBeacon3D.build()
	visual.position = Geo3DUtils.point_to_3d(node.position - _arena_center_px, Board3D.floor_top_y)
	add_child(visual)
	_beacon_visuals[node] = visual

func _build_resonance(node: Node) -> void:
	var visual := ResonancePlate3D.build(node.radius, int(node.required_actors))
	visual.position = Geo3DUtils.point_to_3d(node.position - _arena_center_px, Board3D.floor_top_y)
	add_child(visual)
	_resonance_visuals[node] = visual
	_resonance_t[node] = 1.0 if node.is_active else 0.0

func _build_flow_strip(node: Node) -> void:
	var visual := FlowStrip3D.build(node.size, node.push_direction)
	visual.position = Geo3DUtils.point_to_3d(node.position - _arena_center_px, Board3D.floor_top_y)
	add_child(visual)
	_flow_visuals[node] = visual
	_flow_scroll[node] = 0.0

func _build_teleport(node: Node) -> void:
	var visual := TeleportPad3D.build(node.radius, node.target_position - node.position)
	visual.position = Geo3DUtils.point_to_3d(node.position - _arena_center_px, Board3D.floor_top_y)
	add_child(visual)
	_teleport_visuals[node] = visual

func _build_exit(exit_node: Node) -> void:
	var visual := Exit3D.build(exit_node.radius)
	visual.position = Geo3DUtils.point_to_3d(exit_node.position - _arena_center_px, Board3D.floor_top_y)
	add_child(visual)
	_exit_visual = visual
	_exit_position_px = exit_node.position

## Presentation-only architecture around each Plate.
##
## The target seats its Plate in a C-shaped pocket carved out of the
## board; a real level just drops the Plate on open floor, which is what
## made production look bare next to the hero. Geometry and proportions
## live in PlateBay3D so hero and production cannot diverge — an earlier
## bespoke version here ran its legs all the way to the arena edge and
## produced long shelves instead of a compact alcove.

func _build_plate_bays() -> void:
	for plate_pos in _plate_positions:
		# A pocket only reads if its back wall is genuinely near existing
		# architecture; a Plate marooned mid-floor is left alone rather
		# than given an alcove floating in open space.
		var to_edge: float = min(
			min(plate_pos.x - _arena_rect.position.x, _arena_rect.end.x - plate_pos.x),
			min(plate_pos.y - _arena_rect.position.y, _arena_rect.end.y - plate_pos.y))
		if to_edge > _arena_rect.size.x * 0.42:
			continue
		PlateBay3D.build(self, plate_pos, _arena_rect,
			PlateBay3D.facing_for(plate_pos, _arena_rect),
			WALL_THICKNESS, _arena_center_px)

## Restrained floor engravings for a real level. Derived from the level's
## own Door/Exit relationship rather than copied from the hero layout —
## and deliberately sparse, since a busy level does not need more lines.
func _build_grooves() -> void:
	if _exit_position_px == Vector2.INF or _door_positions.is_empty():
		return
	var divider_y: float = _door_positions[0].y
	var gap_centre_x: float = _door_positions[0].x
	var shell_rect := Rect2(_arena_center_px - _shell_size * 0.5, _shell_size)
	add_child(FloorGrooves3D.build(
		shell_rect, divider_y, gap_centre_x, _exit_position_px, _arena_center_px))

## Player Customization pass: spawn-time cosmetic resolution (section 67 —
## no async delay, no legacy-shape flash). Echo always uses the SAME
## equipped shape/color as the live Player (section 68).
func _build_echo(echo: Node) -> void:
	var visual := Echo3D.build(AppEconomy.economy.equipped_shape_id, AppEconomy.equipped_color())
	add_child(visual)
	_echo_visuals[echo] = visual

func _build_player(player: CharacterBody2D) -> void:
	_player_node = player
	var color := AppEconomy.equipped_color()
	_player_visual = Player3D.build(
		Materials3D.player_material_for(color), true,
		AppEconomy.economy.equipped_shape_id, Materials3D.player_accent_for(color))
	_player_base_scale = Player3D.VISUAL_SCALE # see _player_base_scale doc — _sync_player() reapplies this every frame.
	_player_shape_scale = Player3D.display_scale_for_shape(AppEconomy.economy.equipped_shape_id)
	add_child(_player_visual)

## Screen-space convergence pass (brief section 21): removing the global
## death wash was correct, but the local coral ring alone under-sold the
## moment at true phone scale -- there was no PLAYER-side reaction at all,
## just a ring near where the player used to be. A short (180ms) squash +
## fade on the body itself, layered with the existing DeathBurst3D ring,
## gives the moment a compact "temporal fracture" without a new mesh/
## particle system: the body contracts and dims, then LevelBridge3D's own
## _sync_player() silently restores scale/alpha to identity next frame
## once the real 2D respawn position takes over (no explicit "undo" tween
## needed -- _sync_player never touches scale/material alpha itself).
func play_death_reaction() -> void:
	if _player_visual == null or not is_instance_valid(_player_visual):
		return
	var body: MeshInstance3D = _player_visual.get_node("Presentation/Body")
	var mat: StandardMaterial3D = body.material_override
	if mat == null:
		return
	# Visual lock pass: amplitude raised (0.55->0.42 scale dip, 0.35->0.22
	# alpha dip) and duration nudged toward the brief's requested
	# 120-180ms window (90+90=180ms total, kept at the strong end) -- the
	# original reaction was correct in kind but too subtle to register as
	# a real "impact" at phone scale.
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_player_visual, "scale", Vector3.ONE * Player3D.VISUAL_SCALE * 0.42, 0.09) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0.22, 0.09)
	tween.chain().tween_property(_player_visual, "scale", Vector3.ONE * Player3D.VISUAL_SCALE, 0.09) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(mat, "albedo_color:a", 1.0, 0.09)

func _process(delta: float) -> void:
	if _level_runner == null:
		return
	_sync_player(delta)
	_sync_echoes()
	_sync_plates(delta)
	_sync_doors(delta)
	_sync_toggles(delta)
	_sync_lasers()
	_sync_moving_lasers()
	_sync_rotating_hazards()
	_sync_moving_obstacles()
	_sync_window_pads()
	_sync_sensor_posts()
	_sync_markers(delta)
	_sync_seesaws(delta)
	_sync_relays()
	_sync_beacons()
	_sync_resonances(delta)
	_sync_flow_strips(delta)
	_sync_teleports()

## Character rebuild pass constants -- see _player_visual_yaw doc above.
## Kept small and fast-settling on purpose: this must read as "alive," not
## "floaty" or "imprecise." Position is never delayed by any of this.
const MOTION_REFERENCE_SPEED := 380.0 # normalizes stretch/lean against typical top movement speed.
const MAX_STRETCH := 0.14 # fraction elongation along facing / compression across it, at full speed.
const STRETCH_EASE_RATE := 16.0 # per second; fast enough to track accel/decel without lagging control feel.
const MAX_LEAN_DEG := 6.0 # backward lean (top mass trailing motion) at full speed.
const LEAN_EASE_RATE := 7.0 # slower than stretch on purpose -- the lag IS the point.
const YAW_SPRING_STIFFNESS := 260.0
const YAW_SPRING_DAMPING := 16.0

func _sync_player(delta: float) -> void:
	if _player_node == null or not is_instance_valid(_player_node):
		return
	_player_visual.position = Geo3DUtils.point_to_3d(_player_node.global_position - _arena_center_px, Board3D.floor_top_y)
	var vel: Vector2 = _player_node.velocity if "velocity" in _player_node else Vector2.ZERO
	if vel.length() > 4.0:
		_player_facing = atan2(vel.x, vel.y) # 2D (x,y) -> yaw around 3D Y (x,z mapping).
	# Orientation readability fix (game-feel pass, strengthened): the body's
	# tiered lean was authored for ONE default facing (up-screen). Free-
	# yawing the whole mesh to match movement direction means side-facing
	# orientations present that same lean edge-on to the fixed camera
	# instead of face-on -- the body volume that reads clearly facing
	# up/down nearly vanishes facing left/right. Two coordinated fixes,
	# both presentation-only (2D velocity/collision untouched):
	# 1) The world-space readability tilt is now matched to the camera's
	#    OWN documented tilt (~16 deg, see player_3d.gd's own header comment
	#    on how that value was measured against the target) instead of a
	#    token 7 deg -- at 7 deg the correction was too small to read in a
	#    real capture. Applied AFTER yaw so it tips the top tiers toward
	#    the camera at every facing, not just the default one.
	# 2) Visual yaw is damped to 80% of the raw facing angle (never fully
	#    committing to edge-on) -- direction is still clearly legible (the
	#    nose/diamond still swing toward every one of the 4 movement
	#    directions), but the body never presents its truly flattest
	#    profile to the fixed camera, which is exactly the "collapses to a
	#    wedge" complaint.
	const READABILITY_TILT_DEG := 16.0
	const VISUAL_YAW_DAMPING := 0.8

	# Spring-damped turn settle: instead of snapping straight to the damped
	# target heading, the visual yaw overshoots slightly then settles --
	# root POSITION above is still the exact, un-delayed 2D position every
	# frame, so control precision is untouched; only this cosmetic
	# rotation gets a touch of momentum.
	var yaw_target: float = _player_facing * VISUAL_YAW_DAMPING
	var yaw_error: float = wrapf(yaw_target - _player_visual_yaw, -PI, PI)
	_player_yaw_velocity += yaw_error * YAW_SPRING_STIFFNESS * delta
	_player_yaw_velocity *= exp(-YAW_SPRING_DAMPING * delta)
	_player_visual_yaw += _player_yaw_velocity * delta

	var yaw_basis := Basis(Vector3.UP, _player_visual_yaw)
	var tilt_basis := Basis(Vector3.RIGHT, deg_to_rad(READABILITY_TILT_DEG))
	_player_visual.transform.basis = (tilt_basis * yaw_basis).scaled(Vector3.ONE * _player_base_scale)

	# Squash/stretch (elongate along facing, compress across it) and a
	# subtle backward lean (top mass trailing the movement -- "soft
	# inertia," never full ragdoll) on the Presentation child only, so it
	# composes with the per-shape display_scale already living there
	# instead of fighting root's own scale-preservation fix.
	var speed_factor: float = clampf(vel.length() / MOTION_REFERENCE_SPEED, 0.0, 1.0)
	var stretch_target: float = speed_factor * MAX_STRETCH
	var lean_target: float = speed_factor * MAX_LEAN_DEG
	_player_stretch = lerpf(_player_stretch, stretch_target, 1.0 - exp(-STRETCH_EASE_RATE * delta))
	_player_lean_deg = lerpf(_player_lean_deg, lean_target, 1.0 - exp(-LEAN_EASE_RATE * delta))

	var presentation: Node3D = _player_visual.get_node_or_null("Presentation")
	if presentation != null:
		# Local -Z is always "facing" here (root already yawed to match
		# movement), so stretch/lean apply in the body's own frame
		# regardless of actual world heading.
		var stretch_scale := Vector3(1.0 - _player_stretch * 0.5, 1.0 - _player_stretch * 0.15, 1.0 + _player_stretch) * _player_shape_scale
		var lean_basis := Basis(Vector3.RIGHT, deg_to_rad(-_player_lean_deg))
		presentation.transform.basis = lean_basis * Basis().scaled(stretch_scale)

func _sync_echoes() -> void:
	# Reconcile against level_runner's current EchoPlayback children — new
	# ones can appear (loop committed) or be removed (undo) at any time.
	var live: Dictionary = {}
	for child in _level_runner.get_children():
		if _has_script(child, ECHO_SCRIPT):
			live[child] = true
			if not _echo_visuals.has(child):
				_build_echo(child)
			var visual: Node3D = _echo_visuals[child]
			visual.position = Geo3DUtils.point_to_3d(child.global_position - _arena_center_px, Board3D.floor_top_y)
	for echo in _echo_visuals.keys():
		if not live.has(echo) or not is_instance_valid(echo):
			var stale: Node3D = _echo_visuals[echo]
			if is_instance_valid(stale):
				stale.queue_free()
			_echo_visuals.erase(echo)

func _sync_plates(delta: float) -> void:
	for plate in _plate_visuals.keys():
		if not is_instance_valid(plate):
			continue
		var target: float = 1.0 if plate.is_active else 0.0
		var t: float = move_toward(_plate_press_t[plate], target, PRESS_SPEED * delta)
		_plate_press_t[plate] = t
		var visual: Node3D = _plate_visuals[plate]
		var actuator: CSGCylinder3D = visual.get_node("Actuator")
		# Recomputed from Plate3D's own authored resting Y (see plate_3d.gd:
		# actuator_h * 0.5 + 0.012) each call, not an incremental delta, so
		# this stays stable regardless of call order/frame drops.
		var resting_y: float = Plate3D.ACTUATOR_HEIGHT * 0.5 + 0.02
		var press_depth := 0.05 # units the actuator sinks when fully pressed.
		actuator.position.y = resting_y - press_depth * t
		# Visual overhaul (Round 3A): the sink alone reads as only a couple
		# of screen pixels from the production camera's near-top-down
		# angle — pairing it with a value/saturation shift on the coin
		# itself gives "engaged" a cue that survives phone scale.
		actuator.material = Materials3D.bronze_engaged() if t > 0.5 else Materials3D.bronze()

const TOGGLE_SPEED := 8.0

func _sync_toggles(delta: float) -> void:
	for toggle in _toggle_visuals.keys():
		if not is_instance_valid(toggle):
			continue
		var target: float = 1.0 if toggle.is_active else 0.0
		var t: float = move_toward(_toggle_t[toggle], target, TOGGLE_SPEED * delta)
		_toggle_t[toggle] = t
		var pin: Node3D = _toggle_visuals[toggle].get_node("Pin")
		pin.rotation.y = lerp_angle(0.0, PI * 0.5, t)

func _sync_doors(delta: float) -> void:
	for door in _door_visuals.keys():
		if not is_instance_valid(door):
			continue
		var target: float = 1.0 if door.is_open else 0.0
		var t: float = move_toward(_door_open_t[door], target, DOOR_SPEED * delta)
		_door_open_t[door] = t
		var visual: Node3D = _door_visuals[door]
		var shutter: Node3D = visual.get_node("Shutter")
		# Retract the shutter into its left terminal as it opens: shrink its
		# width around its LEFT edge (not its center) so the shrinking
		# panel stays flush against the left socket, reading as "sliding
		# into the wall" rather than shrinking symmetrically in place.
		var base_x: float = _door_shutter_base_x[door]
		var half_width: float = shutter.size.x * 0.5 if shutter is CSGBox3D else 0.0
		# Product design phase 2 (gate family): floor raised from 0.04 —
		# at that scale the panel visually vanished, leaving "open" as
		# a bare gap with nothing to read as "the barrier retracted HERE."
		# A visible stub tucked against the collar keeps the mechanism
		# legible in both states, matching the brief's "visible bronze
		# guides remain" direction for the open state.
		var open_scale: float = lerpf(1.0, 0.16, t)
		shutter.scale.x = open_scale
		shutter.position.x = base_x - half_width * (1.0 - open_scale)

## TimedLaser.phase is a plain enum (SAFE=0/WARNING=1/ACTIVE=2) driven by
## the authoritative tick — the beam's material is swapped, never
## interpolated, matching the 2D layer's own instant phase-boundary read.
func _sync_lasers() -> void:
	for laser in _laser_visuals.keys():
		if not is_instance_valid(laser):
			continue
		var phase: int = laser.phase
		if phase == _laser_phase[laser]:
			continue
		_laser_phase[laser] = phase
		var visual: Node3D = _laser_visuals[laser]
		var mat: StandardMaterial3D
		match phase:
			0: mat = Materials3D.hazard_dormant()
			1: mat = Materials3D.hazard_warning()
			_: mat = Materials3D.hazard_active()
		var beam: CSGBox3D = visual.get_node("Beam")
		beam.material = mat
		# Visual product pass: WARNING vs ACTIVE was still opacity-only —
		# the brief explicitly calls that out ("do not solve only through
		# saturation/opacity"). WARNING now also thins the beam geometry
		# itself (a real pre-fire aiming line, not the full-width lethal
		# beam), so the two phases differ in VALUE, GEOMETRY, and the
		# emission response together — distinct even in grayscale, and
		# distinct even if alpha were somehow lost. Collision (beam_width
		# in hazards/timed_laser.gd) is untouched; this only scales the
		# presentation mesh.
		beam.scale.z = 0.6 if phase == 1 else 1.0
		# Both emitter sockets' apertures tint with the beam — the whole
		# fixture reads as one lit mechanism, not a line with two inert caps.
		visual.get_node("Emitter0/Aperture").material = mat
		visual.get_node("Emitter1/Aperture").material = mat

## MovingLaser's own `position` IS its live 2D position (a pure function
## of tick, no tween) — the "Orb" child mirrors that as a LOCAL offset
## from the fixed base position captured at bind time, so the trail/
## sockets built once around that base stay correctly anchored.
func _sync_moving_lasers() -> void:
	for laser in _moving_laser_visuals.keys():
		if not is_instance_valid(laser):
			continue
		var entry: Dictionary = _moving_laser_visuals[laser]
		var carriage: Node3D = entry["orb"]
		var base_px: Vector2 = entry["base_px"]
		# Elevation 0: the Carriage's own HazardKit3D socket already
		# authors its Housing/Collar/Aperture at small local y-offsets
		# above this root (which itself sits at floor_top_y).
		carriage.position = Geo3DUtils.point_to_3d(laser.position - base_px, 0.0)

## RotatingHazard.rotation is a pure function of tick — the whole root
## just mirrors it every frame, same one-property sync as _sync_player()'s
## facing.
func _sync_rotating_hazards() -> void:
	for hazard in _rotating_visuals.keys():
		if not is_instance_valid(hazard):
			continue
		_rotating_visuals[hazard].rotation.y = -hazard.rotation

## MovingObstacle's own `position` is a pure function of tick, same
## pattern as MovingLaser — the "Box" child mirrors it as a local offset
## from the fixed base position.
func _sync_moving_obstacles() -> void:
	for obstacle in _moving_obstacle_visuals.keys():
		if not is_instance_valid(obstacle):
			continue
		var entry: Dictionary = _moving_obstacle_visuals[obstacle]
		var box: Node3D = entry["box"]
		var base_px: Vector2 = entry["base_px"]
		box.position = Geo3DUtils.point_to_3d(obstacle.position - base_px, Board3D.floor_y)

## The gate half already gets the full slide animation via _sync_doors()
## (TimedWindowGate is registered into the same _door_visuals dictionary
## as Door/CyclingWall) — this only recolors the pad's diamond between
## dormant/armed.
func _sync_window_pads() -> void:
	for window in _window_pads.keys():
		if not is_instance_valid(window):
			continue
		var entry: Dictionary = _window_pads[window]
		var gem: CSGBox3D = entry["node"]
		gem.material = entry["on"] if window.is_open else entry["off"]

## Same recolor-only role as _sync_window_pads(); the gate half is driven
## by _sync_doors() via the shared _door_visuals dictionary.
func _sync_sensor_posts() -> void:
	for sensor in _sensor_posts.keys():
		if not is_instance_valid(sensor):
			continue
		var entry: Dictionary = _sensor_posts[sensor]
		var mat: StandardMaterial3D = entry["on"] if sensor.is_open else entry["off"]
		for post in entry["nodes"]:
			post.material = mat

const MARKER_SPEED := 6.0

func _sync_markers(delta: float) -> void:
	for node in _marker_visuals.keys():
		if not is_instance_valid(node):
			continue
		var target: float = 1.0 if node.is_active else 0.0
		var t: float = move_toward(_marker_t[node], target, MARKER_SPEED * delta)
		_marker_t[node] = t
		var fill: Node3D = _marker_visuals[node].get_node("Fill")
		fill.scale = Vector3.ONE * t

const RESONANCE_SPEED := 5.0
const FLOW_SCROLL_UNITS_PER_SEC := 0.22

## A relay's glyph takes the engaged bronze while its output is live, and the
## Fill bar shows whatever the rule is counting — the same reading the 2D
## drawing gives, so the two presentations never disagree.
func _sync_relays() -> void:
	for node in _relay_visuals.keys():
		if not is_instance_valid(node):
			continue
		var visual: Node3D = _relay_visuals[node]
		var material: StandardMaterial3D = Materials3D.bronze_engaged() if node.is_active else Materials3D.bronze()
		for part in visual.get_node("Glyph").get_children():
			part.material = material
		var fill: Node3D = visual.get_node("Fill")
		fill.scale = Vector3(clampf(node.progress(), 0.0, 1.0), 1.0, 1.0)

func _sync_beacons() -> void:
	for node in _beacon_visuals.keys():
		if not is_instance_valid(node):
			continue
		var visual: Node3D = _beacon_visuals[node]
		visual.get_node("Hand").rotation.y = -node.phase() * TAU
		var core: CSGCylinder3D = visual.get_node("Core")
		core.material = Materials3D.bronze_engaged() if node.is_active else Materials3D.bronze()
		# The beat lifts the core: motion the player can catch peripherally
		# while looking somewhere else, which is what a metronome is for.
		core.position.y = 0.040 + (0.014 if node.is_active else 0.0)

func _sync_resonances(delta: float) -> void:
	for node in _resonance_visuals.keys():
		if not is_instance_valid(node):
			continue
		var visual: Node3D = _resonance_visuals[node]
		var have: int = node.actor_count()
		var notches: Node3D = visual.get_node("Notches")
		for i in notches.get_child_count():
			var notch: CSGCylinder3D = notches.get_child(i)
			notch.material = Materials3D.bronze_engaged() if i < have else Materials3D.stone_shadow()
		var target: float = 1.0 if node.is_active else 0.0
		var t: float = move_toward(_resonance_t[node], target, RESONANCE_SPEED * delta)
		_resonance_t[node] = t
		visual.get_node("Fill").scale = Vector3.ONE * t

func _sync_flow_strips(delta: float) -> void:
	for node in _flow_visuals.keys():
		if not is_instance_valid(node):
			continue
		var visual: Node3D = _flow_visuals[node]
		var axis: Vector2 = visual.get_meta("axis")
		var spacing: float = visual.get_meta("spacing")
		var scroll: float = fposmod(_flow_scroll[node] + FLOW_SCROLL_UNITS_PER_SEC * delta, spacing)
		_flow_scroll[node] = scroll
		visual.get_node("Chevrons").position = Vector3(axis.x * scroll, 0.016, axis.y * scroll)

func _sync_teleports() -> void:
	for node in _teleport_visuals.keys():
		if not is_instance_valid(node):
			continue
		var rings: Node3D = _teleport_visuals[node].get_node("Rings")
		var live: bool = node.is_ready()
		for ring in rings.get_children():
			ring.material = Materials3D.bronze() if live else Materials3D.stone_shadow()

const SEESAW_SPEED := 5.0
const SEESAW_MAX_TILT := 0.4 # radians, matches signal_inverter.gd's own 2D tilt.

func _sync_seesaws(delta: float) -> void:
	for node in _seesaw_visuals.keys():
		if not is_instance_valid(node):
			continue
		var target: float = 1.0 if _seesaw_active(node) else 0.0
		var t: float = move_toward(_seesaw_t[node], target, SEESAW_SPEED * delta)
		_seesaw_t[node] = t
		var beam: Node3D = _seesaw_visuals[node].get_node("Beam")
		beam.rotation.z = lerp_angle(-SEESAW_MAX_TILT, SEESAW_MAX_TILT, t)
