class_name PlayerColorCatalog
extends RefCounted

## Curated Player color catalog. Deliberately NOT a free RGB picker (brief
## section 20). Every color is a muted/desaturated tone kept clearly off
## Palette.HAZARD (#D1524A, danger) and Palette.EXIT_MINT (#9DC4B1,
## temporal/success) so a cosmetic skin can never be mistaken for a
## gameplay-state color — see section 21.

const DEFAULT_COLOR_ID: StringName = &"midnight_navy"

static var _catalog: Dictionary = {}
static var _order: Array[StringName] = []

static func _c(p: Dictionary) -> PlayerColorDef:
	return PlayerColorDef.new(p)

static func _build_catalog() -> void:
	if not _order.is_empty():
		return
	var entries: Array[PlayerColorDef] = [
		_c({"id": &"midnight_navy", "display_name": "Midnight Navy", "base_color": Color(0.137, 0.161, 0.259), "accent_color": Color(0.26, 0.29, 0.40), "price_gold": 0, "unlocked_by_default": true, "sort_order": 0}),
		_c({"id": &"slate_blue", "display_name": "Slate Blue", "base_color": Color(0.243, 0.294, 0.404), "accent_color": Color(0.40, 0.45, 0.56), "price_gold": 120, "unlocked_by_default": false, "sort_order": 1}),
		_c({"id": &"cobalt", "display_name": "Cobalt", "base_color": Color(0.157, 0.243, 0.443), "accent_color": Color(0.30, 0.42, 0.63), "price_gold": 160, "unlocked_by_default": false, "sort_order": 2}),
		_c({"id": &"deep_teal", "display_name": "Deep Teal", "base_color": Color(0.129, 0.278, 0.278), "accent_color": Color(0.24, 0.44, 0.43), "price_gold": 160, "unlocked_by_default": false, "sort_order": 3}),
		_c({"id": &"forest", "display_name": "Forest", "base_color": Color(0.157, 0.267, 0.184), "accent_color": Color(0.28, 0.42, 0.30), "price_gold": 180, "unlocked_by_default": false, "sort_order": 4}),
		_c({"id": &"olive_graphite", "display_name": "Olive Graphite", "base_color": Color(0.243, 0.243, 0.196), "accent_color": Color(0.40, 0.40, 0.32), "price_gold": 180, "unlocked_by_default": false, "sort_order": 5}),
		_c({"id": &"aubergine", "display_name": "Aubergine", "base_color": Color(0.271, 0.169, 0.243), "accent_color": Color(0.42, 0.30, 0.40), "price_gold": 220, "unlocked_by_default": false, "sort_order": 6}),
		_c({"id": &"deep_plum", "display_name": "Deep Plum", "base_color": Color(0.302, 0.161, 0.235), "accent_color": Color(0.46, 0.28, 0.38), "price_gold": 220, "unlocked_by_default": false, "sort_order": 7}),
		_c({"id": &"burgundy", "display_name": "Burgundy", "base_color": Color(0.325, 0.145, 0.169), "accent_color": Color(0.50, 0.26, 0.28), "price_gold": 240, "unlocked_by_default": false, "sort_order": 8}),
		_c({"id": &"warm_bronze", "display_name": "Warm Bronze", "base_color": Color(0.443, 0.322, 0.180), "accent_color": Color(0.63, 0.49, 0.30), "price_gold": 250, "unlocked_by_default": false, "sort_order": 9}),
		_c({"id": &"graphite", "display_name": "Graphite", "base_color": Color(0.196, 0.204, 0.212), "accent_color": Color(0.35, 0.36, 0.37), "price_gold": 120, "unlocked_by_default": false, "sort_order": 10}),
		_c({"id": &"soft_charcoal", "display_name": "Soft Charcoal", "base_color": Color(0.157, 0.165, 0.176), "accent_color": Color(0.30, 0.31, 0.33), "price_gold": 120, "unlocked_by_default": false, "sort_order": 11}),
		_c({"id": &"petrol_blue", "display_name": "Petrol Blue", "base_color": Color(0.114, 0.235, 0.267), "accent_color": Color(0.22, 0.40, 0.44), "price_gold": 220, "unlocked_by_default": false, "sort_order": 12}),
		_c({"id": &"deep_moss", "display_name": "Deep Moss", "base_color": Color(0.196, 0.235, 0.145), "accent_color": Color(0.34, 0.39, 0.26), "price_gold": 220, "unlocked_by_default": false, "sort_order": 13}),
		_c({"id": &"cocoa", "display_name": "Cocoa", "base_color": Color(0.271, 0.196, 0.157), "accent_color": Color(0.44, 0.34, 0.27), "price_gold": 220, "unlocked_by_default": false, "sort_order": 14}),
		_c({"id": &"steel", "display_name": "Steel", "base_color": Color(0.278, 0.310, 0.337), "accent_color": Color(0.44, 0.48, 0.51), "price_gold": 200, "unlocked_by_default": false, "sort_order": 15}),
	]
	for e in entries:
		_catalog[e.id] = e
		_order.append(e.id)

static func all() -> Array[PlayerColorDef]:
	_build_catalog()
	var result: Array[PlayerColorDef] = []
	for id in _order:
		result.append(_catalog[id])
	return result

static func get_color(id: StringName) -> PlayerColorDef:
	_build_catalog()
	return _catalog.get(id, _catalog.get(DEFAULT_COLOR_ID))

static func has_color(id: StringName) -> bool:
	_build_catalog()
	return _catalog.has(id)
