class_name TimedLaser
extends Area2D

## Deterministic timed hazard. Phase is a pure function of the tick it's
## given via set_tick() — driven once per physics tick by LevelRunner,
## exactly like EchoPlayback.set_tick() — never an internal Timer, tween,
## or wall-clock value. A loop boundary resets GameSession's clock to 0,
## which alone reproduces the exact same phase here; there is no internal
## state that needs explicit clearing.
##
## SAFE -> WARNING -> ACTIVE, repeating every cycle_ticks from tick 0.
## Kills the current Player on contact while ACTIVE (retry, not a
## physical block — this is an Area2D, movement is never obstructed).
## Never detects Echoes: collision_mask is the PlayerBody layer only, so
## Echo overlap is structurally invisible to this node, not filtered by
## a runtime check.

signal player_killed

enum Phase { SAFE, WARNING, ACTIVE }

@export var cycle_ticks: int = 300 # 5s @ 60 ticks/s.
@export var safe_ticks: int = 180 # 3.0s — generous, non-precision crossing window.
@export var warning_ticks: int = 30 # 0.5s — readable, deterministic buildup before lethal.
# The active window is whatever remains of the cycle after safe+warning.
@export var beam_length: float = 900.0
@export var beam_width: float = 24.0

const ACTIVE_COLOR := Color(1.0, 0.302, 0.427, 0.95) # DESIGN.md hazard hex #FF4D6D, exact lethal area.
const SAFE_COLOR := Color(0.35, 0.106, 0.15, 0.35) # same hazard hue, dimmed: clearly non-lethal.
const WARNING_COLOR := Color(0.85, 0.24, 0.34, 0.6) # same hazard hue, mid-brightness buildup.
const EMITTER_RADIUS := 11.0

var phase: Phase = Phase.SAFE

var _player_inside: bool = false
var _kill_armed: bool = true # false once a kill has fired for the current ACTIVE window.
var _t: float = 0.0

func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(beam_length, beam_width)
	($CollisionShape2D as CollisionShape2D).shape = shape
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

## Called once per physics tick by LevelRunner with the authoritative
## session tick — the only input this hazard's state ever depends on.
func set_tick(tick: int) -> void:
	var new_phase := _phase_for(tick % cycle_ticks)
	if new_phase == phase:
		return
	var entering_active := new_phase == Phase.ACTIVE
	phase = new_phase
	queue_redraw()
	if entering_active:
		_try_kill() # catches: Player was already standing inside when it went lethal.
	else:
		_kill_armed = true # leaving ACTIVE re-arms for the next cycle.

func _phase_for(t: int) -> Phase:
	if t < safe_ticks:
		return Phase.SAFE
	elif t < safe_ticks + warning_ticks:
		return Phase.WARNING
	else:
		return Phase.ACTIVE

func _on_body_entered(_body: Node2D) -> void:
	_player_inside = true
	if phase == Phase.ACTIVE:
		_try_kill() # catches: Player walked in while already lethal.

func _on_body_exited(_body: Node2D) -> void:
	_player_inside = false

func _try_kill() -> void:
	if not _kill_armed or not _player_inside:
		return
	_kill_armed = false
	player_killed.emit()

func _draw() -> void:
	var half := Vector2(beam_length, beam_width) / 2.0
	var emitter_color: Color

	match phase:
		Phase.SAFE:
			# Thin dim standby line only — reads as "off", not a bar.
			draw_rect(Rect2(Vector2(-half.x, -2.0), Vector2(beam_length, 4.0)), SAFE_COLOR)
			emitter_color = Color(SAFE_COLOR.r, SAFE_COLOR.g, SAFE_COLOR.b, 0.7)
		Phase.WARNING:
			# Building up: pulsing mid-width beam, faster than the Echo's calm pulse.
			var pulse := 0.55 + 0.45 * sin(_t * 11.0)
			var w := beam_width * 0.55
			draw_rect(Rect2(Vector2(-half.x, -w / 2.0), Vector2(beam_length, w)),
				Color(WARNING_COLOR.r, WARNING_COLOR.g, WARNING_COLOR.b, WARNING_COLOR.a * pulse))
			emitter_color = Color(WARNING_COLOR.r, WARNING_COLOR.g, WARNING_COLOR.b, pulse)
		Phase.ACTIVE:
			# Full beam plus a soft glow band behind it — genuinely looks dangerous.
			draw_rect(Rect2(Vector2(-half.x, -half.y * 2.0), Vector2(beam_length, beam_width * 2.0)),
				Color(ACTIVE_COLOR.r, ACTIVE_COLOR.g, ACTIVE_COLOR.b, 0.18))
			draw_rect(Rect2(-half, Vector2(beam_length, beam_width)), ACTIVE_COLOR)
			emitter_color = ACTIVE_COLOR

	_draw_emitter(Vector2(-half.x, 0.0), emitter_color)
	_draw_emitter(Vector2(half.x, 0.0), emitter_color)

func _draw_emitter(at: Vector2, color: Color) -> void:
	draw_circle(at, EMITTER_RADIUS, Color(color.r, color.g, color.b, color.a * 0.35))
	draw_circle(at, EMITTER_RADIUS * 0.55, color)
