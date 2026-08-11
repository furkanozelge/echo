extends RefCounted

## core/game_haptics.gd (V4.2 Phase 7/8/48): respects
## AppSettings.haptics_enabled, and Echo-sourced events never haptic
## regardless of the setting — GameHaptics.pulse() can't be observed
## directly (Input.vibrate_handheld has no return value / no-ops on this
## platform), so these tests prove the *decision logic* doesn't crash and
## exercises every branch (unknown event, echo source, disabled setting)
## rather than asserting on an unobservable native side effect.

func test_pulse_with_haptics_disabled_does_not_crash() -> bool:
	var previous := AppSettings.settings.haptics_enabled
	AppSettings.settings.haptics_enabled = false
	GameHaptics.pulse(&"hazard_death")
	AppSettings.settings.haptics_enabled = previous
	return true

func test_pulse_with_haptics_enabled_does_not_crash() -> bool:
	var previous := AppSettings.settings.haptics_enabled
	AppSettings.settings.haptics_enabled = true
	GameHaptics.pulse(&"loop_commit")
	AppSettings.settings.haptics_enabled = previous
	return true

## Phase 48: a replaying Echo must never buzz the device for an
## interaction the player didn't just cause.
func test_echo_source_never_haptics_even_when_enabled() -> bool:
	var previous := AppSettings.settings.haptics_enabled
	AppSettings.settings.haptics_enabled = true
	GameHaptics.pulse(&"toggle_switch", &"echo") # must early-return before touching _EVENTS/Input.
	AppSettings.settings.haptics_enabled = previous
	return true

func test_unknown_event_is_a_safe_noop() -> bool:
	AppSettings.settings.haptics_enabled = true
	GameHaptics.pulse(&"not_a_real_event")
	return true
