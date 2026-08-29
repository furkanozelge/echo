class_name PlayerController
extends CharacterBody2D

## Kinematic one-finger movement, plus interaction (plate/echo) via physics
## layers. Movement source is isolated in MovementInput so this script never
## touches raw touch/mouse events directly.

@export var move_speed_px_s: float = 420.0

@onready var _input: MovementInput = $MovementInput

var _input_enabled: bool = true

## V7: FlowStrips the Player is currently standing in. The strips register
## themselves (they own the Area2D that can see the Player, not the reverse),
## and their push is summed here so overlapping strips compose predictably
## instead of one silently winning.
var _flow_strips: Array[Node] = []

func set_input_enabled(enabled: bool) -> void:
	_input_enabled = enabled

func add_flow_strip(strip: Node) -> void:
	if not _flow_strips.has(strip):
		_flow_strips.append(strip)

func remove_flow_strip(strip: Node) -> void:
	_flow_strips.erase(strip)

func clear_flow_strips() -> void:
	_flow_strips.clear()

## Total external push acting on the Player this tick, px/s.
func flow_velocity() -> Vector2:
	var total := Vector2.ZERO
	for strip in _flow_strips:
		if is_instance_valid(strip):
			total += strip.push_velocity()
	return total

## THE single place Player movement is resolved. Real input goes through
## _physics_process below; dev drivers (headless solvers) call this directly
## with their own desired velocity, so both paths get identical flow-strip
## handling instead of the scripted path quietly ignoring it.
func apply_movement(desired_velocity: Vector2) -> void:
	velocity = desired_velocity + flow_velocity()
	move_and_slide()

func _physics_process(_delta: float) -> void:
	var move_vector := Vector2.ZERO
	if _input_enabled:
		move_vector = _input.get_move_vector()
	apply_movement(move_vector * move_speed_px_s)
