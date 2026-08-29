extends SceneTree

## Production-input playtest harness. Drives MovementInput through real
## InputEventScreenTouch/Drag events (TouchInputSimulator's own code
## path) instead of setting player.velocity directly -- Player's own
## PlayerController._physics_process reads MovementInput.get_move_vector()
## exactly as it would from a real touch drag. No teleporting, no direct
## velocity, no state mutation, no _input_enabled=false.

const TouchInputSimulator = preload("res://tests/touch_input_helper.gd")

const SCENES := {
	"v2_l1": "res://levels/scenes_v2/v2_l1_move.tscn",
	"v2_l2": "res://levels/scenes_v2/v2_l2_loop.tscn",
	"v2_l3": "res://levels/scenes_v2/v2_l3_echo.tscn",
	"v2_l4": "res://levels/scenes_v2/v2_l4_cooperation.tscn",
	"v2_l5": "res://levels/scenes_v2/v2_l5_latch.tscn",
	"v2_l6": "res://levels/scenes_v2/v2_l6_order.tscn",
	"v2_l8": "res://levels/scenes_v2/v2_l8_two_jobs.tscn",
	"v2_l7": "res://levels/scenes_v2/v2_l7_window.tscn",
	"v3_l1": "res://levels/scenes_v3/v3_l1_sensor_intro.tscn",
	"v3_l2": "res://levels/scenes_v3/v3_l2_sensor_echo.tscn",
	"v3_l4": "res://levels/scenes_v3/v3_l4_oneway_echo.tscn",
	"v3_l11": "res://levels/scenes_v3/v3_l11_or_gate.tscn",
	"v2_l10": "res://levels/scenes_v2/v2_l10_who.tscn",
	"v2_l11": "res://levels/scenes_v2/v2_l11_roles.tscn",
	"v3_l12": "res://levels/scenes_v3/v3_l12_capstone.tscn",
	"v2_l9": "res://levels/scenes_v2/v2_l9_hazard.tscn",
	"v3_l5": "res://levels/scenes_v3/v3_l5_movinglaser_intro.tscn",
	"v3_l15": "res://levels/scenes_v3/v3_l15_closingwall_intro.tscn",
	"v3_l17": "res://levels/scenes_v3/v3_l17_movingobstacle_intro.tscn",
	"v3_l14": "res://levels/scenes_v3/v3_l14_rotating_job.tscn",
	"v2_l12": "res://levels/scenes_v2/v2_l12_capstone.tscn",
	"v3_l9": "res://levels/scenes_v3/v3_l9_manual_commit.tscn",
	"v3_l10": "res://levels/scenes_v3/v3_l10_undo_echo.tscn",
	"v3_l22": "res://levels/scenes_v3/v3_l22_oneway_two_echoes.tscn",
	"v3_l23": "res://levels/scenes_v3/v3_l23_order_three_step.tscn",
	"v3_l24": "res://levels/scenes_v3/v3_l24_order_echo_split.tscn",
}

var _level: Node2D
var _player: CharacterBody2D
var _input: Node
var _session: GameSession
var _pressed := false
const ORIGIN := Vector2(500, 500)

var _dist_moved := 0.0
var _idle_ticks := 0
var _wait_ticks := 0
var _last_pos := Vector2.ZERO
var _deaths := 0
var _interactions := 0

func _press() -> void:
	if not _pressed:
		TouchInputSimulator.press_and_hold_drag(_input, ORIGIN, ORIGIN)
		_pressed = true

func _steer(dir: Vector2) -> void:
	_press()
	var d: Vector2 = dir.normalized() * 160.0 if dir.length() > 0.001 else Vector2.ZERO
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = ORIGIN + d
	_input._on_screen_drag(drag)

func _release() -> void:
	if _pressed:
		TouchInputSimulator.release(_input, ORIGIN)
		_pressed = false

func _tick(moving: bool) -> void:
	await physics_frame
	var p: Vector2 = _player.global_position
	if _last_pos != Vector2.ZERO:
		var d: float = _last_pos.distance_to(p)
		_dist_moved += d
		if not moving or d < 1.0:
			_idle_ticks += 1
	_last_pos = p
	var was_died: bool = _session.get("death_occurred_this_attempt") if false else false

func _go(target: Vector2, max_ticks: int, danger: Callable = Callable(), wait_counts: bool = false) -> int:
	var t := 0
	var start_loop_state: int = _session.state
	while t < max_ticks:
		var unsafe: bool = danger.is_valid() and danger.call()
		if unsafe:
			_release()
			if wait_counts:
				_wait_ticks += 1
		else:
			var dir: Vector2 = target - _player.global_position
			if dir.length() < 6.0:
				_release()
			else:
				_steer(dir)
		await _tick(not unsafe)
		t += 1
		if start_loop_state != GameSession.State.LOOP_RESET and _session.state == GameSession.State.LOOP_RESET:
			_deaths += 1
		start_loop_state = _session.state
		if _player.global_position.distance_to(target) < 18.0:
			break
		if _session.state == GameSession.State.LEVEL_COMPLETE:
			break
	_release()
	return t

func _wait_until(cond: Callable, max_ticks: int) -> int:
	var t := 0
	_release()
	while t < max_ticks:
		if cond.call() or _session.state == GameSession.State.LEVEL_COMPLETE:
			break
		await _tick(false)
		_wait_ticks += 1
		t += 1
	return t

func _end_loop(max_ticks: int) -> int:
	var start_loop: int = _session.loop_index
	_release()
	var t := 0
	while t < max_ticks:
		await _tick(false)
		_wait_ticks += 1
		t += 1
		if _session.loop_index > start_loop or _session.state == GameSession.State.LEVEL_COMPLETE:
			break
	return t

func _find_hazard(key: String) -> Node:
	for h in _level.get_hazards():
		if key in h:
			return h
	return null

func _start(id: String) -> void:
	var scene: PackedScene = load(SCENES[id])
	_level = scene.instantiate()
	root.add_child(_level)
	for i in 8:
		await physics_frame
	_player = _level.get("_player")
	_input = _player.get_node("MovementInput")
	_session = _level.get("_session")
	_dist_moved = 0.0
	_idle_ticks = 0
	_wait_ticks = 0
	_deaths = 0
	_interactions = 0
	_last_pos = Vector2.ZERO
	_pressed = false

func _finish(id: String, total_ticks: int, loops: int, results: Dictionary) -> void:
	_release()
	var completed: bool = _session.state == GameSession.State.LEVEL_COMPLETE
	var committed_echoes: int = _level.get("_echoes").size() if _level.get("_echoes") != null else loops
	results[id] = {
		"completed": completed,
		"ticks": total_ticks,
		"seconds": round((total_ticks / 60.0) * 100.0) / 100.0,
		"loops": loops,
		"committed_echoes": committed_echoes,
		"deaths": _deaths,
		"retries": _deaths,
		"movement_distance_px": round(_dist_moved),
		"wait_ticks": _wait_ticks,
		"idle_ticks": _idle_ticks,
		"input_path": "production (InputEventScreenTouch/Drag -> MovementInput.get_move_vector())",
	}
	print("REAL-INPUT %s solvable=%s ticks=%s (%.1fs) loops=%s deaths=%s wait=%s dist=%.0f" % [
		id, completed, total_ticks, total_ticks/60.0, loops, _deaths, _wait_ticks, _dist_moved])
	_level.queue_free()
	await physics_frame
	await physics_frame

func _run_level(target: String, results: Dictionary) -> void:
	var tt := 0
	var lp := 0
	match target:
		"v2_l1":
				await _start("v2_l1")
				tt = 0
				tt += await _go(Vector2(300, 810), 360)
				tt += await _go(Vector2(310, 850), 200)
				tt += await _go(Vector2(780, 850), 360)
				tt += await _go(Vector2(780, 1450), 360)
				await _finish("v2_l1", tt, 0, results)

				# L2 — S-corridor, loop-gated exit.
		"v2_l2":
				await _start("v2_l2")
				tt = 0; lp = 0
				tt += await _go(Vector2(300, 690), 280)
				tt += await _go(Vector2(780, 690), 280)
				tt += await _go(Vector2(780, 1040), 280)
				tt += await _go(Vector2(300, 1040), 280)
				tt += await _go(Vector2(300, 1080), 200)
				tt += await _go(Vector2(780, 1500), 440)
				tt += await _end_loop(840); lp += 1
				tt += await _go(Vector2(300, 690), 280)
				tt += await _go(Vector2(780, 690), 280)
				tt += await _go(Vector2(780, 1040), 280)
				tt += await _go(Vector2(300, 1040), 280)
				tt += await _go(Vector2(300, 1080), 200)
				tt += await _go(Vector2(780, 1500), 440)
				await _finish("v2_l2", tt, lp, results)

				# L3 — vertical wall, loop-gated exit.
		"v2_l3":
				await _start("v2_l3")
				tt = 0; lp = 0
				tt += await _go(Vector2(260, 900), 280)
				tt += await _go(Vector2(260, 1140), 280)
				tt += await _go(Vector2(820, 1140), 360)
				tt += await _go(Vector2(820, 1400), 280)
				tt += await _end_loop(1000); lp += 1
				tt += await _go(Vector2(260, 900), 280)
				tt += await _go(Vector2(260, 1140), 280)
				tt += await _go(Vector2(820, 1140), 360)
				tt += await _go(Vector2(820, 1400), 280)
				await _finish("v2_l3", tt, lp, results)

				# L4 — Plate (side bay) + Echo holds it; cooperation.
		"v2_l4":
				await _start("v2_l4")
				tt = 0; lp = 0
				tt += await _go(Vector2(880, 560), 360)
				tt += await _end_loop(1000); lp += 1
				tt += await _go(Vector2(540, 960), 360)
				tt += await _go(Vector2(540, 1400), 360)
				await _finish("v2_l4", tt, lp, results)

				# L5 — toggle latch (single loop, toggle above divider gate).
		"v2_l5":
				await _start("v2_l5")
				tt = 0
				tt += await _go(Vector2(760, 420), 280)
				tt += await _go(Vector2(540, 540), 280)
				tt += await _go(Vector2(540, 950), 280) # approach the gap.
				tt += await _go(Vector2(250, 1150), 360) # skirt the obstacle block (390,1000,300,300) on the left.
				tt += await _go(Vector2(250, 1400), 280)
				tt += await _go(Vector2(540, 1750), 360)
				await _finish("v2_l5", tt, 0, results)

				# L6 — two offset (zigzag) toggle-gated dividers.
		"v2_l6":
				await _start("v2_l6")
				tt = 0
				tt += await _go(Vector2(760, 500), 280)
				tt += await _go(Vector2(320, 800), 360)
				tt += await _go(Vector2(760, 1050), 440)
				tt += await _go(Vector2(760, 1300), 280)
				tt += await _go(Vector2(540, 1650), 360)
				await _finish("v2_l6", tt, 0, results)

				# L8 — twin-chamber toggles (AND) either side of a central wall.
		"v2_l8":
				await _start("v2_l8")
				tt = 0
				tt += await _go(Vector2(280, 420), 280) # stay above the vertical divider wall (526,450-950).
				tt += await _go(Vector2(280, 700), 280) # down into the left chamber, Toggle_A.
				tt += await _go(Vector2(280, 420), 280) # back above the wall.
				tt += await _go(Vector2(760, 420), 280)
				tt += await _go(Vector2(760, 700), 280) # down into the right chamber, Toggle_B.
				tt += await _go(Vector2(540, 1000), 360) # below the vertical wall's end (y=950), toward the gap.
				tt += await _go(Vector2(540, 1050), 200)
				tt += await _go(Vector2(540, 1700), 360)
				await _finish("v2_l8", tt, 0, results)

				# L7 — Timed Window: trigger pad, then cross gate within window.
		"v2_l7":
				await _start("v2_l7")
				tt = 0
				tt += await _go(Vector2(380, 850), 360)
				var win: Node = _find_hazard("window_ticks")
				tt += await _wait_until(func() -> bool: return win != null and win.is_open, 232)
				tt += await _go(Vector2(540, 1000), 200)
				tt += await _go(Vector2(540, 1300), 360)
				await _finish("v2_l7", tt, 0, results)

				# L9 — Timed Laser: choke point before a full-width beam.
		"v2_l9":
				await _start("v2_l9")
				tt = 0
				tt += await _go(Vector2(540, 800), 360)
				var laser9: Node = _find_hazard("warning_ticks")
				tt += await _wait_until(func() -> bool: return laser9 != null and int(laser9.phase) == 0, 680)
				tt += await _go(Vector2(780, 1000), 200)
				tt += await _go(Vector2(780, 1400), 360)
				await _finish("v2_l9", tt, 0, results)

				# L1 sensor intro — trigger offset, then cross gate within open window.
		"v3_l1":
				await _start("v3_l1")
				tt = 0
				tt += await _go(Vector2(160, 420), 280) # sensor at (540,900) offset(-220,0) -> trigger ~(320,900); approach zone.
				tt += await _go(Vector2(320, 900), 360)
				var sens1: Node = _find_hazard("open_ticks")
				tt += await _wait_until(func() -> bool: return sens1 != null and sens1.is_open, 520)
				tt += await _go(Vector2(700, 900), 280)
				tt += await _go(Vector2(700, 1200), 280)
				await _finish("v3_l1", tt, 0, results)

				# L2 sensor+echo: echo must trigger a side sensor while player crosses.
		"v3_l2":
				await _start("v3_l2")
				tt = 0; lp = 0
				# Loop 1: walk to the sensor trigger zone (position+offset = (870,600)) and linger.
				tt += await _go(Vector2(870, 600), 440)
				tt += await _end_loop(1000); lp += 1
				# Loop 2: current player heads for the gate at (540,1000) while echo re-triggers the sensor.
				tt += await _go(Vector2(540, 900), 440)
				var sens2: Node = _find_hazard("open_ticks")
				tt += await _wait_until(func() -> bool: return sens2 != null and sens2.is_open, 520)
				tt += await _go(Vector2(540, 1000), 200)
				tt += await _go(Vector2(540, 1500), 360)
				await _finish("v3_l2", tt, lp, results)

				# L4 (v3) one-way + toggle: commit through one-way corridor, then toggle.
		"v3_l4":
				await _start("v3_l4")
				tt = 0
				tt += await _go(Vector2(210, 600), 360)
				tt += await _go(Vector2(330, 500), 280) # above the one-way, approach from the permitted side.
				tt += await _go(Vector2(330, 700), 280) # cross the one-way (passable dir = (-1,0), corridor is on the left column).
				tt += await _go(Vector2(540, 1000), 360)
				tt += await _go(Vector2(540, 1400), 280)
				await _finish("v3_l4", tt, 0, results)

				# L11 OR-gate: either toggle suffices.
		"v3_l11":
				await _start("v3_l11")
				tt = 0
				tt += await _go(Vector2(350, 700), 360) # either toggle satisfies the OR-gate.
				tt += await _go(Vector2(540, 1000), 280) # cross the divider gap.
				tt += await _go(Vector2(540, 1045), 200) # laser is now only ~60px past the gate.
				var laser11: Node = _find_hazard("warning_ticks")
				tt += await _wait_until(func() -> bool: return laser11 != null and int(laser11.phase) == 0, 680)
				tt += await _go(Vector2(540, 1120), 200)
				tt += await _go(Vector2(540, 1750), 400)
				await _finish("v3_l11", tt, 0, results)

				# v2_l10 — Echo-only plate.
		"v2_l10":
				await _start("v2_l10")
				tt = 0; lp = 0
				tt += await _go(Vector2(700, 420), 280) # stay above/right of the obstacle block (440,480,200,280).
				tt += await _go(Vector2(820, 620), 280)
				tt += await _end_loop(1000); lp += 1
				tt += await _go(Vector2(700, 420), 280)
				tt += await _go(Vector2(540, 1000), 360)
				tt += await _go(Vector2(540, 1050), 200)
				tt += await _go(Vector2(540, 1600), 360)
				await _finish("v2_l10", tt, lp, results)

				# v2_l11 — Echo-only plate + Player-only plate, both AND-gate the same door.
		"v2_l11":
				await _start("v2_l11")
				tt = 0; lp = 0
				# extra_walls: band1 (90,700,340,28) blocks x:90-430 (gap x:430-990);
				# band2 (650,900,340,28) blocks x:650-990 (gap x:90-650).
				# Two prep loops: loop1's echo holds the Echo-only plate; loop2's
				# echo holds the (now ANY-filter) second plate; loop3 the live
				# player walks freely to the gate with both echoes still holding.
				tt += await _go(Vector2(700, 550), 280)
				tt += await _go(Vector2(820, 550), 200) # Plate_EchoOnly.
				tt += await _end_loop(1000); lp += 1
				tt += await _go(Vector2(700, 650), 280)
				tt += await _go(Vector2(700, 750), 200) # cross band1's gap (x>430).
				tt += await _go(Vector2(400, 850), 280)
				tt += await _go(Vector2(400, 950), 200) # cross band2's gap (x<650).
				tt += await _go(Vector2(250, 1100), 280) # second plate.
				tt += await _end_loop(1000); lp += 1
				tt += await _go(Vector2(700, 650), 280)
				tt += await _go(Vector2(700, 750), 200)
				tt += await _go(Vector2(540, 1000), 280)
				tt += await _go(Vector2(540, 1250), 280)
				tt += await _go(Vector2(540, 1750), 360)
				await _finish("v2_l11", tt, lp, results)

				# v3_l12 — chapter capstone: toggle chain + one-way + sensor.
		"v3_l12":
				await _start("v3_l12")
				tt = 0; lp = 0
				tt += await _go(Vector2(210, 600), 300) # Toggle_A.
				tt += await _go(Vector2(210, 400), 300) # now open after the wall-width geometry fix.
				tt += await _go(Vector2(760, 400), 400)
				tt += await _go(Vector2(760, 600), 300) # Toggle_B, approached from the open right side.
				tt += await _go(Vector2(540, 400), 400)
				tt += await _go(Vector2(540, 900), 350) # cross the divider gap.
				tt += await _go(Vector2(320, 1100), 500) # sensor trigger at (540,1400)+offset(-220,-300).
				var sens12: Node = _find_hazard("open_ticks")
				tt += await _wait_until(func() -> bool: return sens12 != null and sens12.is_open, 600)
				tt += await _go(Vector2(540, 1400), 400)
				tt += await _go(Vector2(540, 2150), 700)
				await _finish("v3_l12", tt, lp, results)

				# v3_l5 — Moving Laser: choke point, wait for clear, cross.
		"v3_l5":
				await _start("v3_l5")
				tt = 0
				tt += await _go(Vector2(540, 700), 440)
				var laser5: Node = _find_hazard("beam_radius")
				tt += await _wait_until(func() -> bool: return laser5 != null and (laser5.position.x < 420.0 or laser5.position.x > 660.0), 680)
				tt += await _go(Vector2(540, 1200), 520)
				await _finish("v3_l5", tt, 0, results)

				# v3_l15 — Cycling Wall: wait for open, cross.
		"v3_l15":
				await _start("v3_l15")
				tt = 0
				tt += await _go(Vector2(540, 700), 440)
				var wall15: Node = _find_hazard("open_ticks")
				tt += await _wait_until(func() -> bool: return wall15 != null and wall15.is_open, 680)
				tt += await _go(Vector2(540, 1200), 520)
				await _finish("v3_l15", tt, 0, results)

				# v3_l17 — Moving Obstacle in an open room: dodge live position.
		"v3_l17":
				await _start("v3_l17")
				tt = 0
				var obstacle17: Node = _find_hazard("travel_offset")
				var danger17 := func() -> bool:
					if obstacle17 == null:
						return false
					return _player.global_position.distance_to(obstacle17.position) < 110.0
				tt += await _go(Vector2(540, 1200), 840, danger17)
				await _finish("v3_l17", tt, 0, results)

				# v3_l14 — toggle then Rotating Hazard timing before Exit.
		"v3_l14":
				await _start("v3_l14")
				tt = 0
				tt += await _go(Vector2(280, 420), 200)
				tt += await _go(Vector2(280, 650), 200)
				tt += await _go(Vector2(280, 900), 200)
				var rot14: Node = _find_hazard("arm_length")
				var danger14 := func() -> bool:
					if rot14 == null:
						return false
					var arm_len: float = rot14.arm_length
					var tip: Vector2 = rot14.global_position + Vector2(arm_len, 0).rotated(rot14.rotation)
					var seg_a: Vector2 = rot14.global_position
					var ab: Vector2 = tip - seg_a
					var t: float = clampf((_player.global_position - seg_a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
					return (seg_a + ab * t).distance_to(_player.global_position) < 110.0
				tt += await _go(Vector2(540, 1050), 280)
				tt += await _go(Vector2(540, 1160), 280) # clear of the wall (bottom edge ~1114).
				# Hazard center (540,1450), arm_length=200 -> hugging x=280 keeps
				# horizontal distance 260 > arm_length at EVERY y, so no timing
				# is needed for this stretch at all.
				tt += await _go(Vector2(280, 1200), 280)
				tt += await _go(Vector2(280, 1700), 360)
				tt += await _go(Vector2(540, 1700), 280)
				await _finish("v3_l14", tt, 0, results)

				# v2_l12 — toggle + Timed Window combo.
		"v2_l12":
				await _start("v2_l12")
				tt = 0
				tt += await _go(Vector2(760, 480), 280) # Toggle_1.
				tt += await _go(Vector2(540, 700), 200) # cross the divider gap.
				tt += await _go(Vector2(380, 1050), 280) # window pad = position(540,1200)+pad_offset(-160,-150).
				var win12: Node = _find_hazard("window_ticks")
				tt += await _wait_until(func() -> bool: return win12 != null and win12.is_open, 280)
				tt += await _go(Vector2(540, 1050), 200) # cross the static wall-row gap.
				tt += await _go(Vector2(540, 1200), 200) # cross the window's own gate while open.
				tt += await _go(Vector2(540, 1700), 360)
				await _finish("v2_l12", tt, 0, results)

				# v3_l9 — single toggle, offset gap.
		"v3_l9":
				await _start("v3_l9")
				tt = 0
				tt += await _go(Vector2(540, 600), 360) # toggle-gated divider.
				tt += await _go(Vector2(360, 900), 280) # cross the (offset) gap.
				tt += await _go(Vector2(360, 945), 200) # carriage is now only ~86px past the gate.
				var laser9b: Node = _find_hazard("beam_radius")
				tt += await _wait_until(func() -> bool: return laser9b != null and (laser9b.position.x < 250.0 or laser9b.position.x > 470.0), 680)
				tt += await _go(Vector2(360, 1650), 500)
				await _finish("v3_l9", tt, 0, results)

				# v3_l10 — Echo-only plate, single divider.
		"v3_l10":
				await _start("v3_l10")
				tt = 0; lp = 0
				tt += await _go(Vector2(760, 600), 360) # Echo-hold Plate.
				tt += await _end_loop(1000); lp += 1
				tt += await _go(Vector2(540, 1000), 280) # cross the gap (echo now holding the plate).
				tt += await _go(Vector2(540, 1160), 280) # wait clear of the Cycling Wall.
				var wall10: Node = _find_hazard("open_ticks")
				tt += await _wait_until(func() -> bool: return wall10 != null and wall10.is_open, 680)
				tt += await _go(Vector2(540, 1650), 440)
				await _finish("v3_l10", tt, lp, results)

				# v3_l22 — two toggles behind two one-ways, echo_par=2.
		"v3_l22":
				await _start("v3_l22")
				tt = 0; lp = 0
				tt += await _go(Vector2(210, 600), 360)
				tt += await _go(Vector2(330, 500), 280)
				tt += await _go(Vector2(330, 700), 280)
				tt += await _end_loop(1160); lp += 1
				tt += await _go(Vector2(870, 600), 440)
				tt += await _go(Vector2(750, 500), 280)
				tt += await _go(Vector2(750, 700), 280)
				tt += await _go(Vector2(540, 1100), 360)
				tt += await _go(Vector2(540, 1500), 360)
				await _finish("v3_l22", tt, lp, results)

				# v3_l23 — three-step ordered toggles.
		"v3_l23":
				await _start("v3_l23")
				tt = 0
				tt += await _go(Vector2(230, 700), 280) # Toggle_A.
				tt += await _go(Vector2(540, 700), 200) # Toggle_B (after A).
				tt += await _go(Vector2(850, 700), 200) # Toggle_C (after B).
				tt += await _go(Vector2(540, 1000), 280) # cross the divider gap.
				var obstacle23: Node = _find_hazard("travel_offset")
				var danger23 := func() -> bool:
					if obstacle23 == null:
						return false
					return _player.global_position.distance_to(obstacle23.position) < 110.0
				tt += await _go(Vector2(540, 1650), 840, danger23)
				await _finish("v3_l23", tt, 0, results)

				# v3_l24 — capstone: echo-hold plate + toggle chain + one-way + rotating hazard.
		"v3_l24":
				await _start("v3_l24")
				tt = 0; lp = 0
				tt += await _go(Vector2(300, 650), 280)
				tt += await _end_loop(1480); lp += 1
				tt += await _go(Vector2(850, 500), 280)
				tt += await _go(Vector2(540, 900), 280)
				tt += await _go(Vector2(540, 1000), 200)
				tt += await _go(Vector2(230, 1150), 280)
				tt += await _go(Vector2(850, 1350), 360)
				var rot24: Node = _find_hazard("arm_length")
				var danger24 := func() -> bool:
					if rot24 == null:
						return false
					var tip: Vector2 = rot24.global_position + Vector2(rot24.arm_length, 0).rotated(rot24.rotation)
					var seg_a: Vector2 = rot24.global_position
					var ab: Vector2 = tip - seg_a
					var t: float = clampf((_player.global_position - seg_a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
					return (seg_a + ab * t).distance_to(_player.global_position) < 46.0
				tt += await _go(Vector2(540, 1750), 840, danger24)
				tt += await _go(Vector2(540, 1950), 456, danger24)
				tt += await _go(Vector2(540, 2450), 456)
				await _finish("v3_l24", tt, lp, results)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("usage: verify_real_input.gd -- <level_id>")
		quit(1)
		return
	var results: Dictionary = {}
	await _run_level(args[0], results)
	var f := FileAccess.open("res://dev_tools/campaign_redesign/real_input_result_%s.json" % args[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(results, "\t"))
	f.close()
	var ok: bool = results.get(args[0], {}).get("completed", false)
	quit(0 if ok else 1)
