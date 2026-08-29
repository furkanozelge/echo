class_name TeleportPad3D
extends RefCounted

## V7 production presentation for the Teleport Pad.
##
## SILHOUETTE (§38): a ring pad, a pale GHOST ring standing at the destination,
## and a low rail running between them. The pair reads as ONE object, which is
## the whole point — a topology change has to be visible from a still frame or
## the level is a trap rather than a puzzle.
##
## LevelBridge3D dims the rings while the pad is on cooldown.

static func build(radius_px: float, offset_px: Vector2) -> Node3D:
	var root := Node3D.new()
	root.name = "TeleportPad3D"
	var r: float = radius_px * Geo3DUtils.UNITS_PER_PX
	var target: Vector3 = Geo3DUtils.point_to_3d(offset_px, 0.0)

	var panel := CSGCylinder3D.new()
	panel.name = "Panel"
	panel.radius = r * 1.50
	panel.height = 0.018
	panel.sides = 28
	panel.position = Vector3(0, 0.009, 0)
	panel.material = Materials3D.stone_pale()
	root.add_child(panel)

	var socket := CSGCylinder3D.new()
	socket.name = "Socket"
	socket.radius = r * 1.20
	socket.height = 0.012
	socket.sides = 28
	socket.position = Vector3(0, 0.014, 0)
	socket.material = Materials3D.plate_socket()
	root.add_child(socket)

	var rings := Node3D.new()
	rings.name = "Rings"
	root.add_child(rings)
	for i in 2:
		var ring := CSGTorus3D.new()
		ring.name = "Ring%d" % i
		ring.inner_radius = r * (0.34 + 0.40 * i)
		ring.outer_radius = r * (0.50 + 0.40 * i)
		ring.sides = 24
		ring.ring_sides = 8
		ring.position = Vector3(0, 0.026 + 0.004 * (1 - i), 0)
		ring.material = Materials3D.bronze()
		rings.add_child(ring)

	# The destination, drawn where it actually is. Pale stone rather than
	# bronze: it is a place, not a mechanism.
	var ghost := CSGTorus3D.new()
	ghost.name = "Ghost"
	ghost.inner_radius = r * 0.92
	ghost.outer_radius = r * 1.16
	ghost.sides = 28
	ghost.ring_sides = 8
	ghost.position = target + Vector3(0, 0.012, 0)
	ghost.material = Materials3D.stone_shadow()
	root.add_child(ghost)

	var span: float = Vector2(target.x, target.z).length()
	if span > 0.001:
		var rail := CSGBox3D.new()
		rail.name = "Rail"
		rail.size = Vector3(0.018, 0.007, span)
		rail.position = target * 0.5 + Vector3(0, 0.005, 0)
		rail.rotation_degrees = Vector3(0, rad_to_deg(atan2(target.x, target.z)), 0)
		rail.material = Materials3D.stone_shadow()
		root.add_child(rail)

	return root
