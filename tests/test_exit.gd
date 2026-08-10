extends RefCounted

func test_player_reached_fires_on_body_entered() -> bool:
	var exit_node := Exit.new()
	var fired := []
	exit_node.player_reached.connect(func() -> void: fired.append(true))
	exit_node._on_body_entered(null)
	var ok := fired.size() == 1
	exit_node.free()
	return ok
