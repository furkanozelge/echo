class_name PlayerController
extends CharacterBody2D

## Kinematic one-finger movement. Wall collision only in M1 — no Echo/plate
## interaction yet. Movement source is isolated in MovementInput so this
## script never touches raw touch/mouse events directly.

@export var move_speed_px_s: float = 420.0

@onready var _input: MovementInput = $MovementInput

func _physics_process(_delta: float) -> void:
	var move_vector := _input.get_move_vector()
	velocity = move_vector * move_speed_px_s
	move_and_slide()
