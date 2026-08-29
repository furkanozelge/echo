extends Node

## Autoload singleton, same exception/reasoning as AppSettings: the Market
## screen, Home (equipped preview), HUD (completion Gold toast), and the
## real gameplay spawn path (LevelBridge3D) all need the current
## Gold/ownership/equipped state with no natural shared parent. Holds ONLY
## the loaded PlayerEconomy resource + a changed signal so a purchase/equip
## in the Market takes effect immediately in the next spawn/preview.

signal changed

var economy: PlayerEconomy

func _ready() -> void:
	economy = PlayerEconomy.load_or_default()
	# Section 29 — grant first-clear Gold retroactively, exactly once, for
	# any level a save already completed before Gold existed.
	if not economy.retroactive_grant_applied:
		var progress := CampaignProgress.load_or_default()
		economy.apply_retroactive_grant(progress.completed)

func equipped_shape() -> PlayerShapeDef:
	return PlayerShapeCatalog.get_shape(economy.equipped_shape_id)

func equipped_color() -> PlayerColorDef:
	return PlayerColorCatalog.get_color(economy.equipped_color_id)

func purchase_shape(id: StringName) -> bool:
	var ok := economy.purchase_shape(id)
	if ok:
		changed.emit()
	return ok

func purchase_color(id: StringName) -> bool:
	var ok := economy.purchase_color(id)
	if ok:
		changed.emit()
	return ok

func equip_shape(id: StringName) -> bool:
	var ok := economy.equip_shape(id)
	if ok:
		changed.emit()
	return ok

func equip_color(id: StringName) -> bool:
	var ok := economy.equip_color(id)
	if ok:
		changed.emit()
	return ok

## Called by LevelRunner on real level completion. Returns a small report
## dict so HUD can show what was actually earned this attempt.
func reward_for_completion(level_id: StringName, is_first_clear: bool, is_new_no_death: bool, is_new_echo_best: bool) -> Dictionary:
	var total := 0
	if is_first_clear:
		total += economy.claim_first_clear_reward(level_id)
	else:
		total += economy.claim_repeat_reward()
	if is_new_no_death:
		total += economy.claim_no_death_bonus(level_id)
	if is_new_echo_best:
		total += economy.claim_echo_bonus(level_id)
	if total > 0:
		changed.emit()
	return {"gold_earned": total, "gold_balance": economy.gold}
