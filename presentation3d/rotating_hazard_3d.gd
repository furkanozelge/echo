class_name RotatingHazard3D
extends RefCounted

## Rotating sweep hazard: a real HazardKit3D emitter hub — same graphite-
## housing/bronze-collar/hazard-aperture family TimedLaser3D/
## MovingLaser3D use — with one or two danger arms mounted to it, each
## ending in a small hazard-tipped terminal so the arm visibly PROJECTS
## from the hub rather than floating as a bare colored bar. LevelBridge3D
## drives the whole root's rotation.y from RotatingHazard.rotation every
## frame — the arms never move relative to the hub, matching the 2D
## layer's single-rotation model.

static func build(arm_length_px: float, arm_width_px: float, arm_count: int) -> Node3D:
	var root := Node3D.new()
	root.name = "RotatingHazard3D"

	# Local y-offsets only — this root gets Board3D.floor_top_y elevation
	# from LevelBridge3D, same convention as Door3D/Plate3D/Toggle3D.
	var length: float = arm_length_px * Geo3DUtils.UNITS_PER_PX
	var width: float = arm_width_px * Geo3DUtils.UNITS_PER_PX
	var y: float = width * 0.5

	# Final visual convergence — actual redesign, not another scale pass:
	# the previous rounds only enlarged HazardKit3D's shared emitter
	# socket, which still reads as "small device + red line" because
	# nothing about it says ROTARY MACHINERY specifically. This builds a
	# real layered turret assembly (recessed floor socket -> graphite base
	# -> bronze bearing ring -> dark spindle -> coral aperture -> wide
	# graphite support arm -> coral danger blade) while leaving the
	# DANGER footprint (arm_body/tip, still exactly `width`) completely
	# untouched — every enlarged part below is either the floor socket,
	# the pivot housing, or the arm's neutral-material structural spine,
	# never the coral hazard geometry itself.
	var hub_r: float = maxf(width * 1.35, 42.0 * Geo3DUtils.UNITS_PER_PX)

	# 1. Recessed floor socket — pale stone, wider than everything above
	# it, same "device sits IN a machined recess" language Plate3D/
	# PlateBay3D use. Rotationally symmetric so root.rotation.y driving
	# the whole tree doesn't matter. Purely grounding/presence.
	var socket := CSGCylinder3D.new()
	socket.name = "FloorSocket"
	socket.radius = hub_r * 1.85
	socket.height = 0.012
	socket.sides = 28
	socket.position = Vector3(0, 0.006, 0)
	socket.material = Materials3D.stone_shadow()
	root.add_child(socket)

	# 2. Graphite base plate — a wide, low disc the whole turret mounts
	# to, distinct from (and wider than) the hub housing itself, the
	# layer that most reads as "industrial mounting base" rather than
	# "the device just floats on the socket."
	var base_plate := CSGCylinder3D.new()
	base_plate.name = "BasePlate"
	base_plate.radius = hub_r * 1.35
	base_plate.height = 0.022
	base_plate.sides = 24
	base_plate.position = Vector3(0, 0.016, 0)
	base_plate.material = Materials3D.wall_top()
	root.add_child(base_plate)

	# 3. Wide bronze bearing ring sandwiched between the base plate and
	# the hub housing — the "this rotates on precision hardware" cue the
	# brief specifically asks for, distinct from HazardKit3D's own
	# (narrower, higher) collar around the aperture.
	var bearing := CSGTorus3D.new()
	bearing.name = "BearingRing"
	bearing.inner_radius = hub_r * 0.95
	bearing.outer_radius = hub_r * 1.22
	bearing.sides = 10
	bearing.ring_sides = 16
	bearing.position = Vector3(0, 0.03, 0)
	bearing.material = Materials3D.bronze()
	root.add_child(bearing)

	# 4/5/6. Dark spindle + bronze collar + coral aperture, unchanged
	# HazardKit3D language so this still reads as the same product family
	# as TimedLaser3D/MovingLaser3D's emitters.
	var hub := HazardKit3D.build_emitter_socket(hub_r, Materials3D.hazard_active())
	hub.name = "Hub"
	hub.position.y = 0.02
	root.add_child(hub)

	for i in arm_count:
		# CSGBox3D positions from its own centre; rotate the whole arm
		# about the hub by re-parenting through a per-arm pivot node so
		# the arm's near edge (not its middle) sits at the origin.
		var pivot_node := Node3D.new()
		pivot_node.name = "ArmPivot%d" % i
		pivot_node.rotation.y = -(TAU / arm_count) * i

		# 7. Structural spine — WIDER this round (was width*0.32, a thin
		# sliver barely visible under the coral arm). The brief explicitly
		# allows a non-danger support member to read larger than the
		# collision beam as long as it never shares the hazard's own
		# color: this stays neutral graphite, so a player still learns
		# "coral = the part that kills me" rather than the whole assembly.
		# Also given real vertical thickness (was a near-flat 0.010 box)
		# so it reads as a machined beam, not a decal under the arm.
		var spine := CSGBox3D.new()
		spine.name = "Spine"
		spine.size = Vector3(length, 0.026, width * 0.62)
		spine.position = Vector3(length * 0.5, y + 0.006, 0)
		spine.material = Materials3D.wall_top()
		pivot_node.add_child(spine)

		# A small bronze rivet/joint where the spine meets the hub — ties
		# the arm visibly INTO the turret rather than just touching it.
		var joint := CSGCylinder3D.new()
		joint.name = "Joint"
		joint.radius = width * 0.62
		joint.height = 0.03
		joint.sides = 14
		joint.position = Vector3(length * 0.08, y + 0.008, 0)
		joint.material = Materials3D.bronze()
		pivot_node.add_child(joint)

		var arm_body := CSGBox3D.new()
		arm_body.name = "Arm%d" % i
		arm_body.size = Vector3(length, 0.014, width)
		arm_body.position = Vector3(length * 0.5, y + 0.02, 0)
		arm_body.material = Materials3D.hazard_active()
		pivot_node.add_child(arm_body)

		# Terminal cap at the arm's outer tip — the same small hazard-lit
		# accent the emitter sockets use, so the arm visibly PROJECTS
		# danger from the hub outward rather than just being a bar.
		var tip := CSGCylinder3D.new()
		tip.name = "Tip"
		tip.radius = width * 0.62
		tip.height = 0.018
		tip.sides = 12
		tip.position = Vector3(length, y + 0.022, 0)
		tip.material = Materials3D.hazard_active()
		pivot_node.add_child(tip)

		root.add_child(pivot_node)

	return root
