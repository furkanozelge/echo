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

## V6 (visual rebuild): the previous SAFE/WARNING/ACTIVE bar plus 4px end
## dots read, honestly, as exactly "laser = red line" — the specific
## anti-pattern this rebuild's brief calls out by name. Kept the same
## deterministic tick-driven phase logic (untouched, this is presentation
## only) but gave the beam real endpoints: two solid ink emitter posts
## (Phase 33/34, "sharp, active, tense... not a neon beam") that the beam
## visibly runs BETWEEN, so it reads as a barrier mounted to the
## architecture rather than a floating line. SAFE now nearly disappears
## (Phase 34: "dormant: almost absent") and ACTIVE gets real weight.
const ACTIVE_COLOR := Color(0.82, 0.322, 0.29, 0.95) # DESIGN.md hazard #D1524A, exact lethal area.
const SAFE_COLOR := Color(0.82, 0.322, 0.29, 0.14) # dormant — almost absent, not just dimmed.
const WARNING_COLOR := Color(0.82, 0.322, 0.29, 0.65) # same hue, mid-weight buildup.
const EMITTER_COLOR := Palette.WALL # posts read as architecture, not part of the hazard's own color family.
const EMITTER_SIZE := Vector2(14.0, 22.0)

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
	_draw_emitter(Vector2(-half.x, 0.0))
	_draw_emitter(Vector2(half.x, 0.0))

	match phase:
		Phase.SAFE:
			# Almost absent — a hairline reference, not a barrier.
			draw_rect(Rect2(Vector2(-half.x, -1.5), Vector2(beam_length, 3.0)), SAFE_COLOR)
		Phase.WARNING:
			# Building up: restrained pulse in weight, not glow.
			var pulse := 0.6 + 0.4 * sin(_t * 8.0)
			var w := beam_width * 0.5
			draw_rect(Rect2(Vector2(-half.x, -w / 2.0), Vector2(beam_length, w)),
				Color(WARNING_COLOR.r, WARNING_COLOR.g, WARNING_COLOR.b, WARNING_COLOR.a * pulse))
		Phase.ACTIVE:
			# Solid flat bar — the exact lethal region, no glow band.
			draw_rect(Rect2(-half, Vector2(beam_length, beam_width)), ACTIVE_COLOR)

## Two fixed architectural posts the beam runs between — the thing that
## turns "a red line" into "a barrier mounted between two points."
## Deliberately drawn in wall ink, not the hazard's own hue: these are the
## fixed structure; the beam is the part that changes.
func _draw_emitter(at: Vector2) -> void:
	draw_rect(Rect2(at - EMITTER_SIZE / 2.0, EMITTER_SIZE), EMITTER_COLOR)
