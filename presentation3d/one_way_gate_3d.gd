class_name OneWayGate3D
extends RefCounted

## Directional one-way barrier: reads as a wall first (same Wall3D mass
## every divider/extra-wall uses), with a row of angled bronze-accented
## fin blades on its top face signalling the passable direction — the
## 3D counterpart to the 2D layer's filled-blade grate mounted in a
## recessed channel.

static func build(size_px: Vector2, passable_direction: Vector2) -> Node3D:
	var root := Node3D.new()
	root.name = "OneWayGate3D"
	root.add_child(Wall3D.build(size_px, Vector2.ZERO))

	var dir: Vector2 = passable_direction.normalized()
	var dir3 := Vector3(dir.x, 0, dir.y)
	var perp3 := Vector3(-dir.y, 0, dir.x)
	var size3: Vector2 = Geo3DUtils.size_to_3d(size_px)
	var span: float = maxf(size3.x, size3.y) * 0.72
	var thin: float = minf(size3.x, size3.y)
	var count: int = maxi(3, int(span / 0.30))
	var fin_len: float = thin * 0.60
	var fin_w: float = thin * 0.16
	# Sits ON the wall's flat top surface (Board3D.WALL_HEIGHT), not buried
	# partway down its chamfer — Wall3D's mass is a SOLID box from floor_y
	# up to WALL_HEIGHT, so anything below WALL_HEIGHT is inside it, not
	# resting on it (a real bug in an earlier pass: fins at 0.8x wall
	# height were entombed in the wall, only one surviving via a z-fight
	# fluke).
	var y: float = Board3D.WALL_HEIGHT + 0.02

	for i in count:
		var t: float = (float(i) + 0.5) / float(count) - 0.5
		var fin := CSGBox3D.new()
		fin.name = "Fin"
		fin.size = Vector3(fin_len, 0.03, fin_w)
		fin.position = perp3 * t * span + Vector3(0, y, 0)
		fin.rotation.y = atan2(dir3.z, dir3.x)
		fin.material = Materials3D.bronze()
		root.add_child(fin)

	return root
