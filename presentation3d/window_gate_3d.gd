class_name WindowGate3D
extends RefCounted

## Pulse-switch gate: the same sliding-shutter mechanism as Door3D (built
## directly from it, so the two stay visually identical — a "Shutter"
## child LevelBridge3D drives with the same open/close animation as
## every other slider) plus a small precision pad at the trigger's own
## local offset — a two-tier stone socket (same recessed-housing
## language Plate3D's panel/rim uses) with a bronze/pale diamond gem
## LevelBridge3D recolors between dormant/armed, so the pad reads as
## "the actuator that opens THIS gate" rather than a generic floor mark.

static func build(gate_size_px: Vector2, pad_position_px: Vector2, pad_radius_px: float) -> Node3D:
	var root := Door3D.build(gate_size_px)
	root.name = "WindowGate3D"

	# Local offset only — `root` (Door3D's own root) already gets
	# Board3D.floor_top_y elevation from LevelBridge3D._register_slider().
	var pad_local: Vector3 = Geo3DUtils.point_to_3d(pad_position_px, 0.0)
	var r: float = pad_radius_px * Geo3DUtils.UNITS_PER_PX

	var pad := Node3D.new()
	pad.name = "Pad"
	pad.position = pad_local
	root.add_child(pad)

	# Outer stone panel — same pale-precision-part family Plate3D's own
	# panel uses, so a window's pad and a level's Plate read as siblings.
	var panel := CSGCylinder3D.new()
	panel.name = "PadPanel"
	panel.radius = r * 1.05
	panel.height = 0.014
	panel.sides = 22
	panel.position = Vector3(0, 0.007, 0)
	panel.material = Materials3D.stone_pale()
	pad.add_child(panel)

	var housing := CSGCylinder3D.new()
	housing.name = "PadHousing"
	housing.radius = r * 0.78
	housing.height = 0.012
	housing.sides = 20
	housing.position = Vector3(0, 0.014 + 0.006, 0)
	housing.material = Materials3D.pad_dormant()
	pad.add_child(housing)

	var gem := CSGBox3D.new()
	gem.name = "PadGem"
	var d: float = r * 0.55
	gem.size = Vector3(d, d * 0.28, d)
	gem.rotation_degrees = Vector3(0, 45, 0)
	gem.position = Vector3(0, 0.02 + 0.012 + d * 0.14, 0)
	gem.material = Materials3D.pad_dormant()
	pad.add_child(gem)

	return root
