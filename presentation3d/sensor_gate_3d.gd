class_name SensorGate3D
extends RefCounted

## Event-time gate: same sliding shutter as Door3D/WindowGate3D, plus a
## small precision threshold device at the sensor's own local offset — a
## shallow stone housing (same recessed-panel family the window pad and
## Plate3D share) with two bronze-accented sensing posts LevelBridge3D
## recolors between dormant/armed on crossing. The housing is what gives
## the sensor its own identity against the near-identical CyclingWall/
## Door silhouette — without it the two posts alone read as generic
## floor marks, not a sensing DEVICE.

static func build(gate_size_px: Vector2, sensor_offset_px: Vector2, sensor_radius_px: float) -> Node3D:
	var root := Door3D.build(gate_size_px)
	root.name = "SensorGate3D"

	# Local offset only — `root` (Door3D's own root) already gets
	# Board3D.floor_top_y elevation from LevelBridge3D._register_slider().
	var center_local: Vector3 = Geo3DUtils.point_to_3d(sensor_offset_px, 0.0)
	var r: float = sensor_radius_px * Geo3DUtils.UNITS_PER_PX

	var sensor := Node3D.new()
	sensor.name = "Sensor"
	sensor.position = center_local
	root.add_child(sensor)

	var housing := CSGBox3D.new()
	housing.name = "SensorHousing"
	housing.size = Vector3(r * 2.3, 0.012, r * 1.1)
	housing.position = Vector3(0, 0.006, 0)
	housing.material = Materials3D.stone_shadow()
	sensor.add_child(housing)

	# Visual overhaul (gate-family identity pass): these posts used to be
	# hardcoded absolute sizes (0.035/0.09 units) completely disconnected
	# from `r` — at a typical 26px sensor_radius that made them ~15% of
	# the housing's own width, effectively invisible pinpricks. That was
	# the actual reason Sensor Gate read as near-identical to Timed
	# Window in the mechanic-family QA (its one distinguishing feature
	# wasn't rendering at a legible size). Scaled from `r` like every
	# other HazardKit3D/Plate3D/WindowGate3D precision part.
	var post_width: float = r * 0.26
	var post_height: float = r * 1.05
	for side in [-1.0, 1.0]:
		var post := CSGBox3D.new()
		post.name = "SensorPost" + ("L" if side < 0.0 else "R")
		post.size = Vector3(post_width, post_height, post_width)
		post.position = Vector3(side * r, 0.012 + post_height * 0.5, 0)
		post.material = Materials3D.bronze()
		sensor.add_child(post)

	# A small bronze bridge cap atop both posts — reads as "a device with
	# two terminals," not two unrelated pegs, and keeps the sensor's
	# silhouette distinct from Timed Window's single round pad even at
	# thumbnail scale.
	var bridge := CSGBox3D.new()
	bridge.name = "SensorBridge"
	bridge.size = Vector3(r * 2.0 + post_width, post_width * 0.7, post_width)
	bridge.position = Vector3(0, 0.012 + post_height + post_width * 0.35, 0)
	bridge.material = Materials3D.bronze_rim()
	sensor.add_child(bridge)

	return root
