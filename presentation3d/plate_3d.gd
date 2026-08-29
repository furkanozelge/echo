class_name Plate3D
extends RefCounted

## Pressure plate as a real physical mechanism — matches
## dev_tools/reference/approved_target.png's Plate crop directly: a light
## stone SQUARE backing panel (not a bare floor patch) with a solid
## champagne-bronze coin sitting in it (real disc thickness/bevel, a
## small diamond engraving on top), not the earlier ring+raised-actuator
## design that read as an over-engineered mechanism the target doesn't
## have.

## Exposed so LevelBridge3D can recompute the coin's resting Y when
## animating a press, without guessing/duplicating this number.
const ACTUATOR_HEIGHT := 0.05

static func build(radius_px: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Plate3D"
	var r: float = radius_px * Geo3DUtils.UNITS_PER_PX

	var panel := CSGBox3D.new()
	panel.name = "Panel"
	# Proportions taken from a 1:1 crop of the target's Plate, not from a
	# colour-keyed bounding box — that keyed the whole warm housing, not
	# the coin, and made the coin come out about twice its true size. The
	# housing is ~2.4x the coin's diameter, and the coin itself is only
	# ~5% of the interior floor's width.
	panel.size = Vector3(r * 2.69, 0.016, r * 2.69)
	panel.position = Vector3(0, 0.008, 0)
	panel.material = Materials3D.stone_pale()
	root.add_child(panel)

	# Recessed inner square. The target's housing reads as a machined
	# socket because this step is genuinely darker AND genuinely lower
	# than the panel around it; matching the panel's own tone made the
	# whole housing vanish into the floor.
	var panel_rim := CSGBox3D.new()
	panel_rim.name = "PanelRim"
	panel_rim.size = Vector3(r * 2.14, 0.010, r * 2.14)
	panel_rim.position = Vector3(0, 0.013, 0)
	panel_rim.material = Materials3D.plate_socket()
	root.add_child(panel_rim)

	# Thin collar the coin sits in.
	var collar := CSGCylinder3D.new()
	collar.name = "Collar"
	collar.radius = r * 0.90
	collar.height = 0.012
	collar.sides = 24
	collar.position = Vector3(0, 0.018, 0)
	collar.material = Materials3D.stone_pale()
	root.add_child(collar)

	# Bevelled rim: a slightly wider, slightly lower disc under the coin's
	# face. The target's coin clearly has a darker turned edge below a
	# lighter top — a single cylinder reads as a flat token instead.
	var rim := CSGCylinder3D.new()
	rim.name = "CoinRim"
	rim.radius = r * 0.78
	rim.height = 0.038
	rim.sides = 26
	rim.position = Vector3(0, 0.038 * 0.5 + 0.020, 0)
	rim.material = Materials3D.bronze_rim()
	root.add_child(rim)

	var actuator_h := ACTUATOR_HEIGHT
	var actuator := CSGCylinder3D.new()
	actuator.name = "Actuator"
	actuator.radius = r * 0.72
	actuator.height = actuator_h
	actuator.sides = 22
	actuator.position = Vector3(0, actuator_h * 0.5 + 0.022, 0)
	actuator.material = Materials3D.bronze()
	root.add_child(actuator)

	var diamond := CSGBox3D.new()
	diamond.name = "Diamond"
	var d: float = r * 0.26
	diamond.size = Vector3(d, d * 0.30, d)
	diamond.rotation_degrees = Vector3(0, 45, 0)
	diamond.position = Vector3(0, actuator_h + 0.022 - d * 0.05, 0)
	diamond.material = Materials3D.plate_engraving()
	root.add_child(diamond)

	return root
