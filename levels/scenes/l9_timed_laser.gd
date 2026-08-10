extends LevelRunner

## L9 — First Deterministic Hazard. The new idea: "the world also has a
## repeating timeline. I can observe it, understand its rhythm, and time
## my route around it."
##
## Design reasoning (GAME.md):
## 1. New temporal idea: not everything reactive in this game is caused
##    by the Player or an Echo — some things run on their own repeating
##    schedule that must be read and planned around, exactly like a loop.
## 2. What a failure teaches: dying mid-crossing shows the beam turning
##    lethal (SAFE -> WARNING -> ACTIVE is visible, not instant/hidden),
##    landing the Player back at spawn to try again with the same
##    knowledge — "I crossed at the wrong time," not "the game cheated."
## 3. Simplest version: one static, full-width laser gate in an open
##    room, no Plate/Door, no Echo requirement. The room is open enough
##    that the Player sees the beam (and can watch at least one full
##    cycle) well before needing to commit to crossing it. Solvable in a
##    single loop by anyone who reads the rhythm.
##
## No Plate/Door here on purpose: combining a brand-new hazard with the
## existing Plate+Door causal chain in the same level would teach two
## things at once. This level is only about the hazard.

const LASER_SCENE: PackedScene = preload("res://hazards/timed_laser.tscn")
const EXIT_SCENE: PackedScene = preload("res://interactions/exit.tscn")

const ARENA_RECT := Rect2(90, 300, 900, 1500)
const SPAWN_POSITION := Vector2(540, 450)
const LASER_POSITION := Vector2(540, 1050) # spans the full room width — no way around it, only through.
const EXIT_POSITION := Vector2(540, 1650)

func _build_level() -> void:
	loop_duration_ticks = 480 # 8s — comfortably more than one 5s laser cycle to observe first.
	spawn_position = SPAWN_POSITION

	_add_room_walls(ARENA_RECT)

	var laser: TimedLaser = LASER_SCENE.instantiate()
	laser.position = LASER_POSITION
	laser.beam_length = ARENA_RECT.size.x
	laser.player_killed.connect(_session.retry_current_loop)
	add_child(laser)
	register_hazard(laser)
	# No register_resettable() needed: the laser has no state of its own —
	# its phase is derived fresh from tick 0 automatically on every reset.

	var exit_node: Exit = EXIT_SCENE.instantiate()
	exit_node.position = EXIT_POSITION
	exit_node.player_reached.connect(_session.complete_level)
	add_child(exit_node)
