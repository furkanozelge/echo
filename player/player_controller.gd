class_name PlayerController
extends CharacterBody2D

## Kinematic one-finger movement, plus interaction (plate/echo) via physics
## layers. Movement source is isolated in MovementInput so this script never
## touches raw touch/mouse events directly.

@export var move_speed_px_s: float = 420.0

@onready var _input: MovementInput = $MovementInput

var _input_enabled: bool = true

func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled

func _physics_process(_delta: float) -> void:
	var move_vector := Vector2.ZERO
	if _input_enabled:
		move_vector = _input.get_move_vector()
	velocity = move_vector * move_speed_px_s
	move_and_slide()
