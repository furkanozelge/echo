class_name PlayerEconomy
extends RefCounted

## Gold currency + cosmetic ownership/equip state (Player Customization
## Market brief). Stored in its own save file, same pattern as
## PersonalBests/CampaignProgress: a corrupt economy file must never take
## campaign progress or settings down with it, and vice versa.
##
## Earn-only in this phase — no real-money purchases, no ads, no backend.
## All economy constants (starter Gold, rewards, migration marker) live
## here in one place rather than scattered through UI/gameplay scripts
## (brief section 55).

const SAVE_PATH := "user://player_economy.json"
const SAVE_VERSION := 1

## Data-driven starting economy (brief sections 30-32). Kept as consts,
## not buried in UI code, but still "config" in the sense that changing
## the game's economy balance means editing exactly these four numbers.
const STARTER_GOLD := 300
## V7 (§27) — the campaign went from 26 levels to 200, which multiplies the
## Gold supply by nearly eight. At the old flat 120 a player would have earned
## ~30,000 against a ~12,700 catalog and owned everything by the halfway mark,
## which turns the Market from a reason to keep playing into a formality.
##
## First-clear reward now RAMPS with chapter instead: 35 in Chapter 1 up to 80
## in Chapter 10, for ~11,500 across a full campaign. Against the catalog that
## means a thorough player can afford very nearly all of it by Level 200 and
## never quite everything, while an early player still unlocks something within
## the first chapter. Harder levels paying more is also just honest.
const FIRST_CLEAR_BASE := 30
const FIRST_CLEAR_PER_CHAPTER := 5
## Cosmetic rebuild pass (brief section 73/74): Gold should reward
## progression/achievement, not repeat-clear farming. Config-driven, still
## easy to reintroduce a small value later if that changes.
const REPEAT_CLEAR_REWARD := 0
const NO_DEATH_BEST_BONUS := 20
const ECHO_BEST_BONUS := 10

var gold: int = 0
var owned_shape_ids: Array[StringName] = []
var owned_color_ids: Array[StringName] = []
var equipped_shape_id: StringName = &""
var equipped_color_id: StringName = &""
var claimed_first_clear_reward_level_ids: Array[StringName] = []
var claimed_no_death_bonus_level_ids: Array[StringName] = []
var claimed_echo_bonus_level_ids: Array[StringName] = []
var retroactive_grant_applied: bool = false # migration marker (section 29).

static func _fresh() -> PlayerEconomy:
	var econ := PlayerEconomy.new()
	econ.gold = STARTER_GOLD
	econ.owned_shape_ids = [PlayerShapeCatalog.DEFAULT_SHAPE_ID, PlayerShapeCatalog.LEGACY_SHAPE_ID]
	econ.owned_color_ids = [PlayerColorCatalog.DEFAULT_COLOR_ID]
	econ.equipped_shape_id = PlayerShapeCatalog.DEFAULT_SHAPE_ID
	econ.equipped_color_id = PlayerColorCatalog.DEFAULT_COLOR_ID
	return econ

static func load_or_default() -> PlayerEconomy:
	if not FileAccess.file_exists(SAVE_PATH):
		return _fresh()

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return _fresh()
	var text := file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return _fresh()
	var data: Dictionary = parsed
	if not (data.get("gold") is int or data.get("gold") is float):
		return _fresh()

	var econ := PlayerEconomy.new()
	econ.gold = maxi(0, int(data["gold"]))
	econ.owned_shape_ids = _string_name_array(data.get("owned_shape_ids"))
	econ.owned_color_ids = _string_name_array(data.get("owned_color_ids"))
	econ.claimed_first_clear_reward_level_ids = _string_name_array(data.get("claimed_first_clear_reward_level_ids"))
	econ.claimed_no_death_bonus_level_ids = _string_name_array(data.get("claimed_no_death_bonus_level_ids"))
	econ.claimed_echo_bonus_level_ids = _string_name_array(data.get("claimed_echo_bonus_level_ids"))
	econ.retroactive_grant_applied = data.get("retroactive_grant_applied", false) == true

	# Section 71 — invalid/missing equipped IDs fall back safely instead of
	# crashing or wiping ownership.
	var equipped_shape: Variant = data.get("equipped_shape_id")
	econ.equipped_shape_id = StringName(equipped_shape) if equipped_shape is String and PlayerShapeCatalog.has_shape(StringName(equipped_shape)) \
		else PlayerShapeCatalog.DEFAULT_SHAPE_ID
	var equipped_color: Variant = data.get("equipped_color_id")
	econ.equipped_color_id = StringName(equipped_color) if equipped_color is String and PlayerColorCatalog.has_color(StringName(equipped_color)) \
		else PlayerColorCatalog.DEFAULT_COLOR_ID

	# The default shape/color and legacy shape are always owned, even if
	# the save predates them or somehow lost the entry — never let the
	# equipped default be unpurchasable-but-unowned.
	if not econ.owned_shape_ids.has(PlayerShapeCatalog.DEFAULT_SHAPE_ID):
		econ.owned_shape_ids.append(PlayerShapeCatalog.DEFAULT_SHAPE_ID)
	if not econ.owned_shape_ids.has(PlayerShapeCatalog.LEGACY_SHAPE_ID):
		econ.owned_shape_ids.append(PlayerShapeCatalog.LEGACY_SHAPE_ID)
	if not econ.owned_color_ids.has(PlayerColorCatalog.DEFAULT_COLOR_ID):
		econ.owned_color_ids.append(PlayerColorCatalog.DEFAULT_COLOR_ID)
	if not econ.owned_shape_ids.has(econ.equipped_shape_id):
		econ.equipped_shape_id = PlayerShapeCatalog.DEFAULT_SHAPE_ID
	if not econ.owned_color_ids.has(econ.equipped_color_id):
		econ.equipped_color_id = PlayerColorCatalog.DEFAULT_COLOR_ID
	return econ

static func _string_name_array(value: Variant) -> Array[StringName]:
	var result: Array[StringName] = []
	if value is Array:
		for v in value:
			if v is String:
				result.append(StringName(v))
	return result

func save() -> void:
	var data := {
		"version": SAVE_VERSION,
		"gold": gold,
		"owned_shape_ids": owned_shape_ids.map(func(id): return String(id)),
		"owned_color_ids": owned_color_ids.map(func(id): return String(id)),
		"equipped_shape_id": String(equipped_shape_id),
		"equipped_color_id": String(equipped_color_id),
		"claimed_first_clear_reward_level_ids": claimed_first_clear_reward_level_ids.map(func(id): return String(id)),
		"claimed_no_death_bonus_level_ids": claimed_no_death_bonus_level_ids.map(func(id): return String(id)),
		"claimed_echo_bonus_level_ids": claimed_echo_bonus_level_ids.map(func(id): return String(id)),
		"retroactive_grant_applied": retroactive_grant_applied,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return # best-effort: a failed write should not crash a purchase/reward.
	file.store_string(JSON.stringify(data))
	file.close()

func owns_shape(id: StringName) -> bool:
	return owned_shape_ids.has(id)

func owns_color(id: StringName) -> bool:
	return owned_color_ids.has(id)

## Atomic purchase (brief section 46): verify catalog + not-owned + balance,
## then subtract/add/save in one call. Returns true on a genuine new
## purchase; false (Gold unchanged) if already owned, unknown id, or
## insufficient Gold — safe to call repeatedly (section 47).
func purchase_shape(id: StringName) -> bool:
	if not PlayerShapeCatalog.has_shape(id):
		return false
	if owns_shape(id):
		return false
	var shape := PlayerShapeCatalog.get_shape(id)
	if gold < shape.price_gold:
		return false
	gold -= shape.price_gold
	owned_shape_ids.append(id)
	save()
	return true

func purchase_color(id: StringName) -> bool:
	if not PlayerColorCatalog.has_color(id):
		return false
	if owns_color(id):
		return false
	var color := PlayerColorCatalog.get_color(id)
	if gold < color.price_gold:
		return false
	gold -= color.price_gold
	owned_color_ids.append(id)
	save()
	return true

func equip_shape(id: StringName) -> bool:
	if not owns_shape(id):
		return false
	equipped_shape_id = id
	save()
	return true

func equip_color(id: StringName) -> bool:
	if not owns_color(id):
		return false
	equipped_color_id = id
	save()
	return true

func grant_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	save()

## Returns the amount of Gold actually granted (0 if already claimed —
## first-clear reward can only ever be claimed once per level, section 84).
## Gold for first-clearing `level_id`, by the chapter it belongs to. An id the
## registry does not know (a lab or prototype level) falls back to Chapter 1's
## value rather than paying nothing, so dev levels stay harmless.
static func first_clear_reward_for(level_id: StringName) -> int:
	var chapter: int = CampaignRegistry200.chapter_number_for(level_id)
	if chapter <= 0:
		chapter = 1
	return FIRST_CLEAR_BASE + FIRST_CLEAR_PER_CHAPTER * chapter

func claim_first_clear_reward(level_id: StringName) -> int:
	if claimed_first_clear_reward_level_ids.has(level_id):
		return 0
	claimed_first_clear_reward_level_ids.append(level_id)
	var reward: int = first_clear_reward_for(level_id)
	gold += reward
	save()
	return reward

func claim_repeat_reward() -> int:
	if REPEAT_CLEAR_REWARD <= 0:
		return 0
	gold += REPEAT_CLEAR_REWARD
	save()
	return REPEAT_CLEAR_REWARD

func claim_no_death_bonus(level_id: StringName) -> int:
	if claimed_no_death_bonus_level_ids.has(level_id):
		return 0
	claimed_no_death_bonus_level_ids.append(level_id)
	gold += NO_DEATH_BEST_BONUS
	save()
	return NO_DEATH_BEST_BONUS

func claim_echo_bonus(level_id: StringName) -> int:
	if claimed_echo_bonus_level_ids.has(level_id):
		return 0
	claimed_echo_bonus_level_ids.append(level_id)
	gold += ECHO_BEST_BONUS
	save()
	return ECHO_BEST_BONUS

## Retroactive Gold (brief section 29): if a save already completed
## campaign levels before Gold existed, grant the first-clear reward for
## each ONCE, tracked by `retroactive_grant_applied` so relaunching the
## app never re-grants it.
func apply_retroactive_grant(completed_level_ids: Array) -> int:
	if retroactive_grant_applied:
		return 0
	var granted := 0
	for id in completed_level_ids:
		var sid: StringName = StringName(id) if id is String else id
		if not claimed_first_clear_reward_level_ids.has(sid):
			claimed_first_clear_reward_level_ids.append(sid)
			granted += first_clear_reward_for(sid)
	gold += granted
	retroactive_grant_applied = true
	save()
	return granted
