class_name TemporalMarker3D
extends RefCounted

## Shared presentation for the two "temporal convergence" mechanics —
## EchoAnchor (a committed Echo's final position lands here) and SyncNode
## (Player and Echo must arrive together) — a pale mint recessed ring
## that fills with a small faceted marker once resolved/active.
## LevelBridge3D drives "Fill" scale from is_active, same 0..1 progress
## language as every other mechanism.

static func build(radius_px: float) -> Node3D:
	var root := Node3D.new()
	root.name = "TemporalMarker3D"
	var r: float = radius_px * Geo3DUtils.UNITS_PER_PX

	var ring := CSGTorus3D.new()
	ring.name = "Ring"
	ring.inner_radius = r * 0.78
	ring.outer_radius = r * 0.92
	ring.sides = 16
	ring.ring_sides = 8
	ring.position = Vector3(0, 0.008, 0)
	ring.material = Materials3D.exit_mint()
	root.add_child(ring)

	var fill := CSGBox3D.new()
	fill.name = "Fill"
	var d: float = r * 0.55
	fill.size = Vector3(d, d * 0.30, d)
	fill.rotation_degrees = Vector3(0, 45, 0)
	fill.position = Vector3(0, 0.02, 0)
	fill.scale = Vector3.ZERO # LevelBridge3D scales this up as the marker resolves.
	fill.material = Materials3D.exit_glyph_pale()
	root.add_child(fill)

	return root
