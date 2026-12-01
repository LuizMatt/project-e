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

	var gm := root.get_node("GameManager")
	gm.reset_run()

	var world := WorldScene.instantiate()
	root.add_child(world)
	await process_frame

	var player := world.get_node_or_null("player") as Player
	var hud := world.get_node_or_null("HUD") as HUD

	_assert(player != null, "world must contain player")
	_assert(hud != null, "world must contain HUD")
	_assert(world.get_node_or_null("patrol_enemy") != null, "world must contain patrol_enemy")
	_assert(world.get_node_or_null("ranged_enemy") != null, "world must contain ranged_enemy")
	_assert(world.get_node_or_null("flying_enemy") != null, "world must contain flying_enemy")
	_assert(world.get_node_or_null("spikes") != null, "world must contain spikes")
	_assert(world.get_node_or_null("health_pickup") != null, "world must contain health_pickup")
	_assert(world.get_node_or_null("checkpoint") != null, "world must contain checkpoint")

	if failures > 0:
		quit(1)
		return

	_assert(hud.get_filled_hearts_count() == 4, "HUD should initialize with 4 filled health pips")

	player.health_component.take_damage(1, Vector2.LEFT)
	_assert(hud.get_filled_hearts_count() == 3, "HUD should update immediately to 3 filled pips")
	_assert(gm.player_current_health == 3, "GameManager should sync player health to 3")

	player.health_component._process(1.0)
	player.health_component.take_damage(2, Vector2.LEFT)
	_assert(hud.get_filled_hearts_count() == 1, "HUD should show 1 filled pip after losing 3 total HP")

	player.health_component.heal(1)
	_assert(hud.get_filled_hearts_count() == 2, "HUD should show 2 filled pips after healing 1 HP")

	# Verificar respawn no checkpoint em uma nova instância de world
	gm.register_checkpoint(world.scene_file_path, Vector2(460, 250), "cp_1")
	world.queue_free()
	await process_frame

	var world2 := WorldScene.instantiate()
	root.add_child(world2)
	await process_frame
	var player2 := world2.get_node("player") as Player
	_assert(player2.global_position.is_equal_approx(Vector2(460, 250)), "Player should spawn at saved checkpoint position")

	gm.reset_run()

	if failures == 0:
		print("PASS: test_hud_and_world")
		quit(0)
	else:
		quit(1)
