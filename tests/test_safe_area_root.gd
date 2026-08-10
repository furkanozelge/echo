extends RefCounted

## Real bug found during the visual pass: on this desktop test environment,
## DisplayServer.get_display_safe_area() returns a rect entirely outside
## the actual window (e.g. window 1080x1920, reported safe area starting
## at y=1468 with height 2162) — applying that literally pushed the whole
## HUD ~1468px down, off the visible canvas. These test the pure
## offset-computation function directly against both the real observed
## bogus value and legitimate safe-area cases, without needing an actual
## display.

func test_bogus_out_of_window_safe_area_falls_back_to_zero_offsets() -> bool:
	# The exact bogus value observed: window 1080x1920, safe area
	# starting past the window's own bottom edge.
	var window_size := Vector2i(1080, 1920)
	var safe := Rect2i(0, 1468, 3600, 2162)
	var offsets := SafeAreaRoot.compute_safe_area_offsets(window_size, safe)
	return offsets == [0, 0, 0, 0]

func test_zero_size_safe_area_falls_back_to_zero_offsets() -> bool:
	var offsets := SafeAreaRoot.compute_safe_area_offsets(Vector2i(1080, 1920), Rect2i(0, 0, 0, 0))
	return offsets == [0, 0, 0, 0]

func test_negative_position_safe_area_falls_back_to_zero_offsets() -> bool:
	var offsets := SafeAreaRoot.compute_safe_area_offsets(Vector2i(1080, 1920), Rect2i(-10, 0, 1080, 1920))
	return offsets == [0, 0, 0, 0]

## A genuine, plausible safe area (e.g. a notch eating into the top and a
## home-indicator strip eating into the bottom) must still be applied
## correctly — the fallback must not swallow real, valid insets.
func test_plausible_safe_area_is_applied_correctly() -> bool:
	var window_size := Vector2i(1080, 1920)
	var safe := Rect2i(0, 90, 1080, 1750) # 90px top inset, 80px bottom inset.
	var offsets := SafeAreaRoot.compute_safe_area_offsets(window_size, safe)
	return offsets == [0, 90, 0, -80]

func test_full_window_safe_area_means_no_insets() -> bool:
	var window_size := Vector2i(1080, 1920)
	var offsets := SafeAreaRoot.compute_safe_area_offsets(window_size, Rect2i(0, 0, 1080, 1920))
	return offsets == [0, 0, 0, 0]
