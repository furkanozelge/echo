class_name Exit
extends Area2D

## Only the current Player completes a level — collision_mask is scoped to
## the PlayerBody layer alone, so Echoes (EchoSensor layer) can never
## trigger it even if one passes through the same space.
##
## Deliberately not a filled disc: Player/Echo are solid tokens, so a
## matching solid Exit would fight them for silhouette. A flat concentric
## target mark reads as a destination, not another actor — distinct
## hierarchy per DESIGN.md's "silhouette must help, not color alone." No
## glow, no bloom: motion (a slow, small scale breathe) carries the idle
## cue instead.

signal player_reached

const EXIT_COLOR := Color(0.247, 0.478, 0.361) # DESIGN.md success #3F7A5C.

@export var radius: float = 46.0

var _t: float = 0.0
var _completion_pulse: float = 0.0 # 0 idle; briefly 1 on reaching the Exit.

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(_body: Node2D) -> void:
	_completion_pulse = 1.0
	if is_inside_tree(): # guards direct/unit-test calls made before the node ever entered a tree.
		var tween := create_tween()
		tween.tween_property(self, "_completion_pulse", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	player_reached.emit()

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var idle_pulse := 0.97 + 0.03 * sin(_t * 1.4) # extremely subtle — no bloom, just quiet life.
	var scale := idle_pulse + _completion_pulse * 0.25
	var r := radius * scale

	# Flat concentric target mark: two rings + a small solid center dot.
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, EXIT_COLOR, 4.0)
	draw_arc(Vector2.ZERO, r * 0.62, 0.0, TAU, 40, Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, 0.7), 3.0)
	draw_circle(Vector2.ZERO, r * 0.16, Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, 0.85 + _completion_pulse * 0.15))
