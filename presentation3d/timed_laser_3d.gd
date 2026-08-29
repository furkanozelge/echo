class_name TimedLaser3D
extends RefCounted

## Fixed timed-hazard beam: two HazardKit3D emitter sockets (same
## graphite-housing/bronze-collar/hazard-aperture language MovingLaser3D
## and RotatingHazard3D share) with a beam bar running between them.
## LevelBridge3D swaps the beam's material per TimedLaser.phase
## (SAFE/WARNING/ACTIVE) and tints both apertures to match, so the whole
## fixture reads as one lit mechanism rather than a line with two
## unrelated end-caps.

## Visual overhaul (mechanic physical-presence pass): was 15.0 — at that
## size the emitter housings read as tiny endpoint dots even with the
## HazardKit3D socket geometry already correct (mechanic-family QA:
## "faint line between tiny endpoints"). This is a PRESENTATION envelope
## only (Player's own presentation radius is VisualMetrics.PLAYER_RADIUS
## = 76px) — the beam's actual collision (hazards/timed_laser.gd's
## beam_width) is completely untouched.
const EMITTER_RADIUS_PX := 34.0

static func build(beam_length_px: float, beam_width_px: float) -> Node3D:
	var root := Node3D.new()
	root.name = "TimedLaser3D"

	# Local y-offsets only — this root gets Board3D.floor_top_y elevation
	# from LevelBridge3D, same convention as Door3D/Plate3D/Toggle3D.
	var length: float = beam_length_px * Geo3DUtils.UNITS_PER_PX
	var width: float = beam_width_px * Geo3DUtils.UNITS_PER_PX
	var emitter_r: float = EMITTER_RADIUS_PX * Geo3DUtils.UNITS_PER_PX

	for i in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var socket := HazardKit3D.build_emitter_socket(emitter_r, Materials3D.hazard_dormant())
		socket.name = "Emitter%d" % i
		socket.position = Vector3(side * length * 0.5, 0, 0)
		root.add_child(socket)

	# Beam runs BETWEEN the emitters' apertures, not past them, so it
	# reads as energy the sockets are actively projecting.
	var beam := CSGBox3D.new()
	beam.name = "Beam"
	beam.size = Vector3(length - emitter_r * 1.2, 0.03, width)
	beam.position = Vector3(0, emitter_r * 0.91, 0)
	beam.material = Materials3D.hazard_dormant()
	root.add_child(beam)

	return root
