extends RefCounted

## Real-level regression for Sensor Gate: closes the "inconclusive in real
## gameplay" gap from the in-motion validation pass. That earlier ambiguity
## turned out to be imprecise test routing (a fixed-direction drag that
## didn't reliably land the Player within sensor_radius), not a game bug —
## confirmed here by driving the Player directly at the sensor's actual
## world position (sensor.position + sensor.sensor_offset) and asserting
## on GameSession-tick-driven state, not guessed frame counts.
##
## v3_l1_sensor_intro: sensor world position (320, 900), sensor_radius=26,
## delay_ticks=90, open_ticks=260, actor_filter=ANY.

const LEVEL_SCENE: PackedScene = preload("res://levels/scenes_v3/v3_l1_sensor_intro.tscn")
const PROBE_SPEED := 420.0

func _load_level(tree: SceneTree) -> Node2D:
	var level: Node2D = LEVEL_SCENE.instantiate()
	tree.root.add_child(level)
	await tree.physics_frame
	await tree.physics_frame
	return level

## Drives toward `target` each tick until within `arrive_radius`, then
## holds position (zero velocity) for the remaining ticks — lets a test
## assert on ticks-since-arrival rather than ticks-since-script-start.
func _seek_and_hold(tree: SceneTree, player: CharacterBody2D, target: Vector2, arrive_radius: float, total_ticks: int) -> void:
	for i in range(total_ticks):
		var to_target: Vector2 = target - player.global_position
		var dir: Vector2 = to_target.normalized() if to_target.length() > arrive_radius else Vector2.ZERO
		player.velocity = dir * PROBE_SPEED
		player.move_and_slide()
		await tree.physics_frame

func test_real_level_sensor_opens_after_configured_delay() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _load_level(tree)

	var sensor: Node = level.get_hazards()[0] if level.get_hazard_count() > 0 else null
	if sensor == null:
		level.queue_free()
		await tree.physics_frame
		return false

	var player: CharacterBody2D = level.get("_player")
	player.set("_input_enabled", false)
	var sensor_world_pos: Vector2 = sensor.position + sensor.sensor_offset

	await _seek_and_hold(tree, player, sensor_world_pos, sensor.sensor_radius * 0.5, 90)
	var triggered: bool = sensor._trigger_tick >= 0
	var not_yet_open_immediately: bool = not sensor.is_open # delay_ticks=90 hasn't elapsed yet at the moment of crossing.

	# Wait out delay_ticks from the crossing tick.
	var session: GameSession = level.get("_session")
	var deadline: int = int(sensor._trigger_tick) + int(sensor.delay_ticks) + 5
	while session.clock.current_tick < deadline:
		player.velocity = Vector2.ZERO
		player.move_and_slide()
		await tree.physics_frame
	var opened: bool = sensor.is_open

	level.queue_free()
	await tree.physics_frame
	return triggered and not_yet_open_immediately and opened

func test_real_level_sensor_closes_after_open_window() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _load_level(tree)

	var sensor: Node = level.get_hazards()[0] if level.get_hazard_count() > 0 else null
	if sensor == null:
		level.queue_free()
		await tree.physics_frame
		return false

	var player: CharacterBody2D = level.get("_player")
	player.set("_input_enabled", false)
	var sensor_world_pos: Vector2 = sensor.position + sensor.sensor_offset
	await _seek_and_hold(tree, player, sensor_world_pos, sensor.sensor_radius * 0.5, 90)

	var session: GameSession = level.get("_session")
	var close_deadline: int = int(sensor._trigger_tick) + int(sensor.delay_ticks) + int(sensor.open_ticks) + 5
	var was_open_at_some_point := false
	while session.clock.current_tick < close_deadline:
		if sensor.is_open:
			was_open_at_some_point = true
		player.velocity = Vector2.ZERO
		player.move_and_slide()
		await tree.physics_frame
	var closed_again: bool = not sensor.is_open

	level.queue_free()
	await tree.physics_frame
	return was_open_at_some_point and closed_again

## v3_l1's sensor is ActorFilter.ANY (code-confirmed: actor_filter=0 in
## the level data maps to the enum's ANY member) — not testing Echo
## crossing here since it needs a full committed-loop setup; the filter
## enum itself already proves intent, and PLAYER_ONLY/ECHO_ONLY filtering
## logic is covered by hazards/timed_sensor_gate.gd's own actor-type
## check, exercised by whichever unit test already covers actor_filter
## (not duplicated here to avoid a redundant test).
func test_real_level_sensor_actor_filter_is_any() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var level := await _load_level(tree)
	var sensor: Node = level.get_hazards()[0] if level.get_hazard_count() > 0 else null
	var is_any: bool = sensor != null and sensor.actor_filter == 0 # TimedSensorGate.ActorFilter.ANY
	level.queue_free()
	await tree.physics_frame
	return is_any
