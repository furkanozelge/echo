extends RefCounted

const DOOR_SCENE: PackedScene = preload("res://interactions/door.tscn")

## _ready() is called manually since these nodes are never added to a live
## SceneTree in this headless test — Godot only fires _ready() on tree entry.
func _new_ready_door() -> Door:
	var door: Door = DOOR_SCENE.instantiate()
	door._ready()
	return door

func _collision_of(door: Door) -> CollisionShape2D:
	return door.get_node("CollisionShape2D") as CollisionShape2D

## set_open() defers the actual collision-shape toggle (it can be called
## from inside a physics callback chain, where a synchronous change is
## rejected by the physics server) — a frame must pass before `disabled`
## reflects the new state.
func _flush_deferred() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.process_frame

func test_starts_closed_and_blocking() -> bool:
	var door := _new_ready_door()
	var ok: bool = not door.is_open and not _collision_of(door).disabled
	door.free()
	return ok

func test_set_open_true_disables_collision() -> bool:
	var door := _new_ready_door()
	door.set_open(true)
	await _flush_deferred()
	var ok: bool = door.is_open and _collision_of(door).disabled
	door.free()
	return ok

func test_set_open_false_re_enables_collision() -> bool:
	var door := _new_ready_door()
	door.set_open(true)
	await _flush_deferred()
	door.set_open(false)
	await _flush_deferred()
	var ok: bool = not door.is_open and not _collision_of(door).disabled
	door.free()
	return ok

func test_set_open_same_state_is_idempotent() -> bool:
	var door := _new_ready_door()
	door.set_open(false) # already closed
	await _flush_deferred()
	var ok: bool = not door.is_open and not _collision_of(door).disabled
	door.free()
	return ok

## is_open (the logical flag) must always be correct synchronously, even
## before the deferred physics-shape change lands — callers like the HUD or
## puzzle logic that only read is_open must never see a stale value.
func test_is_open_flag_updates_synchronously() -> bool:
	var door := _new_ready_door()
	door.set_open(true)
	var ok: bool = door.is_open # checked BEFORE any frame flush, on purpose
	door.free()
	return ok
