class_name HazardKit3D
extends RefCounted

## Shared physical vocabulary for the timed/moving/rotating hazard family
## — TimedLaser3D, MovingLaser3D, RotatingHazard3D all build from these
## two pieces so a player reads them as ONE manufactured hazard product
## line (same emitter proportions, same aperture language, same rail
## treatment) even though each hazard is functionally distinct.
##
## Mechanic-family polish pass: replaces the earlier "floating dot /
## bright debug line" language (bare CSGSphere3D orbs, flat bright-white
## CSGBox3D trails) with a housed emitter socket and a machined rail —
## the same paired light/dark ribbon technique FloorGrooves3D already
## uses for floor engravings, so a hazard's travel track reads as CUT
## INTO the board rather than drawn on top of it.

## A small graphite housing with a bronze collar and a hazard-tinted
## aperture lens — used as a FIXED emitter post (TimedLaser), a MOVING
## carriage (MovingLaser), and the ROTATING pivot hub (RotatingHazard).
## Returns a root with children named "Housing"/"Collar"/"Aperture" —
## callers needing to swap the aperture's material per-state (phase,
## armed/dormant) do so via `root.get_node("Aperture")`.
static func build_emitter_socket(radius_units: float, aperture_material: StandardMaterial3D) -> Node3D:
	var root := Node3D.new()
	root.name = "HazardSocket"

	var housing := CSGCylinder3D.new()
	housing.name = "Housing"
	housing.radius = radius_units
	housing.height = radius_units * 0.9
	housing.sides = 20
	housing.position = Vector3(0, radius_units * 0.45, 0)
	housing.material = Materials3D.wall_top()
	root.add_child(housing)

	var collar := CSGTorus3D.new()
	collar.name = "Collar"
	collar.inner_radius = radius_units * 0.66
	collar.outer_radius = radius_units * 0.84
	collar.sides = 8
	collar.ring_sides = 12
	collar.position = Vector3(0, radius_units * 0.86, 0)
	collar.material = Materials3D.bronze()
	root.add_child(collar)

	var aperture := CSGCylinder3D.new()
	aperture.name = "Aperture"
	aperture.radius = radius_units * 0.5
	aperture.height = 0.02
	aperture.sides = 16
	aperture.position = Vector3(0, radius_units * 0.91, 0)
	aperture.material = aperture_material
	root.add_child(aperture)

	return root

## A recessed machined channel between two LOCAL points (same paired
## dark/light ribbon technique as FloorGrooves3D._add_channel — a light-
## catching edge next to a shadowed edge is what reads as CUT rather than
## painted on), capped with two small end-stop terminals. Replaces the
## earlier bright flat-white/pale trail lines.
##
## `base_elevation` is the ABSOLUTE local Y (in the CALLER's own root
## space) the floor sits at — callers whose root already carries
## Board3D.floor_top_y (TimedLaser3D/MovingLaser3D's convention) pass a
## near-zero value; callers whose root sits at elevation 0 because they
## nest a Wall3D child (MovingObstacle3D) pass Board3D.floor_top_y
## itself. Every offset below is ADDITIVE from that base, never
## multiplicative — a multiplicative lift only behaves for near-zero
## bases and silently mis-elevates everything when a caller's base is a
## real absolute height (the exact bug an earlier pass shipped here).
static func build_rail(local_a: Vector3, local_b: Vector3, width_units: float, base_elevation: float) -> Node3D:
	var root := Node3D.new()
	root.name = "HazardRail"

	var dir: Vector3 = (local_b - local_a)
	var length: float = dir.length()
	if length < 0.001:
		return root
	dir = dir / length
	var normal := Vector3(-dir.z, 0, dir.x)
	var gap := width_units * 0.16

	# Muted toward the floor tone, same restraint FloorGrooves3D applies to
	# its own quieter seams — full-strength groove_light() read as a
	# bright drawn line at this rail's narrow width instead of a cut
	# channel (mechanic-family QA: too close to the earlier debug-line
	# look this whole pass exists to fix). A first attempt at 0.5/0.6
	# strength was still visibly BRIGHTER than the floor itself
	# (groove_light's base value already exceeds floor_ivory's, so even a
	# 50% lerp toward floor stays above it) — needed much lower strength,
	# matching FloorGrooves3D's own quietest upper-chamber seams (~0.15).
	# Visual overhaul (mechanic physical-presence pass): raised from 0.22 —
	# at the old strength the groove itself all but vanished at phone
	# scale, leaving only the two end-stop terminals visible and reading
	# as unrelated "floating dots" rather than a connected track
	# (mechanic-family QA on Moving Obstacle/Moving Laser). Still well
	# below FloorGrooves3D's own strongest structural seams — a
	# FUNCTIONAL rail is allowed to read more clearly than an ambient
	# engraving (the brief's own floor-groove discipline).
	var floor_tone := Color(0.752, 0.726, 0.676)
	var dark := Materials3D.groove_dark()
	var light := Materials3D.groove_light()
	dark.albedo_color = floor_tone.lerp(dark.albedo_color, 0.34)
	light.albedo_color = floor_tone.lerp(light.albedo_color, 0.34)

	var st_dark := SurfaceTool.new()
	st_dark.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rail_quad(st_dark, local_a, local_b, normal, -gap, width_units * 0.5, base_elevation + 0.004)
	root.add_child(BoardMesh.instance(st_dark.commit(), dark, false))

	var st_light := SurfaceTool.new()
	st_light.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rail_quad(st_light, local_a, local_b, normal, gap, width_units * 0.5, base_elevation + 0.006)
	root.add_child(BoardMesh.instance(st_light.commit(), light, false))

	for p in [local_a, local_b]:
		var stop := CSGCylinder3D.new()
		stop.name = "EndStop"
		stop.radius = width_units * 0.62
		stop.height = 0.05
		stop.sides = 14
		stop.position = Vector3(p.x, base_elevation + 0.025, p.z)
		stop.material = Materials3D.wall_top()
		root.add_child(stop)

	return root

static func _rail_quad(st: SurfaceTool, a: Vector3, b: Vector3, normal: Vector3, offset: float, half_width: float, y: float) -> void:
	var a_in: Vector3 = Vector3(a.x, y, a.z) + normal * (offset - half_width)
	var a_out: Vector3 = Vector3(a.x, y, a.z) + normal * (offset + half_width)
	var b_in: Vector3 = Vector3(b.x, y, b.z) + normal * (offset - half_width)
	var b_out: Vector3 = Vector3(b.x, y, b.z) + normal * (offset + half_width)
	BoardMesh._quad(st, a_in, a_out, b_out, b_in, Vector3.UP)
