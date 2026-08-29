class_name Toggle3D
extends RefCounted

## Toggle as a physical recessed rotary mechanism: a shadowed square
## housing with a bronze pin that actually rotates ~90 degrees between
## inactive/active, rather than a color swap. LevelBridge3D drives the
## "Pin" child's rotation.y directly from ToggleSwitch.is_active.

static func build(radius_px: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Toggle3D"
	var r: float = radius_px * Geo3DUtils.UNITS_PER_PX

	var housing := CSGBox3D.new()
	housing.name = "Housing"
	housing.size = Vector3(r * 1.7, 0.012, r * 1.7)
	housing.position = Vector3(0, 0.006, 0)
	housing.material = Materials3D.stone_shadow()
	root.add_child(housing)

	var pin := CSGBox3D.new()
	pin.name = "Pin"
	pin.size = Vector3(r * 1.3, 0.035, r * 0.32)
	pin.position = Vector3(0, 0.012 + 0.017, 0)
	pin.material = Materials3D.bronze()
	root.add_child(pin)

	return root
