class_name TemporalBeacon3D
extends RefCounted

## V7 production presentation for the Temporal Beacon.
##
## SILHOUETTE (§38): a pale stone dial with a recessed face, a bronze SWEEP
## HAND, and a bronze core that RISES on the beat. Nothing else on the board is
## a dial, so "this thing keeps time" is readable before any colour is — and
## the rising core is motion the player catches peripherally while looking
## somewhere else, which is what a metronome is for.
##
## Scale follows Plate3D's: a mechanism's housing is ~140px across, so the
## whole family reads as one kit rather than as objects from different games.
## Depth does the work rather than colour, matching Materials3D's own note that
## these stones are "barely distinguishable from the floor" by design and read
## as separate parts through height and shadow.

const RADIUS_PX := 52.0 # VisualMetrics.INTERACTION_RADIUS — the mechanism family's size.

static func build(radius_px: float = RADIUS_PX) -> Node3D:
	var root := Node3D.new()
	root.name = "TemporalBeacon3D"
	var r: float = radius_px * Geo3DUtils.UNITS_PER_PX

	var dial := CSGCylinder3D.new()
	dial.name = "Dial"
	dial.radius = r * 1.35
	dial.height = 0.020
	dial.sides = 28
	dial.position = Vector3(0, 0.010, 0)
	dial.material = Materials3D.stone_pale()
	root.add_child(dial)

	var face := CSGCylinder3D.new()
	face.name = "Face"
	face.radius = r * 1.08
	face.height = 0.014
	face.sides = 28
	face.position = Vector3(0, 0.022, 0)
	face.material = Materials3D.plate_socket()
	root.add_child(face)

	var hand := Node3D.new()
	hand.name = "Hand"
	hand.position = Vector3(0, 0.030, 0)
	root.add_child(hand)
	var hand_bar := CSGBox3D.new()
	hand_bar.size = Vector3(r * 0.13, 0.014, r * 0.92)
	hand_bar.position = Vector3(0, 0, -r * 0.50)
	hand_bar.material = Materials3D.bronze()
	hand.add_child(hand_bar)

	var rim := CSGCylinder3D.new()
	rim.name = "CoreRim"
	rim.radius = r * 0.46
	rim.height = 0.030
	rim.sides = 20
	rim.position = Vector3(0, 0.034, 0)
	rim.material = Materials3D.bronze_rim()
	root.add_child(rim)

	var core := CSGCylinder3D.new()
	core.name = "Core"
	core.radius = r * 0.38
	core.height = 0.036
	core.sides = 20
	core.position = Vector3(0, 0.046, 0)
	core.material = Materials3D.bronze()
	root.add_child(core)

	return root
