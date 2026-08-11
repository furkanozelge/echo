class_name LevelDefinition
extends Resource

## Typed data for one level, derived only from patterns L1-L10 actually
## demonstrate: a single room (+ optional obstacle walls), zero or more
## divider/Door pairs, Pressure Plates gating Doors, TimedLaser hazards,
## a spawn point, and an Exit. DataLevelRunner builds the whole level from
## this at runtime — no unique gameplay code needed for a level shaped
## like these ten.
##
## Deliberately does NOT model keys/enemies/boxes/moving platforms/
## collectibles/story — nothing L1-L10 needs.

@export var id: StringName = &""
@export var loop_duration_ticks: int = 480

@export var arena_rect: Rect2 = Rect2(90, 300, 900, 1500)
@export var extra_walls: Array[Rect2] = [] # standalone obstacles, e.g. L6.

@export var dividers: Array[LevelDivider] = [] # index-aligned with the Doors they create.
@export var plates: Array[LevelPlateDef] = []
@export var toggles: Array[LevelToggleDef] = [] # same AND-gate wiring as plates.
@export var lasers: Array[LevelLaserDef] = []
@export var windows: Array[LevelWindowDef] = [] # self-contained pad+gate, no divider/Door wiring.

@export var spawn_position: Vector2 = Vector2.ZERO
@export var exit_position: Vector2 = Vector2.ZERO
@export var exit_requires_loop: bool = false # L2/L3: Exit inert until loop_index >= 1.

## Small, targeted development-time checks — not a generic validation
## framework. Returns a human-readable error per problem found; empty
## means the definition is structurally sound (says nothing about whether
## the puzzle is actually solvable).
func validate() -> Array[String]:
	var errors: Array[String] = []
	if String(id).is_empty():
		errors.append("id is empty")
	if loop_duration_ticks <= 0:
		errors.append("loop_duration_ticks must be positive, got %d" % loop_duration_ticks)
	if arena_rect.size.x <= 0.0 or arena_rect.size.y <= 0.0:
		errors.append("arena_rect must have positive size, got %s" % arena_rect.size)

	for i in dividers.size():
		var d: LevelDivider = dividers[i]
		if d.gap_width <= 0.0 or d.gap_width >= arena_rect.size.x:
			errors.append("divider[%d] gap_width %f is not within the arena width" % [i, d.gap_width])

	var door_count := dividers.size()
	for i in plates.size():
		var p: LevelPlateDef = plates[i]
		for door_idx in p.controls_door_indices:
			if door_idx < 0 or door_idx >= door_count:
				errors.append("plate[%d] references door index %d, but only %d door(s) exist" % [i, door_idx, door_count])

	for i in toggles.size():
		var tg: LevelToggleDef = toggles[i]
		for door_idx in tg.controls_door_indices:
			if door_idx < 0 or door_idx >= door_count:
				errors.append("toggle[%d] references door index %d, but only %d door(s) exist" % [i, door_idx, door_count])

	for i in windows.size():
		var w: LevelWindowDef = windows[i]
		if w.window_ticks <= 0:
			errors.append("window[%d] window_ticks must be positive, got %d" % [i, w.window_ticks])

	for i in lasers.size():
		var l: LevelLaserDef = lasers[i]
		if l.cycle_ticks > 0:
			var safe: int = maxi(l.safe_ticks, 0)
			var warning: int = maxi(l.warning_ticks, 0)
			if safe + warning >= l.cycle_ticks:
				errors.append("laser[%d] safe_ticks + warning_ticks must be less than cycle_ticks" % i)

	return errors
