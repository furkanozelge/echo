extends RefCounted

## PlayerEconomy persistence + transaction tests (brief sections 87/81-84).
## Same convention as test_personal_bests.gd: always leaves SAVE_PATH clean.

const TEST_LEVEL := &"test_economy_level"

func _clear_save() -> void:
	if FileAccess.file_exists(PlayerEconomy.SAVE_PATH):
		DirAccess.remove_absolute(PlayerEconomy.SAVE_PATH)

func _cheap_shape_id() -> StringName:
	# The CHEAPEST positively-priced shape, guaranteed affordable with
	# STARTER_GOLD -- picking merely "the first priced shape found" risked
	# landing on a premium 700+ Gold shortlist entry, which starter Gold
	# can't actually afford (that's a different, deliberately-separate test
	# case below).
	var cheapest: PlayerShapeDef = null
	for s in PlayerShapeCatalog.purchasable():
		if s.price_gold > 0 and (cheapest == null or s.price_gold < cheapest.price_gold):
			cheapest = s
	return cheapest.id if cheapest != null else &""

func test_fresh_save_grants_starter_gold_and_default_ownership() -> bool:
	_clear_save()
	var econ := PlayerEconomy.load_or_default()
	var ok := econ.gold == PlayerEconomy.STARTER_GOLD \
		and econ.owns_shape(PlayerShapeCatalog.DEFAULT_SHAPE_ID) \
		and econ.owns_shape(PlayerShapeCatalog.LEGACY_SHAPE_ID) \
		and econ.owns_color(PlayerColorCatalog.DEFAULT_COLOR_ID) \
		and econ.equipped_shape_id == PlayerShapeCatalog.DEFAULT_SHAPE_ID \
		and econ.equipped_color_id == PlayerColorCatalog.DEFAULT_COLOR_ID
	_clear_save()
	return ok

func test_purchase_success_subtracts_gold_and_grants_ownership() -> bool:
	_clear_save()
	var econ := PlayerEconomy.load_or_default()
	var shape_id := _cheap_shape_id()
	var price := PlayerShapeCatalog.get_shape(shape_id).price_gold
	var before := econ.gold
	var ok_purchase := econ.purchase_shape(shape_id)
	var ok := ok_purchase and econ.gold == before - price and econ.owns_shape(shape_id)
	_clear_save()
	return ok

func test_duplicate_purchase_does_not_subtract_gold_twice() -> bool:
	_clear_save()
	var econ := PlayerEconomy.load_or_default()
	var shape_id := _cheap_shape_id()
	econ.purchase_shape(shape_id)
	var gold_after_first := econ.gold
	var second_result := econ.purchase_shape(shape_id)
	var ok := not second_result and econ.gold == gold_after_first
	_clear_save()
	return ok

func test_insufficient_gold_rejects_purchase() -> bool:
	_clear_save()
	var econ := PlayerEconomy.load_or_default()
	econ.gold = 5
	var expensive_id: StringName = &""
	for s in PlayerShapeCatalog.purchasable():
		if s.price_gold > 5:
			expensive_id = s.id
			break
	var result := econ.purchase_shape(expensive_id)
	var ok := not result and econ.gold == 5 and not econ.owns_shape(expensive_id)
	_clear_save()
	return ok

func test_equip_requires_ownership() -> bool:
	_clear_save()
	var econ := PlayerEconomy.load_or_default()
	var shape_id := _cheap_shape_id()
	var rejected := not econ.equip_shape(shape_id) # not owned yet.
	econ.purchase_shape(shape_id)
	var accepted := econ.equip_shape(shape_id)
	var ok := rejected and accepted and econ.equipped_shape_id == shape_id
	_clear_save()
	return ok

func test_persistence_roundtrip_after_purchase_and_equip() -> bool:
	_clear_save()
	var econ := PlayerEconomy.load_or_default()
	var shape_id := _cheap_shape_id()
	econ.purchase_shape(shape_id)
	econ.equip_shape(shape_id)
	var gold_after := econ.gold

	var reloaded := PlayerEconomy.load_or_default()
	var ok := reloaded.gold == gold_after and reloaded.owns_shape(shape_id) \
		and reloaded.equipped_shape_id == shape_id
	_clear_save()
	return ok

func test_first_clear_reward_granted_exactly_once() -> bool:
	_clear_save()
	var econ := PlayerEconomy.load_or_default()
	var first := econ.claim_first_clear_reward(TEST_LEVEL)
	var second := econ.claim_first_clear_reward(TEST_LEVEL)
	var ok := first == PlayerEconomy.first_clear_reward_for(TEST_LEVEL) and second == 0
	_clear_save()
	return ok

func test_repeat_clear_uses_repeat_reward_config() -> bool:
	_clear_save()
	var econ := PlayerEconomy.load_or_default()
	var reward := econ.claim_repeat_reward()
	var ok := reward == PlayerEconomy.REPEAT_CLEAR_REWARD
	_clear_save()
	return ok

func test_retroactive_grant_applies_once() -> bool:
	_clear_save()
	var econ := PlayerEconomy.load_or_default()
	var before := econ.gold
	var granted := econ.apply_retroactive_grant([TEST_LEVEL, &"another_level"])
	var granted_again := econ.apply_retroactive_grant([TEST_LEVEL, &"another_level"])
	var expected: int = PlayerEconomy.first_clear_reward_for(TEST_LEVEL) \
		+ PlayerEconomy.first_clear_reward_for(&"another_level")
	var ok := granted == expected and granted_again == 0 \
		and econ.gold == before + granted
	_clear_save()
	return ok

func test_corrupt_save_falls_back_to_default_instead_of_crashing() -> bool:
	_clear_save()
	var file := FileAccess.open(PlayerEconomy.SAVE_PATH, FileAccess.WRITE)
	file.store_string("{ not valid json")
	file.close()

	var econ := PlayerEconomy.load_or_default()
	var ok := econ.gold == PlayerEconomy.STARTER_GOLD
	_clear_save()
	return ok

func test_invalid_equipped_ids_fall_back_safely() -> bool:
	_clear_save()
	var file := FileAccess.open(PlayerEconomy.SAVE_PATH, FileAccess.WRITE)
	var data := {
		"version": 1, "gold": 100,
		"owned_shape_ids": [String(PlayerShapeCatalog.DEFAULT_SHAPE_ID)],
		"owned_color_ids": [String(PlayerColorCatalog.DEFAULT_COLOR_ID)],
		"equipped_shape_id": "not_a_real_shape",
		"equipped_color_id": "not_a_real_color",
	}
	file.store_string(JSON.stringify(data))
	file.close()

	var econ := PlayerEconomy.load_or_default()
	var ok := econ.equipped_shape_id == PlayerShapeCatalog.DEFAULT_SHAPE_ID \
		and econ.equipped_color_id == PlayerColorCatalog.DEFAULT_COLOR_ID
	_clear_save()
	return ok
