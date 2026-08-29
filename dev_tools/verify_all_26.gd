extends SceneTree

## DEV-ONLY deterministic solvability trace for all 26 live campaign
## levels. Same direct-velocity-drive pattern proven throughout this
## session (bypasses touch input, drives player.velocity + move_and_slide
## each physics tick). Writes dev_tools/campaign_redesign/solution_results.json
## with {level, completed, ticks, loops} per level.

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

var _results: Dictionary = {}
var _level: Node2D
var _player: CharacterBody2D
var _session: GameSession

func _seek(target: Vector2, speed: float = 420.0) -> void:
	var to_target: Vector2 = target - _player.global_position
	var dir: Vector2 = to_target.normalized() if to_target.length() > 4.0 else Vector2.ZERO
	_player.velocity = dir * speed
	_player.move_and_slide()

func _hold() -> void:
	_player.velocity = Vector2.ZERO
	_player.move_and_slide()

func _go(wp: Vector2, max_ticks: int, danger: Callable = Callable()) -> int:
	var t := 0
	while t < max_ticks:
		if danger.is_valid() and danger.call():
			_hold()
		else:
			_seek(wp)
		await physics_frame
		t += 1
		if _player.global_position.distance_to(wp) < 16.0:
			break
		if _session.state == GameSession.State.LEVEL_COMPLETE:
			break
	# Snap-settle: a few more ticks of tight seeking so the recorded/live
	# position sits precisely on the target (matters for plate/toggle
	# trigger radii), not just "close enough" per the loose arrival check.
	var settle := 0
	while settle < 20 and _session.state != GameSession.State.LEVEL_COMPLETE:
		_seek(wp, 200.0)
		await physics_frame
		t += 1
		settle += 1
		if _player.global_position.distance_to(wp) < 4.0:
			break
	return t

func _wait_until(cond: Callable, max_ticks: int) -> int:
	var t := 0
	while t < max_ticks:
		if cond.call() or _session.state == GameSession.State.LEVEL_COMPLETE:
			break
		_hold()
		await physics_frame
		t += 1
	return t

func _end_loop(max_ticks: int) -> int:
	var start_loop: int = _session.loop_index
	var t := 0
	while t < max_ticks:
		_hold()
		await physics_frame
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
	_player.set("_input_enabled", false)
	_session = _level.get("_session")

func _finish(id: String, total_ticks: int, loops: int) -> void:
	var completed: bool = _session.state == GameSession.State.LEVEL_COMPLETE
	_results[id] = {"completed": completed, "ticks": total_ticks, "loops": loops}
	print("ASSERT %s solvable=%s ticks=%s loops=%s state=%s pos=%s" % [id, completed, total_ticks, loops, _session.state, _player.global_position])
	_level.queue_free()
	await physics_frame
	await physics_frame

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 1:
		push_error("usage: verify_all_26.gd -- <level_id>")
		quit(1)
		return
	var target: String = args[0]
	var tt := 0
	var lp := 0
	match target:
		"v2_l1":
			# Full product convergence pass: redesigned from a single centered
			# bar with open gaps on BOTH sides (no real routing decision) to
			# one wall spanning x:140-700 at y:700-728, open only on the right
			# (x:700-940) — the player must shift right before continuing down.
			await _start("v2_l1")
			tt = 0
			tt += await _go(Vector2(780, 650), 150)
			tt += await _go(Vector2(780, 1450), 200)
			await _finish("v2_l1", tt, 0)

			# L2 — S-corridor, loop-gated exit.
		"v2_l2":
			await _start("v2_l2")
			tt = 0; lp = 0
			tt += await _go(Vector2(300, 690), 150)
			tt += await _go(Vector2(780, 690), 150)
			tt += await _go(Vector2(780, 1040), 150)
			tt += await _go(Vector2(300, 1040), 150)
			tt += await _go(Vector2(300, 1080), 100)
			tt += await _go(Vector2(780, 1500), 250)
			tt += await _end_loop(500); lp += 1
			tt += await _go(Vector2(300, 690), 150)
			tt += await _go(Vector2(780, 690), 150)
			tt += await _go(Vector2(780, 1040), 150)
			tt += await _go(Vector2(300, 1040), 150)
			tt += await _go(Vector2(300, 1080), 100)
			tt += await _go(Vector2(780, 1500), 250)
			await _finish("v2_l2", tt, lp)

			# L3 — vertical wall, loop-gated exit.
		"v2_l3":
			await _start("v2_l3")
			tt = 0; lp = 0
			tt += await _go(Vector2(260, 900), 150)
			tt += await _go(Vector2(260, 1140), 150)
			tt += await _go(Vector2(820, 1140), 200)
			tt += await _go(Vector2(820, 1400), 150)
			tt += await _end_loop(600); lp += 1
			tt += await _go(Vector2(260, 900), 150)
			tt += await _go(Vector2(260, 1140), 150)
			tt += await _go(Vector2(820, 1140), 200)
			tt += await _go(Vector2(820, 1400), 150)
			await _finish("v2_l3", tt, lp)

			# L4 — Plate (side bay) + Echo holds it; cooperation.
		"v2_l4":
			# Full product convergence pass: divider gap shifted from centered
			# (x=540) to x=360 (gap_center_x_offset=-180) so the route reads
			# as a real diagonal S -- Echo holds the RIGHT-side plate (880),
			# live Player crosses on the LEFT, then doubles back right to the
			# centered Exit -- instead of a straight drop through dead center.
			await _start("v2_l4")
			tt = 0; lp = 0
			tt += await _go(Vector2(880, 560), 200)
			tt += await _end_loop(600); lp += 1
			tt += await _go(Vector2(360, 960), 200)
			tt += await _go(Vector2(540, 1400), 200)
			await _finish("v2_l4", tt, lp)

			# L5 — toggle latch (single loop, toggle above divider gate).
		"v2_l5":
			await _start("v2_l5")
			tt = 0
			tt += await _go(Vector2(760, 420), 150)
			tt += await _go(Vector2(540, 540), 150)
			tt += await _go(Vector2(540, 950), 150) # approach the gap.
			tt += await _go(Vector2(250, 1150), 200) # skirt the obstacle block (390,1000,300,300) on the left.
			tt += await _go(Vector2(250, 1400), 150)
			tt += await _go(Vector2(540, 1750), 200)
			await _finish("v2_l5", tt, 0)

			# L6 — two offset (zigzag) toggle-gated dividers.
		"v2_l6":
			await _start("v2_l6")
			tt = 0
			tt += await _go(Vector2(760, 500), 150)
			tt += await _go(Vector2(320, 800), 200)
			tt += await _go(Vector2(760, 1050), 250)
			tt += await _go(Vector2(760, 1300), 150)
			tt += await _go(Vector2(540, 1650), 200)
			await _finish("v2_l6", tt, 0)

			# L8 — twin-chamber toggles (AND) either side of a central wall.
		"v2_l8":
			await _start("v2_l8")
			tt = 0
			tt += await _go(Vector2(280, 420), 150) # stay above the vertical divider wall (526,450-950).
			tt += await _go(Vector2(280, 700), 150) # down into the left chamber, Toggle_A.
			tt += await _go(Vector2(280, 420), 150) # back above the wall.
			tt += await _go(Vector2(760, 420), 150)
			tt += await _go(Vector2(760, 700), 150) # down into the right chamber, Toggle_B.
			tt += await _go(Vector2(540, 1000), 200) # below the vertical wall's end (y=950), toward the gap.
			tt += await _go(Vector2(540, 1050), 100)
			tt += await _go(Vector2(540, 1700), 200)
			await _finish("v2_l8", tt, 0)

			# L7 — Timed Window: trigger pad, then cross gate within window.
		"v2_l7":
			await _start("v2_l7")
			tt = 0
			tt += await _go(Vector2(380, 850), 200)
			var win: Node = _find_hazard("window_ticks")
			tt += await _wait_until(func() -> bool: return win != null and win.is_open, 120)
			tt += await _go(Vector2(540, 1000), 100)
			tt += await _go(Vector2(540, 1300), 200)
			await _finish("v2_l7", tt, 0)

			# L9 — Timed Laser: choke point before a full-width beam.
		"v2_l9":
			await _start("v2_l9")
			tt = 0
			tt += await _go(Vector2(540, 800), 200)
			var laser9: Node = _find_hazard("warning_ticks")
			tt += await _wait_until(func() -> bool: return laser9 != null and int(laser9.phase) == 0, 400)
			tt += await _go(Vector2(780, 1000), 100)
			tt += await _go(Vector2(780, 1400), 200)
			await _finish("v2_l9", tt, 0)

			# L1 sensor intro — trigger offset, then cross gate within open window.
		"v3_l1":
			await _start("v3_l1")
			tt = 0
			tt += await _go(Vector2(160, 420), 150) # sensor at (540,900) offset(-220,0) -> trigger ~(320,900); approach zone.
			tt += await _go(Vector2(320, 900), 200)
			var sens1: Node = _find_hazard("open_ticks")
			tt += await _wait_until(func() -> bool: return sens1 != null and sens1.is_open, 300)
			tt += await _go(Vector2(700, 900), 150)
			tt += await _go(Vector2(700, 1200), 150)
			await _finish("v3_l1", tt, 0)

			# L2 sensor+echo: echo must trigger a side sensor while player crosses.
		"v3_l2":
			await _start("v3_l2")
			tt = 0; lp = 0
			# Loop 1: walk to the sensor trigger zone (position+offset = (870,600)) and linger.
			tt += await _go(Vector2(870, 600), 250)
			tt += await _end_loop(600); lp += 1
			# Loop 2: current player heads for the gate at (540,1000) while echo re-triggers the sensor.
			tt += await _go(Vector2(540, 900), 250)
			var sens2: Node = _find_hazard("open_ticks")
			tt += await _wait_until(func() -> bool: return sens2 != null and sens2.is_open, 300)
			tt += await _go(Vector2(540, 1000), 100)
			tt += await _go(Vector2(540, 1500), 200)
			await _finish("v3_l2", tt, lp)

			# L4 (v3) one-way + toggle: commit through one-way corridor, then toggle.
		"v3_l4":
			await _start("v3_l4")
			tt = 0
			tt += await _go(Vector2(210, 600), 200)
			tt += await _go(Vector2(330, 500), 150) # above the one-way, approach from the permitted side.
			tt += await _go(Vector2(330, 700), 150) # cross the one-way (passable dir = (-1,0), corridor is on the left column).
			tt += await _go(Vector2(540, 1000), 200)
			tt += await _go(Vector2(540, 1400), 150)
			await _finish("v3_l4", tt, 0)

			# L11 OR-gate: either toggle suffices.
		"v3_l11":
			await _start("v3_l11")
			tt = 0
			tt += await _go(Vector2(350, 700), 200) # either toggle satisfies the OR-gate.
			tt += await _go(Vector2(540, 1000), 150) # cross the divider gap.
			# Laser is now only ~60px past the gate (position moved from
			# 1250->1075) -- no comfortable safe room between the two;
			# opening the gate and reading the laser's cycle happen in the
			# same tight zone, coupling the two mechanics' timing.
			tt += await _go(Vector2(540, 1045), 100)
			var laser11: Node = _find_hazard("warning_ticks")
			tt += await _wait_until(func() -> bool: return laser11 != null and int(laser11.phase) == 0, 400)
			tt += await _go(Vector2(540, 1120), 100)
			tt += await _go(Vector2(540, 1750), 250)
			await _finish("v3_l11", tt, 0)

			# v2_l10 — Echo-only plate.
		"v2_l10":
			# Full product convergence pass: divider gap shifted from centered
			# (x=540) to x=720 (gap_center_x_offset=180), mirroring v2_l4's
			# offset the other direction -- Echo holds the RIGHT-side
			# ECHO_ONLY plate, live Player crosses right near where the
			# plate was, then doubles back left to the centered Exit.
			await _start("v2_l10")
			tt = 0; lp = 0
			tt += await _go(Vector2(700, 420), 150) # stay above/right of the obstacle block (440,480,200,280).
			tt += await _go(Vector2(820, 620), 150)
			tt += await _end_loop(600); lp += 1
			tt += await _go(Vector2(700, 420), 150)
			tt += await _go(Vector2(720, 1000), 200)
			tt += await _go(Vector2(720, 1050), 100)
			tt += await _go(Vector2(540, 1600), 200)
			await _finish("v2_l10", tt, lp)

			# v2_l11 — Echo-only plate + Player-only plate, both AND-gate the same door.
		"v2_l11":
			await _start("v2_l11")
			tt = 0; lp = 0
			# extra_walls: band1 (90,700,340,28) blocks x:90-430 (gap x:430-990);
			# band2 (650,900,340,28) blocks x:650-990 (gap x:90-650).
			# Two prep loops: loop1's echo holds the Echo-only plate; loop2's
			# echo holds the (now ANY-filter) second plate; loop3 the live
			# player walks freely to the gate with both echoes still holding.
			tt += await _go(Vector2(700, 550), 150)
			tt += await _go(Vector2(820, 550), 100) # Plate_EchoOnly.
			tt += await _end_loop(600); lp += 1
			tt += await _go(Vector2(700, 650), 150)
			tt += await _go(Vector2(700, 750), 100) # cross band1's gap (x>430).
			tt += await _go(Vector2(400, 850), 150)
			tt += await _go(Vector2(400, 950), 100) # cross band2's gap (x<650).
			tt += await _go(Vector2(250, 1100), 150) # second plate.
			tt += await _end_loop(600); lp += 1
			tt += await _go(Vector2(700, 650), 150)
			tt += await _go(Vector2(700, 750), 100)
			tt += await _go(Vector2(540, 1000), 150)
			tt += await _go(Vector2(540, 1250), 150)
			tt += await _go(Vector2(540, 1750), 200)
			await _finish("v2_l11", tt, lp)

			# v3_l12 — chapter capstone: toggle chain + one-way + sensor.
		"v3_l12":
			await _start("v3_l12")
			tt = 0; lp = 0
			tt += await _go(Vector2(210, 600), 110) # Toggle_A.
			# Root cause of the earlier stuck runs (confirmed via exhaustive
			# collision-shape inspection and directional sweep tests, not
			# inference): the extra_walls (90,500,240,28)/(90,700,240,28)
			# fully sealed the x:90-330 pocket top and bottom, and the
			# OneWayGate at (330,600) size(200,28) only permits LEFTWARD
			# passage -- once inside (entering leftward is allowed), there
			# was NO way back out rightward anywhere in y:530-699 (verified
			# via direct horizontal/vertical velocity sweeps at multiple
			# fixed rows), a genuine level-geometry trap, not a bot artifact.
			# Fixed at the level-data layer (v3_l12.tres): shortened both
			# wall bands from width 240 to 100 so Toggle_A's own position
			# (x=210) now sits just past the wall's edge, opening a real
			# vertical bypass around the one-way gate entirely.
			tt += await _go(Vector2(210, 400), 150) # now open after the wall-width fix.
			tt += await _go(Vector2(760, 400), 200)
			tt += await _go(Vector2(760, 600), 150) # Toggle_B, approached from the open right side.
			tt += await _go(Vector2(540, 400), 200)
			tt += await _go(Vector2(540, 900), 150) # cross the divider gap.
			tt += await _go(Vector2(320, 1100), 200) # sensor trigger at (540,1400)+offset(-220,-300).
			var sens12: Node = _find_hazard("open_ticks")
			tt += await _wait_until(func() -> bool: return sens12 != null and sens12.is_open, 350)
			tt += await _go(Vector2(540, 1400), 150)
			tt += await _go(Vector2(540, 2150), 300)
			await _finish("v3_l12", tt, lp)

			# v3_l5 — Moving Laser: choke point, wait for clear, cross.
		"v3_l5":
			await _start("v3_l5")
			tt = 0
			tt += await _go(Vector2(540, 700), 250)
			var laser5: Node = _find_hazard("beam_radius")
			tt += await _wait_until(func() -> bool: return laser5 != null and (laser5.position.x < 420.0 or laser5.position.x > 660.0), 400)
			tt += await _go(Vector2(540, 1200), 300)
			await _finish("v3_l5", tt, 0)

			# v3_l15 — Cycling Wall: wait for open, cross.
		"v3_l15":
			await _start("v3_l15")
			tt = 0
			tt += await _go(Vector2(540, 700), 250)
			var wall15: Node = _find_hazard("open_ticks")
			tt += await _wait_until(func() -> bool: return wall15 != null and wall15.is_open, 400)
			tt += await _go(Vector2(540, 1200), 300)
			await _finish("v3_l15", tt, 0)

			# v3_l17 — Moving Obstacle in an open room: dodge live position.
		"v3_l17":
			await _start("v3_l17")
			tt = 0
			var obstacle17: Node = _find_hazard("travel_offset")
			var danger17 := func() -> bool:
				if obstacle17 == null:
					return false
				return _player.global_position.distance_to(obstacle17.position) < 110.0
			tt += await _go(Vector2(540, 1200), 500, danger17)
			await _finish("v3_l17", tt, 0)

			# v3_l14 — toggle then Rotating Hazard timing before Exit.
		"v3_l14":
			await _start("v3_l14")
			tt = 0
			tt += await _go(Vector2(280, 420), 100)
			tt += await _go(Vector2(280, 650), 100)
			tt += await _go(Vector2(280, 900), 100)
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
			tt += await _go(Vector2(540, 1050), 150)
			tt += await _go(Vector2(540, 1160), 150) # clear of the wall (bottom edge ~1114).
			# Hazard center (540,1450), arm_length=200 -> hugging x=280 keeps
			# horizontal distance 260 > arm_length at EVERY y, so no timing
			# is needed for this stretch at all.
			tt += await _go(Vector2(280, 1200), 150)
			tt += await _go(Vector2(280, 1700), 200)
			tt += await _go(Vector2(540, 1700), 150)
			await _finish("v3_l14", tt, 0)

			# v2_l12 — toggle + Timed Window combo.
		"v2_l12":
			await _start("v2_l12")
			tt = 0
			tt += await _go(Vector2(760, 480), 150) # Toggle_1.
			tt += await _go(Vector2(540, 700), 100) # cross the divider gap.
			tt += await _go(Vector2(380, 1050), 150) # window pad = position(540,1200)+pad_offset(-160,-150).
			var win12: Node = _find_hazard("window_ticks")
			tt += await _wait_until(func() -> bool: return win12 != null and win12.is_open, 150)
			tt += await _go(Vector2(540, 1050), 100) # cross the static wall-row gap.
			tt += await _go(Vector2(540, 1200), 100) # cross the window's own gate while open.
			tt += await _go(Vector2(540, 1700), 200)
			await _finish("v2_l12", tt, 0)

			# v3_l9 — single toggle, offset gap.
		"v3_l9":
			await _start("v3_l9")
			tt = 0
			tt += await _go(Vector2(540, 600), 200) # toggle-gated divider.
			tt += await _go(Vector2(360, 900), 150) # cross the (offset) gap.
			# Carriage is now only ~86px past the gate (position moved from
			# 1200->1000) -- committing through the gate immediately puts
			# the player near the sweep, so the carriage's live position
			# has to already be part of the crossing decision.
			tt += await _go(Vector2(360, 945), 100)
			var laser9b: Node = _find_hazard("beam_radius")
			tt += await _wait_until(func() -> bool: return laser9b != null and (laser9b.position.x < 250.0 or laser9b.position.x > 470.0), 400)
			tt += await _go(Vector2(360, 1650), 300)
			await _finish("v3_l9", tt, 0)

			# v3_l10 — Echo-only plate, single divider.
		"v3_l10":
			await _start("v3_l10")
			tt = 0; lp = 0
			tt += await _go(Vector2(760, 600), 200) # Echo-hold Plate.
			tt += await _end_loop(600); lp += 1
			tt += await _go(Vector2(540, 1000), 150) # cross the gap (echo now holding the plate).
			tt += await _go(Vector2(540, 1160), 150) # wait clear of the Cycling Wall.
			var wall10: Node = _find_hazard("open_ticks")
			tt += await _wait_until(func() -> bool: return wall10 != null and wall10.is_open, 400)
			tt += await _go(Vector2(540, 1650), 250)
			await _finish("v3_l10", tt, lp)

			# v3_l22 — two toggles behind two one-ways, echo_par=2.
		"v3_l22":
			await _start("v3_l22")
			tt = 0; lp = 0
			tt += await _go(Vector2(210, 600), 200)
			tt += await _go(Vector2(330, 500), 150)
			tt += await _go(Vector2(330, 700), 150)
			tt += await _end_loop(700); lp += 1
			tt += await _go(Vector2(870, 600), 250)
			tt += await _go(Vector2(750, 500), 150)
			tt += await _go(Vector2(750, 700), 150)
			tt += await _go(Vector2(540, 1100), 200)
			tt += await _go(Vector2(540, 1500), 200)
			await _finish("v3_l22", tt, lp)

			# v3_l23 — three-step ordered toggles.
		"v3_l23":
			await _start("v3_l23")
			tt = 0
			tt += await _go(Vector2(230, 700), 150) # Toggle_A.
			tt += await _go(Vector2(540, 700), 100) # Toggle_B (after A).
			tt += await _go(Vector2(850, 700), 100) # Toggle_C (after B).
			tt += await _go(Vector2(540, 1000), 150) # cross the divider gap.
			var obstacle23: Node = _find_hazard("travel_offset")
			var danger23 := func() -> bool:
				if obstacle23 == null:
					return false
				return _player.global_position.distance_to(obstacle23.position) < 110.0
			tt += await _go(Vector2(540, 1650), 500, danger23)
			await _finish("v3_l23", tt, 0)

			# v3_l24 — capstone: echo-hold plate + toggle chain + one-way + rotating hazard.
		"v3_l24":
			await _start("v3_l24")
			tt = 0; lp = 0
			tt += await _go(Vector2(300, 650), 150)
			tt += await _end_loop(900); lp += 1
			tt += await _go(Vector2(850, 500), 150)
			tt += await _go(Vector2(540, 900), 150)
			tt += await _go(Vector2(540, 1000), 100)
			tt += await _go(Vector2(230, 1150), 150)
			tt += await _go(Vector2(850, 1350), 200)
			var rot24: Node = _find_hazard("arm_length")
			var danger24 := func() -> bool:
				if rot24 == null:
					return false
				var tip: Vector2 = rot24.global_position + Vector2(rot24.arm_length, 0).rotated(rot24.rotation)
				var seg_a: Vector2 = rot24.global_position
				var ab: Vector2 = tip - seg_a
				var t: float = clampf((_player.global_position - seg_a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
				return (seg_a + ab * t).distance_to(_player.global_position) < 46.0
			tt += await _go(Vector2(540, 1750), 500, danger24)
			tt += await _go(Vector2(540, 1950), 260, danger24)
			tt += await _go(Vector2(540, 2450), 260)
			await _finish("v3_l24", tt, lp)
		_:
			push_error("unknown level id: %s" % target)
			quit(1)
			return
	var f := FileAccess.open("res://dev_tools/campaign_redesign/solution_results_%s.json" % target, FileAccess.WRITE)
	f.store_string(JSON.stringify(_results, "\t"))
	f.close()
	var ok: bool = _results.get(target, {}).get("completed", false)
	quit(0 if ok else 1)
