extends RefCounted

## Unit-level tests against TimedLaser in isolation: phase is a pure
## function of the tick it's given, nothing else.

const LASER_SCENE: PackedScene = preload("res://hazards/timed_laser.tscn")

func _new_ready_laser() -> TimedLaser:
	var laser: TimedLaser = LASER_SCENE.instantiate()
	laser._ready() # never added to a live tree in these unit tests.
	return laser

## A. Phase at known ticks is exactly reproducible, including the wrap
## back to SAFE at the start of the next cycle.
func test_phase_at_known_ticks() -> bool:
	var laser := _new_ready_laser() # cycle=300, safe=180, warning=30 -> active=[210,300).
	var checks := {
		0: TimedLaser.Phase.SAFE,
		179: TimedLaser.Phase.SAFE,
		180: TimedLaser.Phase.WARNING,
		209: TimedLaser.Phase.WARNING,
		210: TimedLaser.Phase.ACTIVE,
		299: TimedLaser.Phase.ACTIVE,
		300: TimedLaser.Phase.SAFE, # wraps: 300 % 300 == 0.
		480: TimedLaser.Phase.WARNING, # 480 % 300 == 180.
	}
	var ok := true
	for tick in checks:
		laser.set_tick(tick)
		if laser.phase != checks[tick]:
			ok = false
	laser.free()
	return ok

## B. The same tick always produces the same state, regardless of what
## ticks came before it — proves there is no hidden hysteresis/internal
## timer, only tick -> phase.
func test_same_tick_after_reset_produces_same_state() -> bool:
	var laser := _new_ready_laser()
	laser.set_tick(250) # deep in ACTIVE.
	laser.set_tick(0) # simulate a loop boundary resetting the clock to 0.
	var phase_after_reset := laser.phase

	var fresh := _new_ready_laser()
	fresh.set_tick(0)
	var fresh_phase := fresh.phase

	laser.free()
	fresh.free()
	return phase_after_reset == TimedLaser.Phase.SAFE and phase_after_reset == fresh_phase

## E. A Player already standing inside the beam's area when it transitions
## SAFE/WARNING -> ACTIVE must be caught, not just Players who walk in
## while already active.
func test_kills_if_already_inside_when_becoming_active() -> bool:
	var laser := _new_ready_laser()
	laser.set_tick(0) # SAFE
	var fired := []
	laser.player_killed.connect(func() -> void: fired.append(true))

	laser._on_body_entered(null) # Player is inside while still SAFE — no kill yet.
	var no_kill_while_safe: bool = fired.is_empty()

	laser.set_tick(210) # transitions straight into ACTIVE while still "inside".
	var killed_on_transition: bool = fired.size() == 1

	laser.free()
	return no_kill_while_safe and killed_on_transition

## F (part 1). A body on the EchoSensor layer alone (not PlayerBody) can
## never even trigger body_entered — the mask excludes it structurally,
## not via a runtime "is this an Echo?" check.
func test_collision_mask_only_includes_player_body_layer() -> bool:
	var laser := _new_ready_laser()
	var ok: bool = laser.collision_mask == 2 # PlayerBody only (see project.godot layer names).
	laser.free()
	return ok

func test_does_not_re_kill_repeatedly_while_player_stays_inside_active() -> bool:
	var laser := _new_ready_laser()
	var kills := [] # mutable box; GDScript lambdas don't reliably rebind bare locals.
	laser.player_killed.connect(func() -> void: kills.append(true))

	laser.set_tick(210) # -> ACTIVE, nobody inside yet.
	laser._on_body_entered(null) # Player walks in while active.
	for t in range(211, 260): # stays inside for the rest of the active window.
		laser.set_tick(t)

	laser.free()
	return kills.size() == 1

func test_rearms_for_the_next_active_window() -> bool:
	var laser := _new_ready_laser()
	var kills := []
	laser.player_killed.connect(func() -> void: kills.append(true))

	laser.set_tick(210) # cycle 1 ACTIVE begins.
	laser._on_body_entered(null)
	laser.set_tick(0) # loop boundary reset (mid-cycle jump, as a real reset would do).
	laser.set_tick(210) # cycle "2" ACTIVE begins again, Player still marked inside.

	laser.free()
	return kills.size() == 2
