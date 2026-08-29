class_name SoftShadow3D
extends RefCounted

## Art-directed contact/cast shadows.
##
## The real-time directional shadow is kept for architecture, where its
## crisp edge reads as a machined seam. It is the WRONG tool for the
## Player: the target's Player shadow is a wide, very soft, gently
## elongated pool with no visible edge, and this renderer's PCF filter
## cannot produce that — it dithers the penumbra into a visible stipple
## that no bias or cascade setting removes (there is no TAA here to
## average it away).
##
## So the Player's shadow is authored instead: a flat quad carrying a
## RADIAL GRADIENT TEXTURE, scaled into an ellipse and rotated to follow
## the key light's azimuth rather than the object's facing.
##
## The gradient is a TEXTURE rather than vertex colours because the
## vertex-colour path silently produced nothing: geometry and placement
## were provably correct (an opaque test material rendered exactly where
## expected, in the right place, at the right size) but every combination
## of TRANSPARENCY_ALPHA with vertex_color_use_as_albedo came out fully
## transparent. A gradient texture also gives a genuinely smooth falloff
## instead of one interpolated across a coarse triangle fan.

## Azimuth the key light travels toward, in the XZ plane. Must match
## StudioLighting3D's key rotation — shadows point along this.
const LIGHT_AZIMUTH := Vector2(-0.848, 0.530)

static var _gradient: GradientTexture2D
static var _glow: GradientTexture2D

## Radial gradient going the other way — used for the Exit's inner glow
## pool. Same mechanism as the shadow, opposite intent.
static func glow_texture() -> GradientTexture2D:
	if _glow != null:
		return _glow
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([
		Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 160
	tex.height = 160
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	_glow = tex
	return tex

## Flat radial pool of `colour`, brightest at its centre. Sits a hair
## above whatever it is pooling on.
static func pool(radius: float, colour: Color, y: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "GlowPool"
	var plane := PlaneMesh.new()
	plane.size = Vector2(radius * 2.0, radius * 2.0)
	mi.mesh = plane
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = glow_texture()
	mat.albedo_color = colour
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.position = Vector3(0, y, 0)
	return mi

static func _shadow_texture() -> GradientTexture2D:
	if _gradient != null:
		return _gradient
	var g := Gradient.new()
	# Soft shoulder: nearly flat through the core, then a long falloff, so
	# the pool has no perceptible edge.
	g.offsets = PackedFloat32Array([0.0, 0.30, 0.62, 1.0])
	g.colors = PackedColorArray([
		Color(0.22, 0.205, 0.180, 1.0),
		Color(0.23, 0.215, 0.190, 0.82),
		Color(0.27, 0.25, 0.22, 0.30),
		Color(0.28, 0.26, 0.23, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 192
	tex.height = 192
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	_gradient = tex
	return tex

## radius: half-width across the light direction.
## length: how far the pool reaches along the light direction.
## opacity: overall darkness multiplier.
static func blob(radius: float, length: float, opacity: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "SoftShadow"

	var plane := PlaneMesh.new()
	plane.size = Vector2(length * 2.0, radius * 2.0)
	mi.mesh = plane
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _shadow_texture()
	mat.albedo_color = Color(1, 1, 1, opacity)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat

	# Point the long axis along the light's travel direction, and nudge the
	# pool that way so it trails the object rather than sitting centred
	# beneath it.
	mi.rotation.y = -atan2(LIGHT_AZIMUTH.y, LIGHT_AZIMUTH.x)
	mi.position = Vector3(LIGHT_AZIMUTH.x, 0.0, LIGHT_AZIMUTH.y) * length * 0.34
	return mi
