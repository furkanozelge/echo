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

func test_starts_closed_and_blocking() -> bool:
	var door := _new_ready_door()
	var ok: bool = not door.is_open and not _collision_of(door).disabled
	door.free()
	return ok

func test_set_open_true_disables_collision() -> bool:
	var door := _new_ready_door()
	door.set_open(true)
	var ok: bool = door.is_open and _collision_of(door).disabled
	door.free()
	return ok

func test_set_open_false_re_enables_collision() -> bool:
	var door := _new_ready_door()
	door.set_open(true)
	door.set_open(false)
	var ok: bool = not door.is_open and not _collision_of(door).disabled
	door.free()
	return ok

func test_set_open_same_state_is_idempotent() -> bool:
	var door := _new_ready_door()
	door.set_open(false) # already closed
	var ok: bool = not door.is_open and not _collision_of(door).disabled
	door.free()
	return ok
