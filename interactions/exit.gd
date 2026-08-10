class_name Exit
extends Area2D

## Only the current Player completes a level — collision_mask is scoped to
## the PlayerBody layer alone, so Echoes (EchoSensor layer) can never
## trigger it even if one passes through the same space.
##
## Deliberately NOT a filled disc: Player and Echo are already solid
## circles, so a matching solid Exit would fight them for silhouette.
## A glowing portal ring with a soft empty center reads as a destination,
## not another actor — distinct hierarchy per DESIGN.md's "silhouette
## must help, not color alone."

signal player_reached

const EXIT_COLOR := Color(0.663, 1.0, 0.561) # DESIGN.md success #A9FF8F.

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
	var idle_pulse := 0.92 + 0.08 * sin(_t * 1.7)
	var scale := idle_pulse + _completion_pulse * 0.35
	var r := radius * scale

	# Soft glow filling the ring, empty at the very center — a portal, not a disc.
	draw_circle(Vector2.ZERO, r * 0.85, Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, 0.08 + _completion_pulse * 0.18))
	draw_circle(Vector2.ZERO, r * 0.55, Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, 0.14 + _completion_pulse * 0.22))

	# Ring — the actual silhouette.
	var ring_alpha := 0.95
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, ring_alpha), 5.0)
	draw_arc(Vector2.ZERO, r * 1.18, 0.0, TAU, 48, Color(EXIT_COLOR.r, EXIT_COLOR.g, EXIT_COLOR.b, 0.3 + _completion_pulse * 0.4), 2.0)
