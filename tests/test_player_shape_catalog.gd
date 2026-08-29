extends RefCounted

## Player Customization Market: catalog integrity tests (brief section 85).

func test_catalog_has_at_least_22_purchasable_shapes() -> bool:
	return PlayerShapeCatalog.purchasable().size() >= 22

func test_shape_ids_are_unique() -> bool:
	var seen := {}
	for s in PlayerShapeCatalog.all():
		if seen.has(s.id):
			return false
		seen[s.id] = true
	return true

func test_shape_prices_are_non_negative() -> bool:
	for s in PlayerShapeCatalog.all():
		if s.price_gold < 0:
			return false
	return true

func test_exactly_one_default_shape() -> bool:
	var defaults := 0
	for s in PlayerShapeCatalog.purchasable():
		if s.unlocked_by_default:
			defaults += 1
	return defaults == 1

func test_default_shape_price_is_zero() -> bool:
	return PlayerShapeCatalog.get_shape(PlayerShapeCatalog.DEFAULT_SHAPE_ID).price_gold == 0

func test_legacy_shape_exists_and_is_free() -> bool:
	if not PlayerShapeCatalog.has_shape(PlayerShapeCatalog.LEGACY_SHAPE_ID):
		return false
	return PlayerShapeCatalog.get_shape(PlayerShapeCatalog.LEGACY_SHAPE_ID).price_gold == 0

func test_all_shape_builders_return_valid_mesh() -> bool:
	for s in PlayerShapeCatalog.all():
		var mesh: ArrayMesh = Player3D.mesh_for_shape(s.id)
		if mesh == null or mesh.get_surface_count() == 0:
			return false
	return true

## Normalized cosmetic envelope (section 10/95, updated for the V2 explicit-
## footprint model): no shape's own footprint points or display_scale
## should imply a wildly different visual envelope from the others -- a
## loose sanity bound, not exact equality (each shape is still visually
## distinct by design).
func test_normalized_envelope_bounds() -> bool:
	for s in PlayerShapeCatalog.purchasable():
		for p in s.footprint:
			if absf(p.x) > 0.34 or absf(p.y) > 0.34:
				return false
		if s.height > 0.65:
			return false
		if s.display_scale < 0.5 or s.display_scale > 1.6:
			return false
	return true

## V2 screen-space calibration tests (brief section 106).
func test_every_shape_has_valid_display_scale() -> bool:
	for s in PlayerShapeCatalog.all():
		if s.display_scale <= 0.0:
			return false
	return true

func test_display_scale_within_reasonable_range() -> bool:
	for s in PlayerShapeCatalog.purchasable():
		if s.display_scale < 0.9 or s.display_scale > 1.2:
			return false
	return true

func test_every_shape_footprint_has_at_least_three_points() -> bool:
	for s in PlayerShapeCatalog.purchasable():
		if s.footprint.size() < 3:
			return false
	return true

func test_unknown_shape_id_falls_back_safely() -> bool:
	var shape := PlayerShapeCatalog.get_shape(&"totally_not_a_real_shape_id")
	return shape != null and shape.id == PlayerShapeCatalog.DEFAULT_SHAPE_ID

## V3 (semantic silhouette differentiation, brief section 66): the crown
## and petal families now use genuinely CONCAVE footprints (real valley/
## waist notches), which the ear-clipping cap triangulation must handle
## without degenerating -- every triangle in the built mesh must have a
## non-trivial area, and the overall mesh bounds must stay sane.
func test_no_zero_area_triangles_in_any_shape_mesh() -> bool:
	for s in PlayerShapeCatalog.all():
		var mesh: ArrayMesh = Player3D.mesh_for_shape(s.id)
		for surface_i in mesh.get_surface_count():
			var arrays: Array = mesh.surface_get_arrays(surface_i)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var i := 0
			while i + 2 < verts.size():
				var a: Vector3 = verts[i]
				var b: Vector3 = verts[i + 1]
				var c: Vector3 = verts[i + 2]
				var area: float = (b - a).cross(c - a).length() * 0.5
				if area < 0.00001:
					return false
				i += 3
	return true

func test_concave_families_build_valid_bounded_mesh() -> bool:
	# Crown (real lobe/valley notch) and Petal (real waist notch) are the
	# two V3 families whose footprints are genuinely concave.
	var concave_ids: Array[StringName] = [&"soft_crown", &"rounded_crown",
		&"squat_crown_mark", &"petal_token"]
	for id in concave_ids:
		var mesh: ArrayMesh = Player3D.mesh_for_shape(id)
		if mesh == null or mesh.get_surface_count() == 0:
			return false
		var aabb: AABB = mesh.get_aabb()
		if aabb.size.x <= 0.0 or aabb.size.y <= 0.0 or aabb.size.z <= 0.0:
			return false
		if aabb.size.x > 1.0 or aabb.size.z > 1.0:
			return false # a broken cap can blow the bounds out wildly.
	return true

func test_echo_builds_successfully_for_every_shape() -> bool:
	var color := PlayerColorCatalog.get_color(PlayerColorCatalog.DEFAULT_COLOR_ID)
	for s in PlayerShapeCatalog.all():
		var echo := Echo3D.build(s.id, color)
		var body: MeshInstance3D = echo.get_node("Body")
		var ok: bool = body.mesh is ArrayMesh and body.mesh.get_surface_count() > 0
		echo.free()
		if not ok:
			return false
	return true
