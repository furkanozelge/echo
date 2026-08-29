extends RefCounted

## Player Customization Market: color catalog tests (brief section 86).

func test_color_ids_are_unique() -> bool:
	var seen := {}
	for c in PlayerColorCatalog.all():
		if seen.has(c.id):
			return false
		seen[c.id] = true
	return true

func test_default_navy_exists_and_is_free() -> bool:
	if not PlayerColorCatalog.has_color(PlayerColorCatalog.DEFAULT_COLOR_ID):
		return false
	return PlayerColorCatalog.get_color(PlayerColorCatalog.DEFAULT_COLOR_ID).price_gold == 0

func test_every_color_creates_a_valid_material() -> bool:
	for c in PlayerColorCatalog.all():
		var mat := Materials3D.player_material_for(c)
		if mat == null:
			return false
	return true

## Section 21 — reserved gameplay colors: no cosmetic color's base tone may
## sit close enough to Palette.HAZARD or Palette.EXIT_MINT to be confused
## with a danger/success state signal.
func test_no_color_collides_with_reserved_gameplay_semantics() -> bool:
	for c in PlayerColorCatalog.all():
		if _color_distance(c.base_color, Palette.HAZARD) < 0.35:
			return false
		if _color_distance(c.base_color, Palette.EXIT_MINT) < 0.35:
			return false
	return true

func _color_distance(a: Color, b: Color) -> float:
	return Vector3(a.r, a.g, a.b).distance_to(Vector3(b.r, b.g, b.b))

func test_unknown_color_id_falls_back_safely() -> bool:
	var color := PlayerColorCatalog.get_color(&"not_a_real_color_id")
	return color != null and color.id == PlayerColorCatalog.DEFAULT_COLOR_ID
