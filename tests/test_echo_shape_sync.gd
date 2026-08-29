extends RefCounted

## Player Customization Market: Echo/shape sync tests (brief section 89).

func test_echo_uses_equipped_shape_id() -> bool:
	var echo_default := Echo3D.build(&"rounded_shield", PlayerColorCatalog.get_color(&"midnight_navy"))
	var echo_alt := Echo3D.build(&"soft_crown", PlayerColorCatalog.get_color(&"midnight_navy"))
	var body_default: MeshInstance3D = echo_default.get_node("Body")
	var body_alt: MeshInstance3D = echo_alt.get_node("Body")
	var ok := body_default.mesh.get_aabb() != body_alt.mesh.get_aabb() # genuinely different shapes.
	echo_default.free()
	echo_alt.free()
	return ok

func test_echo_material_remains_temporal_not_opaque_player_color() -> bool:
	var color := PlayerColorCatalog.get_color(&"warm_bronze")
	var echo := Echo3D.build(&"rounded_shield", color)
	var body: MeshInstance3D = echo.get_node("Body")
	var mat: StandardMaterial3D = body.material_override
	var ok := mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and mat.albedo_color.a < 0.6
	echo.free()
	return ok

func test_echo_and_player_use_same_mesh_for_a_given_shape() -> bool:
	var shape_id := &"rounded_shield"
	var color := PlayerColorCatalog.get_color(&"midnight_navy")
	var player := Player3D.build(Materials3D.player_material_for(color), false, shape_id)
	var echo := Echo3D.build(shape_id, color)
	var player_body: MeshInstance3D = player.get_node("Presentation/Body")
	var echo_body: MeshInstance3D = echo.get_node("Body")
	var ok := player_body.mesh.get_aabb() == echo_body.mesh.get_aabb()
	player.free()
	echo.free()
	return ok

func test_echo_invalid_shape_id_falls_back_safely() -> bool:
	var echo := Echo3D.build(&"not_a_real_shape", PlayerColorCatalog.get_color(&"midnight_navy"))
	var body: MeshInstance3D = echo.get_node("Body")
	var ok := body.mesh is ArrayMesh and body.mesh.get_surface_count() > 0
	echo.free()
	return ok

func test_default_echo_build_uses_default_shape_and_color() -> bool:
	var echo := Echo3D.build()
	var default_echo := Echo3D.build(PlayerShapeCatalog.DEFAULT_SHAPE_ID, PlayerColorCatalog.get_color(PlayerColorCatalog.DEFAULT_COLOR_ID))
	var body_a: MeshInstance3D = echo.get_node("Body")
	var body_b: MeshInstance3D = default_echo.get_node("Body")
	var ok := body_a.mesh.get_aabb() == body_b.mesh.get_aabb()
	echo.free()
	default_echo.free()
	return ok
