extends Node

## Global audio event dispatcher (V4.2 Phase 2/3). Autoload — same
## justification as AppSettings: dozens of small interactable scripts
## (PressurePlate, Door, ToggleSwitch, ...) need to trigger causal sound,
## and threading an AudioController reference through every scene
## constructor would be worse coupling than one small global. Gameplay
## nodes never own AudioStreamPlayer lifecycle themselves — they call
## GameAudio.play(event, source) and this owns the pool/dedup/mixing.
##
## Event taxonomy (Phase 3) — one small Dictionary, not a framework:
## TEMPORAL (loop/Echo), MECHANICAL (Plate/Door/Toggle), EVENT (Sensor/
## Window), DANGER (hazard/death), SUCCESS (Exit/completion). Not every
## event has a sound — silence is used deliberately (e.g. Plate release,
## per DESIGN.md "use silence where better").
##
## Procedural tones via the existing ToneGenerator (audio/tone_generator.gd)
## — no new synthesis system, no external assets. Swapping in real sound
## assets later only means changing _EVENTS' entries to point at an
## AudioStream instead of a generated tone; call sites never change.

## frequency_hz, duration_s, base_volume — tuned as restrained placeholders
## per family (Phase 4): short/soft for MECHANICAL, a "double-tone" feel
## approximated by a slightly longer duration for TEMPORAL/Echo, a clean
## higher resolving tone for SUCCESS, compact/low (not alarm-like) for DANGER.
const _EVENTS := {
	# TEMPORAL
	&"loop_commit": [660.0, 0.12, 0.35],
	&"echo_materialize": [660.0, 0.12, 0.35],
	&"undo_echo": [520.0, 0.1, 0.3],
	&"manual_end_loop": [700.0, 0.1, 0.3],
	# MECHANICAL
	&"plate_press": [300.0, 0.08, 0.28],
	&"door_open": [420.0, 0.14, 0.3],
	&"door_close": [340.0, 0.14, 0.3],
	&"toggle_switch": [480.0, 0.1, 0.32],
	# EVENT
	&"sensor_triggered": [560.0, 0.09, 0.3],
	&"window_open": [500.0, 0.12, 0.3],
	&"window_close": [380.0, 0.12, 0.28],
	# DANGER
	&"hazard_warning": [320.0, 0.07, 0.22], # restrained, not an alarm -- readable lead time, not loud.
	&"hazard_active": [180.0, 0.1, 0.3], # sharper/lower than warning, distinct from hazard_death's sting.
	&"hazard_death": [140.0, 0.18, 0.4],
	# SUCCESS
	&"level_complete": [880.0, 0.25, 0.4],
	&"chapter_complete": [740.0, 0.3, 0.35],
	&"campaign_complete": [880.0, 0.4, 0.4],
	# V5 new mechanics
	&"echo_anchor_settle": [600.0, 0.16, 0.3], # a settling resolve, not a plain plate-press thunk.
	&"signal_inverter_flip": [420.0, 0.1, 0.28],
	&"sync_partial": [520.0, 0.08, 0.22], # one half arrives — small, not a full accept cue.
	&"sync_success": [700.0, 0.22, 0.38], # satisfying combined resolve, longer than a single-trigger accept.
	&"sync_release": [300.0, 0.09, 0.16], # soft, not a failure buzzer — the window just expired.
	&"router_flip": [460.0, 0.07, 0.24], # a physical switch-click, distinct from signal_inverter_flip's lower tone.
	# V7 new mechanics (§39: a cue only where the player needs to KNOW something
	# they cannot see, and nothing that repeats often is allowed to be loud).
	&"relay_fire": [540.0, 0.09, 0.26], # a relay's output turning on — often off-screen, so it needs a voice.
	&"beacon_pulse": [660.0, 0.05, 0.10], # deliberately the quietest cue in the game: it repeats every few seconds forever.
	&"resonance_resolve": [720.0, 0.2, 0.36], # the ring filling — a fuller sibling of sync_success, since it needs bodies rather than timing.
	&"teleport_jump": [620.0, 0.12, 0.3],
	# UI
	&"ui_primary": [600.0, 0.06, 0.2],
	&"ui_back": [440.0, 0.06, 0.18],
	# V5 Phase 7: wrong-actor / wrong-condition rejection — low pitch, soft,
	# short. Must read as "not yet, wrong actor" not as an error buzzer.
	&"blocked": [220.0, 0.09, 0.16],
	# Player Customization Market — restrained, reuses UI/SUCCESS families
	# rather than six near-identical new sounds (brief section 62).
	&"cosmetic_preview": [500.0, 0.05, 0.14], # quieter than ui_back -- previewing isn't a navigation action.
	&"purchase_success": [780.0, 0.2, 0.34],
	&"purchase_denied": [260.0, 0.08, 0.18],
	&"equip_cosmetic": [560.0, 0.07, 0.22],
}

const POOL_SIZE := 4
const ECHO_VOLUME_SCALE := 0.55 # Phase 8: Echo-triggered reads as quieter/softer, still recognizable.
const DEDUP_WINDOW_S := 0.08 # Phase 5: collapse near-simultaneous identical events (multiple Echoes hitting one Plate).

var _pool: Array[AudioStreamPlayer] = []
var _next_pool_index: int = 0
var _last_played_at: Dictionary = {} # event name -> Time.get_ticks_msec() of last actual playback.

func _ready() -> void:
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_pool.append(player)

## V4.3 ObjectDB-leak root cause: a pooled AudioStreamPlayer that is still
## mid-playback when the process quits leaves its AudioStreamPlaybackWAV
## (and the AudioStreamWAV it wraps) reported as leaked — the AudioServer
## mix thread doesn't necessarily tear the playback down synchronously with
## node deletion at engine shutdown. Never actually a UI/autoload node
## leak. Called from _exit_tree() (real app quit) and explicitly by
## tests/run_tests.gd before quit() (a headless test run fires many events
## in quick succession with nothing waiting for playback to finish).
func stop_all() -> void:
	for player in _pool:
		player.stop()

func _exit_tree() -> void:
	stop_all()

## source: &"player" or &"echo" — echo playback is quieter and never
## triggers haptics (see GameHaptics), reinforcing current-self vs
## past-self without relying on color.
func play(event: StringName, source: StringName = &"player") -> void:
	if not AppSettings.settings.sound_enabled:
		return
	if not _EVENTS.has(event):
		return
	if _is_deduped(event):
		return

	var entry: Array = _EVENTS[event]
	var frequency_hz: float = entry[0]
	var duration_s: float = entry[1]
	var volume: float = entry[2]
	if source == &"echo":
		volume *= ECHO_VOLUME_SCALE

	var player := _pool[_next_pool_index]
	_next_pool_index = (_next_pool_index + 1) % _pool.size()
	player.stream = ToneGenerator.make_tone(frequency_hz, duration_s, volume)
	player.play()

func _is_deduped(event: StringName) -> bool:
	var now := Time.get_ticks_msec()
	var last: int = _last_played_at.get(event, -999999)
	if now - last < int(DEDUP_WINDOW_S * 1000.0):
		return true
	_last_played_at[event] = now
	return false
