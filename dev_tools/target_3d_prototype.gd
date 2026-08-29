extends Node3D

## Phase-1 art-direction prototype root (see presentation3d/visual_world_3d.gd
## docstring). Builds camera/light/environment + the hand-placed board
## composition entirely in code, so the companion .tscn stays a one-node
## shell. Not a gameplay scene — dev-only, for visual comparison against
## the approved target image. Lighting/camera now delegate to the shared
## presentation3d/production/ rigs so the prototype and the real
## production renderer can't silently drift apart.

func _ready() -> void:
	StudioLighting3D.build(self)
	var cam := CameraRig3D.build(get_viewport().size, VisualWorld3D.INTERIOR)
	add_child(cam)
	CameraRig3D.place(cam)
	add_child(VisualWorld3D.build_prototype())
