extends SceneTree

var failures: int = 0

func _assert(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failures += 1

func _initialize() -> void:
	var WorldScene: PackedScene = load("res://scenes/rooms/world.tscn")
	_assert(WorldScene != null, "world.tscn should load")
	if failures > 0:
		quit(1)
		return

	var world := WorldScene.instantiate()
	root.add_child(world)
	await process_frame

	var player := world.get_node_or_null("player") as Player
	var hud := world.get_node_or_null("HUD") as HUD

	_assert(player != null, "world must contain player")
	_assert(hud != null, "world must contain HUD")
	if failures > 0:
		quit(1)
		return

	_assert(hud.get_filled_hearts_count() == 4, "HUD should initialize with 4 filled health pips")

	player.health_component.take_damage(1, Vector2.LEFT)
	_assert(hud.get_filled_hearts_count() == 3, "HUD should update immediately to 3 filled pips when player takes 1 damage")

	player.health_component._process(1.0)
	player.health_component.take_damage(2, Vector2.LEFT)
	_assert(hud.get_filled_hearts_count() == 1, "HUD should show 1 filled pip after losing 3 total HP")

	player.health_component.heal(1)
	_assert(hud.get_filled_hearts_count() == 2, "HUD should show 2 filled pips after healing 1 HP")

	if failures == 0:
		print("PASS: test_hud_and_world")
		quit(0)
	else:
		quit(1)
