extends SceneTree

## DEV-ONLY REAL-INPUT verification for all 200 campaign levels (§31).
##
## The deterministic solver (verify_campaign_200.gd) drives the Player through
## PlayerController.apply_movement(). That proves the LEVELS are solvable. It
## does not prove the game is playable, because it bypasses the thing a player
## actually touches.
##
## This runs the same authored routes through the production input path:
##
##   Input.parse_input_event(InputEventScreenTouch / InputEventScreenDrag)
##       -> MovementInput._unhandled_input   (the real relative-drag stick)
##       -> PlayerController._physics_process (input ENABLED, as in real play)
##
## Nothing here writes velocity or position. The Player is moved only by the
## same one-finger drag a phone produces, and loop commits go through the HUD's
## own End Loop button rather than calling GameSession directly.
##
## It also records CONTROL FRICTION: the fraction of driven ticks where the
## Player travelled less than 60% of the distance the stick was asking for.
## High friction means the level is fighting the controls — scraping along
## walls, wedged in a corner, or pushed by a current — which is exactly the
## thing a route-based solver cannot see.
##
## Usage:
##   godot --headless --path . --script dev_tools/verify_real_input_200.gd
##   godot --headless --path . --script dev_tools/verify_real_input_200.gd -- --chapter 3
##
## Writes dev_tools/campaign_200/real_input_results.json.

const SOLUTIONS_PATH := "res://dev_tools/campaign_200/solutions.json"
const RESULTS_PATH := "res://dev_tools/campaign_200/real_input_results.json"

const ARRIVE_RADIUS := 16.0
const SETTLE_RADIUS := 7.0
const SETTLE_MAX_TICKS := 30
const HAZARD_LAYER := 8

## Centre of the 1080x1920 portrait viewport: clear of the HUD's own controls
## (pause top-right, End Loop / Undo along the bottom), so a synthesized press
## always reaches MovementInput's _unhandled_input rather than a Button.
const TOUCH_ORIGIN := Vector2(540, 900)
## MovementInput.max_radius_px — dragging this far gives magnitude 1.0, i.e. the
## full-speed input a player produces by pushing the stick to its edge.
const DRAG_RADIUS := 140.0
const SPEED := 420.0
const FRICTION_RATIO := 0.6
const WARP_JUMP_MIN := 120.0

var _level: Node2D
var _player: CharacterBody2D
var _session: GameSession
var _results: Dictionary = {}

var _touch_down: bool = false
var _ticks: int = 0
var _loops: int = 0
var _deaths: int = 0
var _wait_ticks: int = 0
var _route_length: float = 0.0
var _driven_ticks: int = 0
var _friction_ticks: int = 0
var _last_position: Vector2 = Vector2.ZERO
var _failure: String = ""

func _initialize() -> void:
	var solutions: Dictionary = _load_solutions()
	if solutions.is_empty():
		push_error("no solutions.json — run dev_tools/campaign_200/build.py first")
		quit(1)
		return
	var ids: Array = solutions.keys()
	ids.sort_custom(func(a, b): return solutions[a]["index"] < solutions[b]["index"])
	ids = _filter(ids, solutions, OS.get_cmdline_user_args())

	var passed := 0
	for id in ids:
		if await _run(String(id), solutions[id]):
			passed += 1

	print("---")
	print("REAL-INPUT VERIFICATION: %d/%d levels completed through production input"
		% [passed, ids.size()])
	if passed < ids.size():
		print("FAILED:")
		for id in ids:
			if not _results[id]["completed"]:
				print("  %-12s %s" % [id, _results[id]["failure"]])
	var worst: Array = _results.keys()
	worst.sort_custom(func(a, b): return _results[a]["control_friction"] > _results[b]["control_friction"])
	print("highest control friction:")
	for id in worst.slice(0, mini(5, worst.size())):
		print("  %-12s %.2f" % [id, _results[id]["control_friction"]])
	_write()
	quit(0 if passed == ids.size() else 1)

func _filter(ids: Array, solutions: Dictionary, args: PackedStringArray) -> Array:
	if args.size() >= 2 and args[0] == "--chapter":
		var lo: int = (args[1].to_int() - 1) * 20 + 1
		var hi: int = args[1].to_int() * 20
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

func _write() -> void:
	var file := FileAccess.open(RESULTS_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(_results, "\t"))
	file.close()

# --- one level --------------------------------------------------------------

func _run(id: String, entry: Dictionary) -> bool:
	var path := "res://levels/scenes_200/%s.tscn" % id
	if not ResourceLoader.exists(path):
		_results[id] = {"index": int(entry["index"]), "completed": false,
			"failure": "scene missing", "control_friction": 0.0}
		return false

	_level = load(path).instantiate()
	root.add_child(_level)
	for i in 8:
		await physics_frame
	_player = _level.get("_player")
	_session = _level.get("_session")
	_session.player_died.connect(func() -> void: _deaths += 1)
	# Input stays ENABLED: that is the whole point of this pass.

	_touch_down = false
	_ticks = 0
	_loops = 0
	_deaths = 0
	_wait_ticks = 0
	_route_length = 0.0
	_driven_ticks = 0
	_friction_ticks = 0
	_last_position = _player.global_position
	_failure = ""

	for step in entry["route"]:
		if _session.state == GameSession.State.LEVEL_COMPLETE:
			break
		if not await _execute(step):
			break
	_release()

	var completed: bool = _session.state == GameSession.State.LEVEL_COMPLETE
	if not completed and _failure.is_empty():
		_failure = "route finished without reaching the Exit (final pos %s)" % _player.global_position

	var friction: float = 0.0 if _driven_ticks == 0 else float(_friction_ticks) / float(_driven_ticks)
	_results[id] = {
		"index": int(entry["index"]), "completed": completed, "failure": _failure,
		"ticks": _ticks, "seconds": snappedf(_ticks / 60.0, 0.01), "loops": _loops,
		"deaths": _deaths, "wait_ticks": _wait_ticks,
		"route_length_px": roundf(_route_length),
		"control_friction": snappedf(friction, 0.01),
	}
	print("%s %-12s %5.1fs loops=%d deaths=%d friction=%.2f%s"
		% ["PASS" if completed else "FAIL", id, _ticks / 60.0, _loops, _deaths,
			friction, "" if completed else "  <- " + _failure])

	_level.queue_free()
	_level = null
	await physics_frame
	await physics_frame
	return completed

func _execute(step: Dictionary) -> bool:
	match String(step["op"]):
		"go": return await _op_go(step, false)
		"warp": return await _op_go(step, true)
		"hold": return await _op_hold(step)
		"wait": return await _op_wait(step)
		"commit": return await _op_commit()
		"loop_end": return await _op_loop_end(step)
	_failure = "unknown route op '%s'" % step["op"]
	return false

# --- production input --------------------------------------------------------

## Pushes a real touch drag through Input, exactly as a finger would. The origin
## is established once and reused; only the drag point moves, which is precisely
## the relative-drag stick MovementInput implements.
func _push(direction: Vector2) -> void:
	if direction == Vector2.ZERO:
		_release()
		return
	if not _touch_down:
		var press := InputEventScreenTouch.new()
		press.index = 0
		press.pressed = true
		press.position = TOUCH_ORIGIN
		Input.parse_input_event(press)
		_touch_down = true
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = TOUCH_ORIGIN + direction.normalized() * DRAG_RADIUS
	Input.parse_input_event(drag)

func _release() -> void:
	if not _touch_down:
		return
	var lift := InputEventScreenTouch.new()
	lift.index = 0
	lift.pressed = false
	lift.position = TOUCH_ORIGIN
	Input.parse_input_event(lift)
	_touch_down = false

func _tick(commanded: bool) -> void:
	await physics_frame
	_ticks += 1
	var now: Vector2 = _player.global_position
	var moved: float = now.distance_to(_last_position)
	if moved <= WARP_JUMP_MIN:
		_route_length += moved
		if commanded:
			_driven_ticks += 1
			# The stick was at full deflection, so the Player should have covered
			# a full tick of travel. Anything much less means it is fighting
			# geometry rather than moving.
			if moved < (SPEED / 60.0) * FRICTION_RATIO:
				_friction_ticks += 1
	_last_position = now

# --- route ops ---------------------------------------------------------------

func _op_go(step: Dictionary, expect_warp: bool) -> bool:
	var target := Vector2(step["to"][0], step["to"][1])
	var budget: int = int(step["budget"])
	var t := 0
	while t < budget:
		if _session.state == GameSession.State.LEVEL_COMPLETE:
			return true
		var before: Vector2 = _player.global_position
		var to_target: Vector2 = target - before
		_push(to_target if to_target.length() > 6.0 else Vector2.ZERO)
		await _tick(to_target.length() > 6.0)
		t += 1
		if expect_warp and _player.global_position.distance_to(before) > WARP_JUMP_MIN:
			return true
		if _player.global_position.distance_to(target) < ARRIVE_RADIUS:
			break
	if _session.state == GameSession.State.LEVEL_COMPLETE:
		return true
	if expect_warp:
		_failure = "never triggered the pad at %s (ended at %s)" % [target, _player.global_position]
		return false
	if _player.global_position.distance_to(target) >= ARRIVE_RADIUS:
		_failure = "could not reach %s within %d ticks (stuck at %s)" % [target, budget, _player.global_position]
		return false

	var settle := 0
	while settle < SETTLE_MAX_TICKS and _session.state != GameSession.State.LEVEL_COMPLETE:
		var to_target: Vector2 = target - _player.global_position
		_push(to_target if to_target.length() > 6.0 else Vector2.ZERO)
		await _tick(false)
		settle += 1
		if to_target.length() < SETTLE_RADIUS:
			break
	_release()
	return true

func _op_hold(step: Dictionary) -> bool:
	_release()
	for i in int(step["ticks"]):
		if _session.state == GameSession.State.LEVEL_COMPLETE:
			return true
		await _tick(false)
		_wait_ticks += 1
	return true

func _op_wait(step: Dictionary) -> bool:
	_release()
	var cond := String(step["cond"])
	var budget: int = int(step["budget"])
	var t := 0
	while t < budget:
		if _session.state == GameSession.State.LEVEL_COMPLETE:
			return true
		if _evaluate(cond):
			return true
		await _tick(false)
		_wait_ticks += 1
		t += 1
	_failure = "condition '%s' never became true within %d ticks" % [cond, budget]
	return false

## Through the HUD's own End Loop button, so the real UI wiring is exercised
## rather than GameSession being poked directly.
func _op_commit() -> bool:
	_release()
	var start_loop: int = _session.loop_index
	var hud: Node = _level.get("_hud")
	var button: Button = hud.get_node_or_null("CommitButton") if hud != null else null
	if button == null:
		_failure = "HUD has no CommitButton to press"
		return false
	button.pressed.emit()
	await _tick(false)
	if _session.loop_index <= start_loop:
		_failure = "End Loop button did not advance the loop"
		return false
	_loops += 1
	_last_position = _player.global_position
	return true

func _op_loop_end(step: Dictionary) -> bool:
	_release()
	var start_loop: int = _session.loop_index
	var t := 0
	while t < int(step["budget"]):
		await _tick(false)
		_wait_ticks += 1
		t += 1
		if _session.state == GameSession.State.LEVEL_COMPLETE:
			return true
		if _session.loop_index > start_loop:
			_loops += 1
			_last_position = _player.global_position
			return true
	_failure = "loop never ended within %d ticks" % int(step["budget"])
	return false

# --- conditions (identical vocabulary to the deterministic solver) ------------

func _evaluate(cond: String) -> bool:
	var parts: PackedStringArray = cond.split(":")
	match parts[0]:
		"door": return _flag("door", parts[1].to_int(), "is_open")
		"sensor_gate": return _flag("sensor", parts[1].to_int(), "is_open")
		"relay": return _flag("relay", parts[1].to_int(), "is_active")
		"beacon": return _flag("beacon", parts[1].to_int(), "is_active")
		"beacon_off": return not _flag("beacon", parts[1].to_int(), "is_active")
		"resonance": return _flag("resonance", parts[1].to_int(), "is_active")
		"sync": return _flag("sync", parts[1].to_int(), "is_active")
		"anchor": return _flag("anchor", parts[1].to_int(), "is_active")
		"toggle": return _flag("toggle", parts[1].to_int(), "is_active")
		"window", "cycling_open": return _hazard_flag(parts[1].to_int(), "is_open")
		"clear":
			return not _hazard_near(Vector2(parts[1].to_float(), parts[2].to_float()),
				parts[3].to_float() if parts.size() > 3 else 48.0)
		"loop": return _session.loop_index >= parts[1].to_int()
	_failure = "unknown wait condition '%s'" % cond
	return true

func _flag(kind: String, index: int, property: String) -> bool:
	var built: Array = _level.get_built(kind)
	if index < 0 or index >= built.size():
		_failure = "wait on %s:%d, but the level has %d" % [kind, index, built.size()]
		return true
	return bool(built[index].get(property))

func _hazard_flag(index: int, property: String) -> bool:
	var matches: Array = _level.get_hazards().filter(func(h): return property in h)
	if index < 0 or index >= matches.size():
		_failure = "wait on hazard %d with '%s', but only %d match" % [index, property, matches.size()]
		return true
	return bool(matches[index].get(property))

func _hazard_near(point: Vector2, radius: float) -> bool:
	var shape := CircleShape2D.new()
	shape.radius = radius
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = shape
	params.transform = Transform2D(0.0, point)
	params.collision_mask = HAZARD_LAYER
	params.collide_with_areas = true
	params.collide_with_bodies = false
	for hit in _level.get_world_2d().direct_space_state.intersect_shape(params, 16):
		var collider: Object = hit.get("collider")
		if collider == null:
			continue
		if "phase" in collider and int(collider.get("phase")) != TimedLaser.Phase.ACTIVE:
			continue
		return true
	return false
