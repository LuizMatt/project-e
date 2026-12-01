extends SceneTree

var failures: int = 0

func _assert(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failures += 1

func _initialize() -> void:
	var gm := root.get_node_or_null("GameManager")
	_assert(gm != null, "GameManager autoload must be registered in project.godot")
	if failures > 0:
		quit(1)
		return

	gm.reset_run()
	_assert(gm.player_max_health == 4 and gm.player_current_health == 4, "Default player health should be 4/4")
	_assert(gm.has_checkpoint == false, "has_checkpoint should start false after reset_run")

	gm.sync_player_health(2, 4)
	_assert(gm.player_current_health == 2, "sync_player_health should store current health")

	var default_spawn := Vector2(64, 250)
	_assert(gm.get_respawn_position("res://scenes/rooms/world.tscn", default_spawn) == default_spawn, "Without checkpoint, respawn should return default_spawn")

	var emitted_ids: Array[String] = []
	gm.checkpoint_updated.connect(func(id: String, _pos: Vector2) -> void: emitted_ids.append(id))

	gm.register_checkpoint("res://scenes/rooms/world.tscn", Vector2(480, 250), "cp_1")
	_assert(gm.has_checkpoint == true, "register_checkpoint should set has_checkpoint = true")
	_assert(gm.checkpoint_id == "cp_1", "register_checkpoint should store checkpoint_id")
	_assert(emitted_ids.size() == 1 and emitted_ids[0] == "cp_1", "checkpoint_updated signal should emit with id")
	_assert(gm.get_respawn_position("res://scenes/rooms/world.tscn", default_spawn) == Vector2(480, 250), "Respawn in same scene should return checkpoint_position")
	_assert(gm.get_respawn_position("res://scenes/rooms/other.tscn", default_spawn) == default_spawn, "Respawn in different scene should fallback to default_spawn")

	gm.reset_run()
	_assert(gm.has_checkpoint == false and gm.player_current_health == 4, "reset_run should clear checkpoint and restore health")

	if failures == 0:
		print("PASS: test_game_manager")
		quit(0)
	else:
		quit(1)
