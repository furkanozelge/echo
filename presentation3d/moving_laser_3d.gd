class_name MovingLaser3D
extends RefCounted

## Sweeping point hazard: a machined HazardKit3D rail (fixed, built once
## around the laser's rest position) carrying a moving HazardKit3D
## emitter socket — LevelBridge3D repositions the "Carriage" child every
## frame from the live MovingLaser's current offset. Replaces the earlier
## "dot — line — dot" endpoint-marker language (mechanic-family QA:
## read as a graph/editor gizmo) with a physically guided carriage.

## Presentation-envelope floor (Visual overhaul: mechanic physical-
## presence pass) — a carriage this small used to read as a bare "moving
## dot" no matter how correct HazardKit3D's socket geometry was
## (mechanic-family QA: "two tiny endpoint dots + small moving node").
## The 2D collision radius (hazards/moving_laser.gd's beam_radius) is
## untouched; this only floors how big the VISUAL socket is allowed to
## get, same envelope idea TimedLaser3D's own EMITTER_RADIUS_PX applies.
const MIN_CARRIAGE_RADIUS_PX := 30.0

static func build(travel_offset_px: Vector2, beam_radius_px: float) -> Node3D:
	var root := Node3D.new()
	root.name = "MovingLaser3D"

	# Local y-offsets only — this root gets Board3D.floor_top_y elevation
	# from LevelBridge3D, same convention as Door3D/Plate3D/Toggle3D.
	var offset3: Vector3 = Vector3(travel_offset_px.x, 0, travel_offset_px.y) * Geo3DUtils.UNITS_PER_PX
	var r: float = maxf(beam_radius_px, MIN_CARRIAGE_RADIUS_PX) * Geo3DUtils.UNITS_PER_PX

	root.add_child(HazardKit3D.build_rail(-offset3, offset3, r * 0.55, 0.0))

	var carriage := HazardKit3D.build_emitter_socket(r, Materials3D.hazard_active())
	carriage.name = "Carriage"
	root.add_child(carriage)

	return root
