extends SceneTree

## DEV-ONLY deterministic campaign verification for all 200 live levels.
##
## Every level is authored WITH its intended solution route (see
## dev_tools/campaign_200/spec.py). This script executes those routes against
## the real engine — real scenes, real physics, real GameSession — and asserts
## completion from GameSession.state, never inferred from position. That is
## what makes "200/200 deterministic" a claim about the game rather than about
## a spreadsheet.
##
## It drives the Player through PlayerController.apply_movement() rather than
## assigning velocity directly, so the scripted path goes through exactly the
## same movement resolution real input does — including Flow Strip push, which
## a direct-velocity driver would silently ignore.
##
## Usage:
##   godot --headless --path . --script dev_tools/verify_campaign_200.gd
##   godot --headless --path . --script dev_tools/verify_campaign_200.gd -- c01_l003
##   godot --headless --path . --script dev_tools/verify_campaign_200.gd -- --chapter 3
##
## Writes dev_tools/campaign_200/verification_results.json.

const SOLUTIONS_PATH := "res://dev_tools/campaign_200/solutions.json"
const RESULTS_PATH := "res://dev_tools/campaign_200/verification_results.json"

const ARRIVE_RADIUS := 14.0
const SETTLE_RADIUS := 5.0
const SETTLE_MAX_TICKS := 24
const SPEED := 420.0
const HAZARD_LAYER := 8 # project.godot layer 4 = "Hazard".

var _level: Node2D
var _player: CharacterBody2D
var _session: GameSession
var _results: Dictionary = {}
var _tick_budget_used: int = 0
var _loops_used: int = 0
var _deaths: int = 0
var _wait_ticks: int = 0
var _route_length: float = 0.0
var _last_position: Vector2 = Vector2.ZERO
var _failure: String = ""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var solutions: Dictionary = _load_solutions()
	if solutions.is_empty():
		push_error("no solutions.json — run dev_tools/campaign_200/build.py first")
		quit(1)
		return

	var ids: Array = solutions.keys()
	ids.sort_custom(func(a, b): return solutions[a]["index"] < solutions[b]["index"])
	ids = _filter_ids(ids, solutions, args)

	var passed := 0
	for id in ids:
		var ok: bool = await _run_level(String(id), solutions[id])
		if ok:
			passed += 1

	print("---")
	print("CAMPAIGN VERIFICATION: %d/%d levels completed deterministically"
		% [passed, ids.size()])
	if passed < ids.size():
		print("FAILED:")
		for id in ids:
			if not _results[id]["completed"]:
				print("  %-12s %s" % [id, _results[id]["failure"]])
	_write_results()
	quit(0 if passed == ids.size() else 1)

func _filter_ids(ids: Array, solutions: Dictionary, args: PackedStringArray) -> Array:
	if args.size() >= 2 and args[0] == "--chapter":
		var chapter: int = args[1].to_int()
		var lo: int = (chapter - 1) * 20 + 1
		var hi: int = chapter * 20
		return ids.filter(func(i): return solutions[i]["index"] >= lo and solutions[i]["index"] <= hi)
	if args.size() >= 2 and args[0] == "--range":
		var parts: PackedStringArray = args[1].split("-")
		var lo2: int = parts[0].to_int()
		var hi2: int = parts[1].to_int() if parts.size() > 1 else lo2
		return ids.filter(func(i): return solutions[i]["index"] >= lo2 and solutions[i]["index"] <= hi2)
	if args.size() >= 1 and not args[0].begins_with("--"):
		return ids.filter(func(i): return String(i) == args[0])
	return ids

func _load_solutions() -> Dictionary:
	if not FileAccess.file_exists(SOLUTIONS_PATH):
		return {}
	var file := FileAccess.open(SOLUTIONS_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed if parsed is Dictionary else {}

func _write_results() -> void:
	var file := FileAccess.open(RESULTS_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(_results, "\t"))
	file.close()

# --- one level --------------------------------------------------------------

func _run_level(id: String, entry: Dictionary) -> bool:
	var scene_path := "res://levels/scenes_200/%s.tscn" % id
	if not ResourceLoader.exists(scene_path):
		_results[id] = _result(int(entry["index"]), false, "scene missing: %s" % scene_path)
		print("FAIL %-12s scene missing" % id)
		return false

	var scene: PackedScene = load(scene_path)
	_level = scene.instantiate()
	root.add_child(_level)
	for i in 8:
		await physics_frame

	_player = _level.get("_player")
	_player.set_input_enabled(false)
	_session = _level.get("_session")
	_session.player_died.connect(func() -> void: _deaths += 1)

	_tick_budget_used = 0
	_loops_used = 0
	_deaths = 0
	_wait_ticks = 0
	_route_length = 0.0
	_last_position = _player.global_position
	_failure = ""

	for step in entry["route"]:
		if _session.state == GameSession.State.LEVEL_COMPLETE:
			break
		if not await _execute(step):
			break

	var completed: bool = _session.state == GameSession.State.LEVEL_COMPLETE
	if not completed and _failure.is_empty():
		_failure = "route finished without reaching the Exit (final pos %s)" % _player.global_position
	if not completed:
		# The failure line says WHICH condition never came true; this says what
		# the level actually looked like at that moment, which is the difference
		# between "the route is wrong" and "the mechanic is wrong".
		_failure += "  |  state: " + _describe_world()

	_results[id] = _result(int(entry["index"]), completed, _failure)
	print("%s %-12s ticks=%-5d loops=%d deaths=%d route=%.0fpx%s"
		% ["PASS" if completed else "FAIL", id, _tick_budget_used, _loops_used,
			_deaths, _route_length, "" if completed else "  <- " + _failure])

	_level.queue_free()
	_level = null
	await physics_frame
	await physics_frame
	return completed

## One-line snapshot of every built mechanic's live state, for failure reports.
func _describe_world() -> String:
	var parts: PackedStringArray = []
	for spec in [["door", "is_open"], ["plate", "is_active"], ["toggle", "is_active"],
			["sensor", "is_open"], ["relay", "is_active"], ["beacon", "is_active"],
			["resonance", "is_active"], ["sync", "is_active"], ["anchor", "is_active"]]:
		var kind: String = spec[0]
		var built: Array = _level.get_built(kind)
		for i in built.size():
			parts.append("%s%d=%s" % [kind, i, built[i].get(spec[1])])
	parts.append("pos=%s loop=%d tick=%d" % [_player.global_position,
		_session.loop_index, _session.clock.current_tick])
	return " ".join(parts)

func _result(index: int, completed: bool, failure: String) -> Dictionary:
	return {
		"index": index, "completed": completed, "failure": failure,
		"ticks": _tick_budget_used, "loops": _loops_used, "deaths": _deaths,
		"wait_ticks": _wait_ticks, "route_length_px": roundf(_route_length),
	}

func _execute(step: Dictionary) -> bool:
	match String(step["op"]):
		"go": return await _op_go(step)
		"warp": return await _op_warp(step)
		"hold": return await _op_hold(step)
		"wait": return await _op_wait(step)
		"commit": return await _op_commit()
		"loop_end": return await _op_loop_end(step)
	_failure = "unknown route op '%s'" % step["op"]
	return false

# --- movement ---------------------------------------------------------------

func _step_physics() -> void:
	await physics_frame
	_tick_budget_used += 1
	var now: Vector2 = _player.global_position
	# A Player walks at most 7px per tick; anything larger is a Teleport Pad
	# jump or a loop reset, neither of which is distance the player travelled.
	var delta: float = now.distance_to(_last_position)
	if delta <= WARP_JUMP_MIN:
		_route_length += delta
	_last_position = now

func _drive(desired: Vector2) -> void:
	# Through the Player's own movement resolution, so the scripted path and
	# real input agree on everything (Flow Strip push included).
	_player.apply_movement(desired)

func _hold_still() -> void:
	_drive(Vector2.ZERO)

func _seek(target: Vector2, speed: float = SPEED) -> void:
	var to_target: Vector2 = target - _player.global_position
	var dir: Vector2 = to_target.normalized() if to_target.length() > 4.0 else Vector2.ZERO
	_drive(dir * speed)

func _op_go(step: Dictionary) -> bool:
	var target := Vector2(step["to"][0], step["to"][1])
	var budget: int = int(step["budget"])
	var t := 0
	while t < budget:
		if _session.state == GameSession.State.LEVEL_COMPLETE:
			return true
		_seek(target)
		await _step_physics()
		t += 1
		if _player.global_position.distance_to(target) < ARRIVE_RADIUS:
			break
	if _session.state == GameSession.State.LEVEL_COMPLETE:
		return true
	if _player.global_position.distance_to(target) >= ARRIVE_RADIUS:
		_failure = "could not reach %s within %d ticks (stuck at %s)" % [target, budget, _player.global_position]
		return false

	# Settle tightly onto the point: plate/toggle/anchor trigger radii care
	# about the exact position, not "close enough" for the arrival check.
	var settle := 0
	while settle < SETTLE_MAX_TICKS and _session.state != GameSession.State.LEVEL_COMPLETE:
		_seek(target, 200.0)
		await _step_physics()
		settle += 1
		if _player.global_position.distance_to(target) < SETTLE_RADIUS:
			break
	return true

## Walk onto a Teleport Pad and confirm it fired. Detected by the DISPLACEMENT
## rather than by the destination, so the route does not have to restate a
## target the level already declares — and so a pad that silently fails to
## trigger is a loud failure rather than a route that quietly walks on.
const WARP_JUMP_MIN := 120.0

func _op_warp(step: Dictionary) -> bool:
	var target := Vector2(step["to"][0], step["to"][1])
	var budget: int = int(step["budget"])
	var t := 0
	while t < budget:
		if _session.state == GameSession.State.LEVEL_COMPLETE:
			return true
		var before: Vector2 = _player.global_position
		_seek(target)
		await _step_physics()
		t += 1
		if _player.global_position.distance_to(before) > WARP_JUMP_MIN:
			return true
	_failure = "never triggered the pad at %s (ended at %s)" % [target, _player.global_position]
	return false

func _op_hold(step: Dictionary) -> bool:
	var n: int = int(step["ticks"])
	for i in n:
		if _session.state == GameSession.State.LEVEL_COMPLETE:
			return true
		_hold_still()
		await _step_physics()
		_wait_ticks += 1
	return true

func _op_wait(step: Dictionary) -> bool:
	var cond := String(step["cond"])
	var budget: int = int(step["budget"])
	var t := 0
	while t < budget:
		if _session.state == GameSession.State.LEVEL_COMPLETE:
			return true
		if _evaluate(cond):
			return true
		_hold_still()
		await _step_physics()
		_wait_ticks += 1
		t += 1
	_failure = "condition '%s' never became true within %d ticks" % [cond, budget]
	return false

func _op_commit() -> bool:
	var start_loop: int = _session.loop_index
	_session.commit_loop()
	await _step_physics()
	if _session.loop_index <= start_loop:
		_failure = "manual commit did not advance the loop"
		return false
	_loops_used += 1
	_last_position = _player.global_position
	return true

func _op_loop_end(step: Dictionary) -> bool:
	var start_loop: int = _session.loop_index
	var budget: int = int(step["budget"])
	var t := 0
	while t < budget:
		_hold_still()
		await _step_physics()
		_wait_ticks += 1
		t += 1
		if _session.state == GameSession.State.LEVEL_COMPLETE:
			return true
		if _session.loop_index > start_loop:
			_loops_used += 1
			_last_position = _player.global_position
			return true
	_failure = "loop never ended within %d ticks" % budget
	return false

# --- conditions -------------------------------------------------------------
# The vocabulary a route may wait on. Everything reads live state off the real
# built nodes, so a route can never "wait" on something the player could not
# also see happening.

func _evaluate(cond: String) -> bool:
	var parts: PackedStringArray = cond.split(":")
	var kind: String = parts[0]
	match kind:
		"door":
			return _flag("door", parts[1].to_int(), "is_open")
		"sensor_gate":
			return _flag("sensor", parts[1].to_int(), "is_open")
		"relay":
			return _flag("relay", parts[1].to_int(), "is_active")
		"beacon":
			return _flag("beacon", parts[1].to_int(), "is_active")
		"beacon_off":
			return not _flag("beacon", parts[1].to_int(), "is_active")
		"resonance":
			return _flag("resonance", parts[1].to_int(), "is_active")
		"sync":
			return _flag("sync", parts[1].to_int(), "is_active")
		"anchor":
			return _flag("anchor", parts[1].to_int(), "is_active")
		"toggle":
			return _flag("toggle", parts[1].to_int(), "is_active")
		"window":
			return _hazard_flag(parts[1].to_int(), "is_open")
		"cycling_open":
			return _hazard_flag(parts[1].to_int(), "is_open")
		"clear":
			# No LETHAL hazard geometry within `r` of (x, y) right now — the
			# same physics layer the hazards themselves kill through.
			return not _hazard_near(Vector2(parts[1].to_float(), parts[2].to_float()),
				parts[3].to_float() if parts.size() > 3 else 48.0)
		"loop":
			return _session.loop_index >= parts[1].to_int()
	_failure = "unknown wait condition '%s'" % cond
	return true # unblock rather than spin; the failure is already recorded.

func _flag(kind: String, index: int, property: String) -> bool:
	var built: Array = _level.get_built(kind)
	if index < 0 or index >= built.size():
		_failure = "wait on %s:%d, but the level has %d" % [kind, index, built.size()]
		return true
	return bool(built[index].get(property))

## Hazards (TimedWindowGate, CyclingWall, ...) are not in get_built() — they go
## through LevelRunner.register_hazard(), so they are addressed by their index
## in that same registration order.
func _hazard_flag(index: int, property: String) -> bool:
	var hazards: Array = _level.get_hazards()
	var matches: Array = hazards.filter(func(h): return property in h)
	if index < 0 or index >= matches.size():
		_failure = "wait on hazard %d with '%s', but only %d match" % [index, property, matches.size()]
		return true
	return bool(matches[index].get(property))

func _hazard_near(point: Vector2, radius: float) -> bool:
	var space := _level.get_world_2d().direct_space_state
	var shape := CircleShape2D.new()
	shape.radius = radius
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = shape
	params.transform = Transform2D(0.0, point)
	params.collision_mask = HAZARD_LAYER
	params.collide_with_areas = true
	params.collide_with_bodies = false
	for hit in space.intersect_shape(params, 16):
		var collider: Object = hit.get("collider")
		if collider == null:
			continue
		# A TimedLaser occupies its lane at all times but only KILLS in its
		# ACTIVE phase — presence alone would make every such lane read as
		# permanently unsafe. Everything else on the Hazard layer (moving
		# laser, rotor arms) is lethal whenever it is there.
		if "phase" in collider and int(collider.get("phase")) != TimedLaser.Phase.ACTIVE:
			continue
		return true
	return false
