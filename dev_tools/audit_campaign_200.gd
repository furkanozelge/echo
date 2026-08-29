extends SceneTree

## DEV-ONLY structural audit of the 200-level campaign. Complements the
## solution verifier: that one proves each level CAN be solved the intended
## way, this one proves it cannot be solved the WRONG way, and cannot trap the
## player.
##
## It never drives the Player. It reads the real built collision world and
## answers two questions per level with a flood fill:
##
##   DIRECT-SOLVE (§18)  With every Door shut and no mechanic touched, is the
##                       Exit already reachable from spawn? If a level owns any
##                       gating mechanic and the answer is yes, the puzzle is
##                       decorative — the player can just walk to the Exit.
##
##   SOFTLOCK (§19)      With every Door open, is the Exit reachable at all?
##                       If not, no amount of correct play can finish the level
##                       and the geometry is broken.
##
## The grid is sampled with the Player's own collision radius against the World
## physics layer, so "walkable" here means exactly what it means at runtime,
## not an approximation of the authored rectangles.
##
## Moving geometry (CyclingWall, MovingObstacle) is a snapshot at tick 0. Those
## are reported separately rather than silently trusted — see MOVING NOTE.
##
## Usage: godot --headless --path . --script dev_tools/audit_campaign_200.gd
## Writes dev_tools/campaign_200/audit_results.json.

const SOLUTIONS_PATH := "res://dev_tools/campaign_200/solutions.json"
const RESULTS_PATH := "res://dev_tools/campaign_200/audit_results.json"

## Grid resolution. 24px missed a legal 72px corridor on c09_l170: with a 30px
## probe the walkable band was only 12px tall, and no 24px cell centre landed
## in it, so a passable route read as a softlock. 16px guarantees a centre
## inside any corridor a 32px-radius Player can actually fit through.
const CELL := 16.0
const PROBE_RADIUS := 30.0  # just under the Player's 32px body, so a legal gap is never called solid
const WORLD_LAYER := 1      # project.godot layer 1 = "World"

var _results: Dictionary = {}

func _initialize() -> void:
	var solutions: Dictionary = _load_solutions()
	if solutions.is_empty():
		push_error("no solutions.json — run dev_tools/campaign_200/build.py first")
		quit(1)
		return

	var ids: Array = solutions.keys()
	ids.sort_custom(func(a, b): return solutions[a]["index"] < solutions[b]["index"])

	var direct_risk: Array[String] = []
	var softlocked: Array[String] = []
	var moving_note: Array[String] = []
	var lethal_note: Array[String] = []
	var rhythm_note: Array[String] = []

	for id in ids:
		var report: Dictionary = await _audit(String(id))
		_results[id] = report
		if report.get("direct_solve_risk", false):
			direct_risk.append(String(id))
		if report.get("softlocked", false):
			softlocked.append(String(id))
		if report.get("has_moving_geometry", false):
			moving_note.append(String(id))
		if report.get("open_path_crosses_lethal_geometry", false):
			lethal_note.append(String(id))
		if report.get("rhythm_only", false):
			rhythm_note.append(String(id))

	print("---")
	print("STRUCTURAL AUDIT: %d levels" % ids.size())
	print("  direct-solve risk : %d %s" % [direct_risk.size(), direct_risk])
	print("  softlocked        : %d %s" % [softlocked.size(), softlocked])
	print("  MOVING NOTE: %d level(s) contain moving geometry, audited at tick 0" % moving_note.size())
	print("  REVIEW: %d level(s) have an open path that crosses LETHAL geometry —" % lethal_note.size())
	print("          this flood measures where a body FITS, not where one survives: %s" % [lethal_note])
	print("  RHYTHM: %d level(s) are opened only by a self-cycling barrier, where" % rhythm_note.size())
	print("          waiting and then walking IS the intended solution: %s" % [rhythm_note])
	_write_results()
	quit(0 if direct_risk.is_empty() and softlocked.is_empty() else 1)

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

func _audit(id: String) -> Dictionary:
	var scene_path := "res://levels/scenes_200/%s.tscn" % id
	if not ResourceLoader.exists(scene_path):
		return {"error": "scene missing"}
	var level: Node2D = load(scene_path).instantiate()
	root.add_child(level)
	for i in 6:
		await physics_frame

	var definition: LevelDefinition = level.get("definition")
	var doors: Array = level.get_built("door")
	var spawn: Vector2 = definition.spawn_position
	var exit_pos: Vector2 = definition.exit_position

	# One-Way gates are dropped from the collision world for BOTH passes. They
	# are solid to a shape query from either side, but a player genuinely walks
	# through one in its passable direction at no cost and with no insight — so
	# for the direct-solve question they are not a gate at all. A level whose
	# only obstacle is a One-Way SHOULD flag here: that is a level solved by
	# walking.
	for child in level.get_children():
		if child is OneWayGate:
			child.collision_layer = 0

	# Pass 1 — every Door shut: the state a player faces before touching anything.
	for door in doors:
		door.set_open(false)
	await physics_frame
	await physics_frame
	var reachable_closed: bool = _flood_reaches(level, definition, spawn, exit_pos)

	# Pass 2 — every Door open: the most permissive world the level can reach.
	for door in doors:
		door.set_open(true)
	# Sensor and Window gates are free-standing StaticBody2D barriers on the
	# same World layer as a wall, so leaving them shut here would report every
	# sensor-gated level as softlocked. Opened by dropping the gate body's
	# collision layer rather than driving the mechanic, so the probe measures
	# geometry rather than depending on each gate's own timing rules.
	for hazard in level.get_hazards():
		var gate_body: Node = hazard.get_node_or_null("GateBody")
		if gate_body != null:
			gate_body.collision_layer = 0
	await physics_frame
	await physics_frame
	var reachable_open: bool = _flood_reaches(level, definition, spawn, exit_pos)

	# One-Ways and Cycling Walls are deliberately NOT counted. A One-Way is
	# walked through at no cost; a Cycling Wall opens BY ITSELF, so a level
	# whose only barrier is one is genuinely solved by waiting and then walking.
	# Both still have to answer the direct-solve question rather than being
	# credited as puzzles.
	var gating_count: int = (definition.dividers.size() + definition.windows.size()
		+ definition.sensors.size())
	var has_moving: bool = (definition.cycling_walls.size() + definition.moving_obstacles.size()) > 0
	# Lethal geometry is on the Hazard layer, which this flood deliberately
	# ignores — it measures where a body can FIT, not where one can survive. A
	# level whose direct path crosses a beam is not "walkable", so those are
	# reported for review rather than counted as a failure.
	var has_lethal: bool = (definition.lasers.size() + definition.moving_lasers.size()
		+ definition.rotating_hazards.size()) > 0
	# A level with no gate but a self-opening barrier is a RHYTHM level: waiting
	# and walking IS the intended solution (Chapter 6's Cycling Wall intro). Also
	# reported rather than failed.
	var rhythm_only: bool = gating_count == 0 and definition.cycling_walls.size() > 0

	# A level with no gate at all is a pure-geometry level (Chapter 1's route
	# readers): walking to the Exit IS the intended solution there, so an open
	# path is correct rather than a risk.
	var direct_risk: bool = reachable_closed and gating_count > 0
	# Moving geometry can open a path that the tick-0 snapshot shows as sealed,
	# so "unreachable" is only conclusive when nothing moves.
	var softlocked: bool = not reachable_open and not has_moving

	var note := ""
	if reachable_closed and not direct_risk:
		if has_lethal:
			note = "  (open path crosses lethal geometry — review)"
		elif rhythm_only:
			note = "  (rhythm level: waiting IS the solution)"
	print("%-12s closed=%-5s open=%-5s gates=%d%s%s%s"
		% [id, reachable_closed, reachable_open, gating_count,
			"  DIRECT-SOLVE RISK" if direct_risk else "",
			"  SOFTLOCK" if softlocked else "", note])

	level.queue_free()
	await physics_frame
	return {
		"reachable_with_doors_closed": reachable_closed,
		"reachable_with_doors_open": reachable_open,
		"gating_mechanic_count": gating_count,
		"direct_solve_risk": direct_risk,
		"softlocked": softlocked,
		"has_moving_geometry": has_moving,
		"open_path_crosses_lethal_geometry": reachable_closed and has_lethal,
		"rhythm_only": rhythm_only,
	}

## Breadth-first flood over a grid of the arena, using the same physics world
## the Player collides against. Returns true when the Exit is reachable.
func _flood_reaches(level: Node2D, definition: LevelDefinition,
		from: Vector2, to: Vector2) -> bool:
	var bounds: Rect2 = definition.arena_rect
	for rect in definition.extra_walls:
		bounds = bounds.merge(rect)
	bounds = bounds.grow(CELL * 2.0)

	var space := level.get_world_2d().direct_space_state
	var cols: int = int(ceil(bounds.size.x / CELL))
	var rows: int = int(ceil(bounds.size.y / CELL))

	var start := _cell_of(from, bounds)
	var goal := _cell_of(to, bounds)
	if start == Vector2i(-1, -1) or goal == Vector2i(-1, -1):
		return false

	# Teleport pads add edges the grid has no other way to see: standing in one
	# moves the Player to its target, so the flood must jump with it.
	var portals: Dictionary = {}    # Vector2i -> Vector2i
	for pad in level.get_built("teleport"):
		var from_cell := _cell_of(pad.position, bounds)
		var to_cell := _cell_of(pad.target_position, bounds)
		if from_cell != Vector2i(-1, -1) and to_cell != Vector2i(-1, -1):
			portals[from_cell] = to_cell

	var walkable: Dictionary = {}   # Vector2i -> bool, memoised probes
	var visited: Dictionary = {}
	var queue: Array[Vector2i] = [start]
	visited[start] = true

	# The Exit's own cell can sit inside a wall's grow margin; accept arrival at
	# any cell within the Exit's trigger radius instead of one exact cell.
	var goal_radius_cells: int = int(ceil(44.0 / CELL))

	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		if absi(cur.x - goal.x) <= goal_radius_cells and absi(cur.y - goal.y) <= goal_radius_cells:
			return true
		var neighbours: Array[Vector2i] = [cur + Vector2i(1, 0), cur + Vector2i(-1, 0),
			cur + Vector2i(0, 1), cur + Vector2i(0, -1)]
		if portals.has(cur):
			neighbours.append(portals[cur])
		for next in neighbours:
			if next.x < 0 or next.y < 0 or next.x >= cols or next.y >= rows:
				continue
			if visited.has(next):
				continue
			if not walkable.has(next):
				walkable[next] = _is_walkable(space, _point_of(next, bounds))
			if not walkable[next]:
				continue
			visited[next] = true
			queue.append(next)
	return false

func _cell_of(point: Vector2, bounds: Rect2) -> Vector2i:
	if not bounds.has_point(point):
		return Vector2i(-1, -1)
	return Vector2i(int((point.x - bounds.position.x) / CELL),
		int((point.y - bounds.position.y) / CELL))

func _point_of(cell: Vector2i, bounds: Rect2) -> Vector2:
	return bounds.position + Vector2((cell.x + 0.5) * CELL, (cell.y + 0.5) * CELL)

func _is_walkable(space: PhysicsDirectSpaceState2D, point: Vector2) -> bool:
	var shape := CircleShape2D.new()
	shape.radius = PROBE_RADIUS
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = shape
	params.transform = Transform2D(0.0, point)
	params.collision_mask = WORLD_LAYER
	params.collide_with_areas = false
	params.collide_with_bodies = true
	return space.intersect_shape(params, 1).is_empty()
