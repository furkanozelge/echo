class_name ResonancePlate3D
extends RefCounted

## V7 production presentation for the Resonance Plate.
##
## SILHOUETTE (§38): the widest socket on the board — visibly bigger than a
## Pressure Plate, because two or three bodies have to stand in it — ringed by
## one bronze COIN per required actor. The count is readable before anything
## happens, which is why "this needs two of us" never needs a tutorial line,
## and the coins are the same bronze the Plate's own coin uses so the family
## relationship is obvious.
##
## LevelBridge3D lifts each coin's material as an actor arrives and grows the
## mint "Fill" when the ring resolves — the same SUCCESS material the Exit and
## Sync Node already use for a satisfied composition.

static func build(radius_px: float, required: int) -> Node3D:
	var root := Node3D.new()
	root.name = "ResonancePlate3D"
	var r: float = radius_px * Geo3DUtils.UNITS_PER_PX

	var panel := CSGCylinder3D.new()
	panel.name = "Panel"
	panel.radius = r * 1.30
	panel.height = 0.018
	panel.sides = 32
	panel.position = Vector3(0, 0.009, 0)
	panel.material = Materials3D.stone_pale()
	root.add_child(panel)

	# A genuinely lower, genuinely darker step: without both, the whole housing
	# vanishes into the floor (see Materials3D.plate_socket's note).
	var socket := CSGCylinder3D.new()
	socket.name = "Socket"
	socket.radius = r * 1.02
	socket.height = 0.012
	socket.sides = 32
	socket.position = Vector3(0, 0.014, 0)
	socket.material = Materials3D.plate_socket()
	root.add_child(socket)

	var notches := Node3D.new()
	notches.name = "Notches"
	root.add_child(notches)
	var need: int = maxi(required, 1)
	for i in need:
		var angle: float = TAU * float(i) / float(need) - PI * 0.5
		var seat := Vector3(cos(angle) * r * 0.62, 0.0, sin(angle) * r * 0.62)
		var rim := CSGCylinder3D.new()
		rim.radius = r * 0.26
		rim.height = 0.020
		rim.sides = 18
		rim.position = seat + Vector3(0, 0.020, 0)
		rim.material = Materials3D.bronze_rim()
		root.add_child(rim)   # static seat, not part of the animated group
		var coin := CSGCylinder3D.new()
		coin.name = "Notch%d" % i
		coin.radius = r * 0.21
		coin.height = 0.026
		coin.sides = 18
		coin.position = seat + Vector3(0, 0.030, 0)
		coin.material = Materials3D.stone_shadow()
		notches.add_child(coin)

	var fill := CSGCylinder3D.new()
	fill.name = "Fill"
	fill.radius = r * 0.40
	fill.height = 0.024
	fill.sides = 22
	fill.position = Vector3(0, 0.028, 0)
	fill.material = Materials3D.exit_mint()
	fill.scale = Vector3.ZERO # the bridge grows this as the ring resolves.
	root.add_child(fill)

	return root
