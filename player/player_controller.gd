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

## Which way the Player actually travelled over the last physics tick.
##
## Measured as DISPLACEMENT rather than read off `velocity`, because velocity is
## an intention and displacement is what happened: a body pressed into a wall
## has velocity and no travel, and a dev driver that assigns velocity between
## frames has its value overwritten before area signals fire. The V7 Direction
## Sensor asks both actors the same question this way — an Echo answers it from
## its recording (EchoPlayback.travel_direction), the Player from this.
func travel_direction() -> Vector2:
	return _travel

var _prev_position: Vector2 = Vector2.ZERO
var _travel: Vector2 = Vector2.ZERO

func _ready() -> void:
	_prev_position = global_position

func _physics_process(_delta: float) -> void:
	_travel = global_position - _prev_position
	_prev_position = global_position
	if not _input_enabled:
		# A dev driver (the headless campaign solver) owns movement this tick and
		# calls apply_movement() itself. Resolving a second, zero-input movement
		# here would apply every FlowStrip's push twice per tick — the scripted
		# Player would crawl through a current the real one walks through.
		return
	apply_movement(_input.get_move_vector() * move_speed_px_s)
