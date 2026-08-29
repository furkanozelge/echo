class_name SeesawSwitch3D
extends RefCounted

## Shared presentation for the two-state pass-through mechanisms —
## SignalInverter (mirrors a source's active state, inverted) and
## TemporalRouter (a live switch selecting branch A/B) — a recessed
## housing with a bronze beam that tilts between two positions.
## LevelBridge3D drives "Beam" rotation.z directly.

static func build(radius_px: float) -> Node3D:
	var root := Node3D.new()
	root.name = "SeesawSwitch3D"
	var r: float = radius_px * Geo3DUtils.UNITS_PER_PX

	var housing := CSGCylinder3D.new()
	housing.name = "Housing"
	housing.radius = r * 1.05
	housing.height = 0.012
	housing.sides = 22
	housing.position = Vector3(0, 0.006, 0)
	housing.material = Materials3D.stone_shadow()
	root.add_child(housing)

	var beam := CSGBox3D.new()
	beam.name = "Beam"
	beam.size = Vector3(r * 1.4, 0.02, r * 0.16)
	beam.position = Vector3(0, 0.012 + 0.03, 0)
	beam.material = Materials3D.bronze()
	root.add_child(beam)

	return root
