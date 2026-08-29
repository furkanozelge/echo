class_name Exit3D
extends RefCounted

## Exit as a small, delicate HEXAGONAL socket — matches
## dev_tools/reference/approved_target.png's Exit crop directly: a thin
## pale-stone hex frame, a soft mint-gradient fill, and a 5-petal lotus/
## sprout motif (one tall center petal, two mid petals, two short outer
## petals), not the "three straight bars" placeholder this file used to
## draw. Each ring is a genuine annulus via CSG subtraction, so inner
## layers are visible through the opening below, not occluded by a wider
## disc above them.

## Visual overhaul (Exit prominence, Round 4B): raised from 0.98 — the
## Exit was found risking disappearing into large sparse boards.
## Restrained bump only (about a dime's worth of extra radius), not the
## "modest presentation-scale increase" turning into a redesign.
static var VISUAL_SCALE := 1.10

static func _hex_annulus(outer_r: float, inner_r: float, height: float, y: float, material: StandardMaterial3D) -> Node3D:
	var comb := CSGCombiner3D.new()
	var outer := CSGCylinder3D.new()
	outer.radius = outer_r
	outer.height = height
	outer.sides = 6
	outer.material = material
	comb.add_child(outer)
	var hole := CSGCylinder3D.new()
	hole.radius = inner_r
	hole.height = height + 0.05
	hole.sides = 6
	hole.operation = CSGShape3D.OPERATION_SUBTRACTION
	comb.add_child(hole)
	comb.position = Vector3(0, y, 0)
	return comb

## One lotus petal: a thin flattened diamond, tapered narrower at the
## base than the tip so it reads as pointed rather than a rhombus. Built
## from two stacked triangles via CSGPolygon3D so the taper is real
## geometry, not a hopeful rotation of a symmetric box.
static func _petal(length: float, width: float, material: StandardMaterial3D) -> CSGPolygon3D:
	var poly := CSGPolygon3D.new()
	# Rounded leaf: widest just above centre, tapering to a point at the
	# tip and to a narrow stem at the base. The earlier 5-point version
	# was widest BELOW centre, which read as a spiky frond rather than
	# the target's broad lotus petal.
	var pts := PackedVector2Array([
		Vector2(0, length * 0.5), # tip.
		Vector2(width * 0.40, length * 0.14),
		Vector2(width * 0.5, -length * 0.10),
		Vector2(width * 0.24, -length * 0.42),
		Vector2(0, -length * 0.5), # base.
		Vector2(-width * 0.24, -length * 0.42),
		Vector2(-width * 0.5, -length * 0.10),
		Vector2(-width * 0.40, length * 0.14),
	])
	poly.polygon = pts
	poly.mode = CSGPolygon3D.MODE_DEPTH
	poly.depth = 0.01
	poly.material = material
	return poly

static func build(radius_px: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Exit3D"
	var r: float = radius_px * Geo3DUtils.UNITS_PER_PX * VISUAL_SCALE

	# THREE thin nested rims, each a step lower — the target's frame is a
	# set of fine concentric outlines, not one fat band, and the mint
	# chamber fills most of the socket rather than sitting in a wide
	# collar. Each ring is deliberately narrow (~0.1r) so the steps read
	# as machined edges.
	root.add_child(_hex_annulus(r * 1.10, r * 0.99, 0.030, 0.017, Materials3D.stone_pale()))
	root.add_child(_hex_annulus(r * 0.99, r * 0.88, 0.024, 0.009, Materials3D.stone_shadow()))
	root.add_child(_hex_annulus(r * 0.88, r * 0.78, 0.018, 0.002, Materials3D.stone_pale()))

	# Soft mint core, lowest, filling the innermost rim.
	var core := CSGCylinder3D.new()
	core.name = "MintCore"
	core.radius = r * 0.78
	core.height = 0.016
	core.sides = 6
	core.position = Vector3(0, -0.007, 0)
	core.material = Materials3D.exit_mint()
	root.add_child(core)

	# Luminous falloff inside the chamber. The target's mint is not flat
	# fill: it is brighter under and around the blossom and settles darker
	# toward the stone interface. Two stacked pools do that without the
	# obvious hard-edged radial a single one gives.
	# Kept very faint: at even a third of this strength the pools washed
	# straight over the blossom instead of sitting behind it.
	root.add_child(SoftShadow3D.pool(r * 0.76, Color(0.88, 0.95, 0.90, 0.15), -0.0035))
	root.add_child(SoftShadow3D.pool(r * 0.44, Color(0.94, 0.99, 0.95, 0.11), -0.0025))

	# 5-petal lotus. Every petal PIVOTS ABOUT A SHARED BASE POINT and fans
	# outward from it, which is what makes a lotus read as one plant; the
	# earlier version positioned each petal independently and they clumped
	# into three unrelated blobs. Center petal tallest and palest, outer
	# petals shorter and slightly deeper green, matching the target's
	# pale-centre / deeper-edge gradient.
	var outer_mat := Materials3D.exit_glyph()
	var center_mat := Materials3D.exit_glyph_pale()
	# Pivot near the chamber's lower third: the blossom then spans roughly
	# the middle of the hex the way the target's does, instead of sitting
	# on its floor with the tips crowding the top edge.
	var base_z: float = r * 0.42 # pivot sits low in the socket.
	# Outer petals kept under ~60deg: past that they lie almost flat and
	# the lotus reads as a spiky crown instead of a plant.
	var petals := [
		{"len": r * 1.04, "wid": r * 0.30, "angle": 0.0, "mat": center_mat},
		{"len": r * 0.92, "wid": r * 0.28, "angle": 30.0, "mat": outer_mat},
		{"len": r * 0.92, "wid": r * 0.28, "angle": -30.0, "mat": outer_mat},
		{"len": r * 0.74, "wid": r * 0.25, "angle": 57.0, "mat": outer_mat},
		{"len": r * 0.74, "wid": r * 0.25, "angle": -57.0, "mat": outer_mat},
	]
	# Two faint back petals sitting behind the main five — the target's
	# blossom layers, it is not a flat five-pointed icon.
	var faint_mat := Materials3D.exit_glyph_faint()
	petals.append({"len": r * 0.80, "wid": r * 0.23, "angle": 83.0, "mat": faint_mat})
	petals.append({"len": r * 0.80, "wid": r * 0.23, "angle": -83.0, "mat": faint_mat})

	for p in petals:
		var pivot := Node3D.new()
		pivot.position = Vector3(0.0, 0.006, base_z)
		pivot.rotation_degrees = Vector3(0.0, -p["angle"], 0.0)
		var petal := _petal(p["len"], p["wid"], p["mat"])
		petal.rotation_degrees = Vector3(-90, 0, 0)
		# Shift along the petal's own axis so its BASE sits on the pivot.
		petal.position = Vector3(0.0, 0.0, -p["len"] * 0.5)
		pivot.add_child(petal)
		root.add_child(pivot)

	# Thin stem rising from the pivot, tying the petals together the way
	# the target's motif does.
	var stem := CSGBox3D.new()
	stem.name = "Stem"
	stem.size = Vector3(r * 0.035, 0.008, r * 0.30)
	stem.position = Vector3(0.0, 0.005, base_z - r * 0.13)
	stem.material = center_mat
	root.add_child(stem)

	return root
