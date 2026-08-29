extends Node

## Global haptic event dispatcher (V4.2 Phase 7/8). Autoload for the same
## reason as GameAudio — small interactable scripts need to trigger a
## restrained haptic tier without owning platform-vibration details
## themselves.
##
## Player-only by design (Phase 8/48): Echo-triggered interactions never
## haptic. Haptics represent what the device holder feels right now; a
## replaying Echo re-triggering a Plate it already triggered once is
## historical, not a new physical event the player caused — vibrating for
## it would mean repeated buzzing every loop for the same original action.
## `pulse()` silently no-ops for source == &"echo"; call sites do not need
## their own source check.
##
## `Input.vibrate_handheld()` is a single native call that already
## no-ops safely on platforms/devices without haptic support — no extra
## platform branching needed here.

const _DURATIONS_MS := {
	&"very_light": 8,
	&"light": 15,
	&"medium": 25,
	&"strong": 60,
}

## event -> intensity tier (Phase 7 hierarchy). Not every event haptics —
## e.g. Sensor/Window/Toggle-lock states are sound/visual only.
const _EVENTS := {
	&"plate_press": &"very_light",
	&"ui_primary": &"very_light",
	&"toggle_switch": &"light",
	&"hazard_warning": &"very_light", # subtle lead-time cue, never continuous.
	&"loop_commit": &"medium",
	&"manual_end_loop": &"medium",
	&"hazard_death": &"strong",
	&"level_complete": &"medium",
	&"campaign_complete": &"medium",
	&"resonance_resolve": &"medium", # the same weight as sync_success: both are "we did it together".
	&"teleport_jump": &"medium",
	&"sync_success": &"light", # V5.1: satisfying but restrained — always source=&"player" (see SyncNode._resolve()).
	&"router_flip": &"very_light", # a quiet mechanical click, like toggle_switch but lighter — it's the player's own choice, not an accept/reject cue.
	# Player Customization Market (section 63): purchase = light/medium
	# single pulse, equip = very light. No aggressive vibration.
	&"purchase_success": &"medium",
	&"equip_cosmetic": &"very_light",
}

func pulse(event: StringName, source: StringName = &"player") -> void:
	if source == &"echo": # Phase 48 — never haptic for a replaying Echo.
		return
	if not AppSettings.settings.haptics_enabled:
		return
	if not _EVENTS.has(event):
		return
	var tier: StringName = _EVENTS[event]
	Input.vibrate_handheld(_DURATIONS_MS[tier])
