class_name MovingObstacle3D
extends RefCounted

## Solid moving obstacle: a machined HazardKit3D rail (fixed, built once
## around the obstacle's rest position — same paired light/dark groove
## language FloorGrooves3D and the hazard family's rails use, neutral
## graphite/stone rather than hazard-tinted since this blocks, it never
## kills) carrying a "Box" child LevelBridge3D repositions every frame
## from the live MovingObstacle's current offset. Replaces an earlier
## bright flat-white CSGBox3D trail (a Materials3D.floor_contact_ao()
## misuse — that material expects a vertex-coloured gradient mesh, not a
## flat box, and rendered as a solid pale stripe instead of a soft AO
## halo) with the same cut-into-the-floor read every other track uses.

static func build(travel_offset_px: Vector2, size_px: Vector2) -> Node3D:
	var root := Node3D.new()
	root.name = "MovingObstacle3D"

	var offset3: Vector3 = Vector3(travel_offset_px.x, 0, travel_offset_px.y) * Geo3DUtils.UNITS_PER_PX
	var rail_width: float = size_px.y * Geo3DUtils.UNITS_PER_PX * 0.5

	root.add_child(HazardKit3D.build_rail(-offset3, offset3, rail_width, Board3D.floor_top_y))

	var box := Wall3D.build(size_px, Vector2.ZERO, 1.0)
	box.name = "Box"
	root.add_child(box)

	return root
