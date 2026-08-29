class_name SignalRelay3D
extends RefCounted

## V7 production presentation for the signal-transformer family (Delay, Pulse,
## XOR, Counter, Latch).
##
## SILHOUETTE IS THE MECHANIC (§38): a SQUARE stone housing, against the round
## sockets every contact mechanic uses and the ring the Beacon uses. At phone
## scale the player reads "logic" before reading which rule, and the bronze
## GLYPH on top says which — five distinct shapes, not five colours.
##
## LevelBridge3D drives "Glyph" (bronze when the output is live, dormant when
## not) and "Fill" (the countdown/tally the rule exposes), the same 0..1
## progress language every other mechanism uses.

## Housing footprint, matching Plate3D's ~140px panel so the whole mechanism
## family reads as one kit at phone scale.
const SIZE_PX := 132.0

static func build(mode: int, param: int) -> Node3D:
	var root := Node3D.new()
	root.name = "SignalRelay3D"
	var half: float = SIZE_PX * 0.5 * Geo3DUtils.UNITS_PER_PX

	# Recessed stone housing, the same pale-recess/dark-seam material every
	# other housing in the game is built from.
	var housing := CSGBox3D.new()
	housing.name = "Housing"
	housing.size = Vector3(half * 2.0, 0.020, half * 2.0)
	housing.position = Vector3(0, 0.010, 0)
	housing.material = Materials3D.stone_pale()
	root.add_child(housing)

	var seam := CSGBox3D.new()
	seam.name = "Seam"
	seam.size = Vector3(half * 1.62, 0.014, half * 1.62)
	seam.position = Vector3(0, 0.021, 0)
	seam.material = Materials3D.plate_socket()
	root.add_child(seam)

	var glyph := Node3D.new()
	glyph.name = "Glyph"
	glyph.position = Vector3(0, 0.032, 0)
	root.add_child(glyph)
	_build_glyph(glyph, mode, param, half)

	# The one moving part: a bronze bar that grows with whatever the rule is
	# counting down or counting up. Zero-scaled until the bridge drives it.
	var fill := CSGBox3D.new()
	fill.name = "Fill"
	fill.size = Vector3(half * 1.30, 0.014, half * 0.16)
	fill.position = Vector3(0, 0.030, half * 0.62)
	fill.material = Materials3D.bronze_engaged()
	fill.scale = Vector3(0.0, 1.0, 1.0)
	root.add_child(fill)

	return root

static func _bar(parent: Node3D, size: Vector3, position: Vector3,
		material: StandardMaterial3D, yaw_degrees: float = 0.0) -> void:
	var bar := CSGBox3D.new()
	bar.size = size
	bar.position = position
	bar.rotation_degrees = Vector3(0, yaw_degrees, 0)
	bar.material = material
	parent.add_child(bar)

## One shape per rule. Deliberately built from the same two primitives so the
## family reads as one kit; only the arrangement differs.
static func _build_glyph(parent: Node3D, mode: int, param: int, half: float) -> void:
	var bronze := Materials3D.bronze()
	var t: float = half * 0.13   # stroke thickness
	match mode:
		0: # DELAY — a clock hand: one long stroke and one short, meeting.
			_bar(parent, Vector3(t, 0.016, half * 0.86), Vector3(0, 0, 0), bronze)
			_bar(parent, Vector3(half * 0.56, 0.016, t), Vector3(half * 0.28, 0, 0), bronze)
		1: # PULSE — a single raised spike: one event, not a held level.
			_bar(parent, Vector3(t, 0.016, half * 0.90), Vector3(0, 0, 0), bronze)
			_bar(parent, Vector3(half * 1.20, 0.016, t), Vector3(0, 0, half * 0.42), bronze)
		2: # XOR — two separated blocks, and nothing joining them.
			_bar(parent, Vector3(half * 0.34, 0.016, half * 0.34), Vector3(-half * 0.42, 0, 0), bronze)
			_bar(parent, Vector3(half * 0.34, 0.016, half * 0.34), Vector3(half * 0.42, 0, 0), bronze)
		3: # COUNT — one pip per required pulse.
			var n: int = clampi(param, 1, 5)
			var spacing: float = half * 1.30 / float(maxi(n, 1))
			for i in n:
				var x: float = -spacing * (n - 1) * 0.5 + spacing * i
				_bar(parent, Vector3(half * 0.20, 0.016, half * 0.20), Vector3(x, 0, 0), bronze)
		4: # LATCH — a hook: a bar with one closing return.
			_bar(parent, Vector3(half * 0.90, 0.016, t), Vector3(0, 0, -half * 0.24), bronze)
			_bar(parent, Vector3(t, 0.016, half * 0.62), Vector3(half * 0.38, 0, 0.0), bronze)
