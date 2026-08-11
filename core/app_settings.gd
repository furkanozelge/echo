extends Node

## Autoload singleton — the one exception to "avoid autoloads" (CLAUDE.md):
## reduced_motion/sound_enabled/haptics_enabled are consulted by deeply
## nested leaf presentation nodes (PlayerVisual, EchoVisual, Exit, HUD, the
## Settings overlay itself) that have no natural parent chain back to
## main.gd's campaign controller. Threading a Settings reference through
## every scene constructor would be worse coupling than one small global.
##
## Holds ONLY the loaded Settings resource + a changed signal so a toggle
## in the Settings overlay takes effect immediately in already-running
## gameplay (e.g. flipping Reduced Motion mid-level). Never touches
## campaign/save state — that stays in CampaignProgress.

signal changed

var settings: Settings

func _ready() -> void:
	settings = Settings.load_or_default()

func set_sound_enabled(value: bool) -> void:
	settings.sound_enabled = value
	settings.save()
	changed.emit()

func set_haptics_enabled(value: bool) -> void:
	settings.haptics_enabled = value
	settings.save()
	changed.emit()

func set_reduced_motion(value: bool) -> void:
	settings.reduced_motion = value
	settings.save()
	changed.emit()
