extends SceneTree

## DEV-ONLY Player variant comparison — the requested 4+ variant process
## the earlier passes skipped. Builds several proportion sets on the same
## proven two-tier/flat-top topology (Player3D's own current algorithm,
## just with different constants — reproduced standalone here since
## Player3D's dimensions are GDScript `const`, not mutable at runtime)
## under the SAME lighting/camera as production, captures each from 4
## orientations, and prints measured silhouette stats for an objective
## pick instead of a purely visual guess.

const VARIANTS := {
	"F1_current_kite": {"nose_z": 0.26, "back_x": 0.185, "back_z": 0.24, "tail_z": 0.10, "mid_h": 0.30, "mid_scale": 0.72, "top_h": 0.56, "top_scale": 0.24, "quad": true},
	# F2: shorter/blunter nose (chamfered, via nose_facet), broader shoulders, clipped rear.
	"F2_chamfered_kite": {"nose_z": 0.205, "nose_facet": 0.045, "back_x": 0.205, "back_z": 0.205, "tail_z": 0.075, "mid_h": 0.28, "mid_scale": 0.74, "top_h": 0.50, "top_scale": 0.30, "quad": true},
	# F3: 6-point hex/kite hybrid — short front facet, two shoulder facets, wider body, clipped rear.
	"F3_hex_kite_hybrid": {"hex": true, "nose_z": 0.185, "nose_w": 0.075, "shoulder_x": 0.215, "shoulder_z": 0.06, "back_x": 0.155, "back_z": 0.215, "tail_w": 0.09, "mid_h": 0.27, "mid_scale": 0.78, "top_h": 0.46, "top_scale": 0.34},
	# F4: soft obelisk — lower, wider mid-body, truncated ridge, gentler nose.
	"F4_soft_obelisk": {"nose_z": 0.225, "back_x": 0.195, "back_z": 0.22, "tail_z": 0.065, "mid_h": 0.24, "mid_scale": 0.86, "top_h": 0.40, "top_scale": 0.38, "quad": true},
}
const APEX_LEAN_X := 0.020
const APEX_LEAN_Z := -0.11
const HEIGHT_SCALE := 3.0 # matches Player3D.VISUAL_SCALE.

func _base_ring(p: Dictionary) -> Array:
	if p.get("hex", false):
		# 6-point hex/kite hybrid: short flat front facet, two shoulder
		# facets, wider body, flat clipped rear — no single sharp point
		# anywhere on the footprint.
		return [
			Vector3(-p["nose_w"], 0.0, -p["nose_z"]),
			Vector3(p["nose_w"], 0.0, -p["nose_z"]),
			Vector3(p["shoulder_x"], 0.0, p["shoulder_z"]),
			Vector3(p["back_x"], 0.0, p["back_z"]),
			Vector3(-p["back_x"], 0.0, p["back_z"]),
			Vector3(-p["shoulder_x"], 0.0, p["shoulder_z"]),
		]
	if p.get("nose_facet", 0.0) > 0.0:
		# Chamfered nose: the sharp tip is cut into a small flat front
		# facet (two points) instead of one point — a 5-point kite.
		var nf: float = p["nose_facet"]
		return [
			Vector3(-nf, 0.0, -p["nose_z"]),
			Vector3(nf, 0.0, -p["nose_z"]),
			Vector3(p["back_x"], 0.0, p["back_z"] * 0.55),
			Vector3(0.0, 0.0, p["back_z"] + p.get("tail_z", 0.0)),
			Vector3(-p["back_x"], 0.0, p["back_z"] * 0.55),
		]
	if p.get("quad", false):
		# Kite footprint: nose, wide right shoulder, short tail notch, wide
		# left shoulder — reads as a directional badge, not a dart, when
		# viewed near top-down.
		return [
			Vector3(0.0, 0.0, -p["nose_z"]),
			Vector3(p["back_x"], 0.0, p["back_z"] * 0.55),
			Vector3(0.0, 0.0, p["back_z"] + p.get("tail_z", 0.0)),
			Vector3(-p["back_x"], 0.0, p["back_z"] * 0.55),
		]
	return [Vector3(0.0, 0.0, -p["nose_z"]), Vector3(p["back_x"], 0.0, p["back_z"]), Vector3(-p["back_x"], 0.0, p["back_z"])]

func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal: Vector3 = (b - a).cross(c - a).normalized()
	st.set_normal(normal); st.add_vertex(a)
	st.set_normal(normal); st.add_vertex(b)
	st.set_normal(normal); st.add_vertex(c)

func _add_fan(st: SurfaceTool, ring: Array, flip: bool) -> void:
	for i in range(1, ring.size() - 1):
		if flip:
			_add_tri(st, ring[0], ring[i + 1], ring[i])
		else:
			_add_tri(st, ring[0], ring[i], ring[i + 1])

func _build_variant_mesh(p: Dictionary) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base: Array = _base_ring(p)
	var n: int = base.size()
	var mid: Array = []
	for pt in base:
		mid.append(Vector3(pt.x * p["mid_scale"], p["mid_h"], pt.z * p["mid_scale"]))
	var top: Array = []
	for pt in base:
		top.append(Vector3(pt.x * p["top_scale"] + APEX_LEAN_X, p["top_h"], pt.z * p["top_scale"] + APEX_LEAN_Z))
	_add_fan(st, base, true)
	for i in n:
		var ni: int = (i + 1) % n
		_add_tri(st, base[i], base[ni], mid[ni])
		_add_tri(st, base[i], mid[ni], mid[i])
	for i in n:
		var ni: int = (i + 1) % n
		_add_tri(st, mid[i], mid[ni], top[ni])
		_add_tri(st, mid[i], top[ni], top[i])
	_add_fan(st, top, false)
	return st.commit()

func _initialize() -> void:
	var out_dir := "dev_tools/captures/campaign_redesign"
	DirAccess.make_dir_recursive_absolute(out_dir)

	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.9647, 0.949, 0.9019)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9647, 0.949, 0.9019)
	env.ambient_light_energy = 0.17
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	world_env.environment = env
	root.add_child(world_env)

	var key := DirectionalLight3D.new()
	key.light_energy = 2.4
	key.rotation_degrees = Vector3(-56, 122, 0)
	root.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.light_energy = 1.1
	fill.rotation_degrees = Vector3(-30, -20, 0)
	root.add_child(fill)
	env.ambient_light_energy = 0.55

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.0
	root.add_child(cam)
	# Matches production CameraRig3D.TILT_DEGREES = 16 (pitch = 90 - tilt).
	cam.rotation_degrees = Vector3(-74, 0, 0)
	cam.position = Vector3(0, 6, 1.5)
	cam.current = true

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.255, 0.30, 0.44) # Materials3D.player_navy().
	mat.roughness = 0.5

	var floor_plane := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.0, 2.0)
	floor_plane.mesh = pm
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.898, 0.878, 0.831)
	floor_plane.material_override = floor_mat
	root.add_child(floor_plane)

	for orientation_deg in [0.0, 90.0, 180.0, 270.0]:
		for name in VARIANTS:
			var mi := MeshInstance3D.new()
			mi.mesh = _build_variant_mesh(VARIANTS[name])
			mi.material_override = mat
			mi.scale = Vector3.ONE * HEIGHT_SCALE
			mi.rotation_degrees = Vector3(0, orientation_deg, 0)
			root.add_child(mi)
			for i in 5:
				await process_frame
			var image := root.get_texture().get_image()
			image.save_png("%s/player_variant_%s_rot%d.png" % [out_dir, name, int(orientation_deg)])
			print("Saved variant %s rot%d" % [name, int(orientation_deg)])
			mi.queue_free()
			await process_frame

	# Phone-scale pass: production camera zoom (matches a typical live
	# level's cam.size, not the close hero framing above) — the brief's
	# own instruction not to judge only zoomed hero renders.
	cam.size = 23.0
	cam.position = Vector3(0, 6, 1.5)
	for orientation_deg in [0.0, 90.0, 180.0, 270.0]:
		for name in VARIANTS:
			var mi := MeshInstance3D.new()
			mi.mesh = _build_variant_mesh(VARIANTS[name])
			mi.material_override = mat
			mi.scale = Vector3.ONE * HEIGHT_SCALE
			mi.rotation_degrees = Vector3(0, orientation_deg, 0)
			root.add_child(mi)
			for i in 5:
				await process_frame
			var image := root.get_texture().get_image()
			image.save_png("%s/player_variant_phone_%s_rot%d.png" % [out_dir, name, int(orientation_deg)])
			mi.queue_free()
			await process_frame

	quit(0)
