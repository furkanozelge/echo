class_name Echo3D
extends RefCounted

## Echo reuses Player3D's exact mesh — Present and Past must be
## unmistakably the same body — but with a near-materialless pale fill, a
## bright WIREFRAME stroke along its major edges (the target's Echo reads
## as a faceted glass/ghost sculpture specifically because its edges are
## drawn, not because the fill is visible — a transparent fill alone gave
## almost no shape information at all, confirmed on a real render), an
## extremely faint grounding shadow, and a dotted temporal ring on the
## floor around it.

const RING_DOTS := 22
## Visual lock pass: 1.55 put the dashed contact ring well outside the
## body's own footprint -- combined with the bright wireframe, the ring
## read as part of "the Echo object" itself, making the whole thing look
## much bigger than the Player. Pulled in close to the body (a real
## contact ring, not an aura).
const RING_RADIUS_SCALE := 1.18

static func _build_ring(radius: float) -> Node3D:
	var ring := Node3D.new()
	ring.name = "TemporalRing"
	for i in RING_DOTS:
		# Skip every 3rd position to leave a gap — a DASHED circle, matching
		# the target's orbit ring, not a continuous dotted one.
		if i % 3 == 2:
			continue
		var ang: float = TAU * float(i) / float(RING_DOTS)
		var dot := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		# 0.017/0.30 alpha read as near-invisible noise rather than a
		# legible dashed ring (confirmed on a real render — barely a
		# handful of pixels were distinguishable from the floor).
		mesh.top_radius = 0.022
		mesh.bottom_radius = 0.022
		mesh.height = 0.003
		mesh.radial_segments = 6
		mesh.rings = 1
		dot.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.50, 0.52, 0.56, 0.48)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dot.material_override = mat
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dot.position = Vector3(cos(ang) * radius, 0.004, sin(ang) * radius * 1.25)
		ring.add_child(dot)
	return ring

## A thin stroke between two LOCAL (pre-VISUAL_SCALE) mesh points, using
## a CylinderMesh reoriented along the segment — Godot has no built-in
## "line" primitive with real thickness, and a cylinder is the cheapest
## real geometry that stays a constant width on screen regardless of
## viewing angle (unlike a flat quad, which can go edge-on and vanish).
static func _edge(a: Vector3, b: Vector3, radius: float) -> MeshInstance3D:
	var dir: Vector3 = b - a
	var length: float = dir.length()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 6
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Materials3D.echo_edge()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dir_n: Vector3 = dir.normalized()
	var axis: Vector3 = Vector3.UP.cross(dir_n)
	if axis.length() > 0.0001:
		mi.transform.basis = Basis(axis.normalized(), Vector3.UP.angle_to(dir_n))
	elif dir_n.dot(Vector3.UP) < 0.0:
		mi.transform.basis = Basis(Vector3.RIGHT, PI)
	mi.position = (a + b) * 0.5
	return mi

## The Player's own mesh points (see Player3D._base_ring/build_mesh),
## reproduced here so the wireframe traces the EXACT same body rather
## than an approximation. Kept in sync by construction, not by copying
## rendered output: any Player3D silhouette change needs a matching edit
## here, same as Echo3D.build()'s reuse of Player3D.build_mesh() already
## required for the fill.
##
## Visual lock pass ("Echo reads as a giant crystal/obelisk" bug): this
## used to connect every base point straight to a SINGLE apex point --
## the pre-Broad-Crown single-cone topology. Player3D.build_mesh() has
## used a two-tier, FLAT-TOP body since the Broad Crown pass (base ring ->
## mid ring -> top plateau, no apex point at all), but this wireframe was
## never updated to match: it kept drawing a tall single-point pyramid
## over top of the now-broad, flat-topped fill. Bright unshaded edges are
## what the eye actually reads as "the shape" (per this file's own header
## comment), so the mismatch made Echo look like a completely different,
## taller, pointier object than the Player -- exactly the "large pale
## crystal/obelisk, not the same token" complaint. Rebuilt to trace the
## REAL tiered topology: base ring, top ring, and the struts between them.
static func _wireframe(radius: float, base: Array) -> Node3D:
	var wire := Node3D.new()
	wire.name = "Wireframe"
	var n := base.size()
	# Visual lock pass, second iteration: drawing BOTH the base ring and
	# the (smaller, elevated) top-plateau ring -- even with no connecting
	# struts -- still reads as a tapering pyramid by pure gestalt: two
	# nested outlines, one small and offset upward inside a larger one,
	# is exactly what a silhouette-only line drawing of a cone/pyramid
	# looks like, independent of the real geometry underneath. Confirmed
	# with an isolated wireframe-only render (opaque, no fill) -- the
	# "giant crystal" read survived even after the topology fix. Base
	# ring ONLY: this traces the exact same footprint the Player's own
	# shadow/base already reads as, with no tapering silhouette to
	# misread as a different, pointier object.
	for i in n:
		var ni: int = (i + 1) % n
		wire.add_child(_edge(base[i], base[ni], radius))
	return wire

## Player customization pass: Echo always uses the equipped SHAPE (section
## 68 — never silently falls back to the default shape when Player uses
## another one) and a Player-color-tinted temporal material (section 23 —
## same geometry, still clearly temporal, never a full opaque copy of the
## Player's own color).
static func build(shape_id: StringName = &"", color: PlayerColorDef = null) -> Node3D:
	if shape_id == &"":
		shape_id = PlayerShapeCatalog.DEFAULT_SHAPE_ID
	if color == null:
		color = PlayerColorCatalog.get_color(PlayerColorCatalog.DEFAULT_COLOR_ID)
	var root := Node3D.new()
	root.name = "Echo3D"

	# Extremely faint grounding — the target's Echo is not weightless,
	# just far less physically present than the Player. A single small
	# soft pool, much fainter than Player3D's own shadow pair. Normalized
	# envelope: sized from Player3D.BACK_Z regardless of equipped shape,
	# same rule as the live Player's own shadow.
	var shadow := SoftShadow3D.blob(
		Player3D.BACK_Z * Player3D.VISUAL_SCALE * 1.0,
		Player3D.BACK_Z * Player3D.VISUAL_SCALE * 1.8, 0.16)
	root.add_child(shadow)

	var body_scale: float = Player3D.VISUAL_SCALE * Player3D.display_scale_for_shape(shape_id)

	var mi := MeshInstance3D.new()
	mi.name = "Body"
	mi.mesh = Player3D.mesh_for_shape(shape_id)
	mi.material_override = Materials3D.echo_pale_for(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * body_scale
	root.add_child(mi)

	# Visual overhaul (white-wedge root cause, confirmed via runtime node
	# dump — these ARE the reported "white wedge" pixels): from this
	# camera's shallow elevation, a body positioned toward the back of
	# the frame shows mostly its own tall vertical profile, and at the
	# old 0.0068 radius the six edges reduced to what read as two
	# disconnected converging hairlines rather than a recognizable
	# faceted silhouette. Thickened alongside echo_pale()'s fill increase
	# so the shape reads as one ghost form instead of abstract line art.
	var base_footprint: Array = Player3D._base_ring() if shape_id == PlayerShapeCatalog.LEGACY_SHAPE_ID \
		else SoftTokenMeshFactory.base_footprint(PlayerShapeCatalog.get_shape(shape_id))
	var wireframe := _wireframe(0.011, base_footprint)
	wireframe.scale = Vector3.ONE * body_scale
	root.add_child(wireframe)

	var diamond := Player3D.diamond_for_shape(shape_id, Materials3D.echo_diamond())
	if diamond != null:
		diamond.scale = Vector3.ONE * body_scale
		root.add_child(diamond)

	root.add_child(_build_ring(
		Player3D.BACK_Z * Player3D.VISUAL_SCALE * RING_RADIUS_SCALE))
	return root
