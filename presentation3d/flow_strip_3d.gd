class_name FlowStrip3D
extends RefCounted

## V7 production presentation for the Flow Strip.
##
## SILHOUETTE (§38): a recessed floor CHANNEL carrying raised chevrons. It sits
## BELOW the floor plane rather than on it — nothing else in the game is a
## recess you walk across — and the chevrons point, so the direction is legible
## from a still frame. The animation only confirms what the shape already says.
##
## LevelBridge3D scrolls "Chevrons" along the strip's own axis.

static func build(size_px: Vector2, direction: Vector2) -> Node3D:
	var root := Node3D.new()
	root.name = "FlowStrip3D"
	var size: Vector2 = Geo3DUtils.size_to_3d(size_px)
	var dir: Vector2 = direction.normalized()

	var channel := CSGBox3D.new()
	channel.name = "Channel"
	channel.size = Vector3(size.x, 0.014, size.y)
	channel.position = Vector3(0, 0.007, 0)
	channel.material = Materials3D.plate_socket()
	root.add_child(channel)

	var lip := CSGBox3D.new()
	lip.name = "Lip"
	lip.size = Vector3(size.x * 1.03, 0.008, size.y * 1.03)
	lip.position = Vector3(0, 0.004, 0)
	lip.material = Materials3D.stone_shadow()
	root.add_child(lip)

	# Chevrons travel along the strip's axis. Built once at rest positions; the
	# bridge slides the whole group and wraps it.
	var chevrons := Node3D.new()
	chevrons.name = "Chevrons"
	chevrons.position = Vector3(0, 0.016, 0)
	root.add_child(chevrons)

	var axis_len: float = absf(dir.x) * size.x + absf(dir.y) * size.y
	var cross_len: float = absf(dir.y) * size.x + absf(dir.x) * size.y
	var spacing: float = axis_len / 4.0
	var wing: float = minf(cross_len * 0.30, 0.10)
	var yaw: float = rad_to_deg(atan2(dir.x, dir.y))
	for i in 5:
		var along: float = -axis_len * 0.5 + spacing * i
		var chevron := Node3D.new()
		chevron.name = "Chevron%d" % i
		chevron.position = Vector3(dir.x * along, 0, dir.y * along)
		chevron.rotation_degrees = Vector3(0, yaw, 0)
		chevrons.add_child(chevron)
		for side in [-1.0, 1.0]:
			var arm := CSGBox3D.new()
			arm.size = Vector3(wing, 0.010, 0.012)
			arm.position = Vector3(side * wing * 0.5, 0, -0.016)
			arm.rotation_degrees = Vector3(0, side * 38.0, 0)
			arm.material = Materials3D.bronze()
			chevron.add_child(arm)

	root.set_meta("axis", dir)
	root.set_meta("axis_len", axis_len)
	root.set_meta("spacing", spacing)
	return root
