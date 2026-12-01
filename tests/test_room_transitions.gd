extends SceneTree

var failures: int = 0

func _assert(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failures += 1

func _initialize() -> void:
	await process_frame
	var gm := root.get_node_or_null("GameManager")
	_assert(gm != null, "GameManager must exist")
	if failures > 0:
		quit(1)
		return

	gm.reset_run()
	gm.fade_duration = 0.0

	# 1. Load Room 1 via change_room
	await gm.change_room("res://scenes/rooms/room_01_entrance.tscn", "default")
	await process_frame

	var r1 := current_scene as BaseRoom
	_assert(r1 != null, "Room 1 should be loaded as current_scene (BaseRoom)")
	_assert(r1.player.controls_locked == false, "Player controls should be unlocked after transition finishes")
	_assert(r1.player.camera.limit_left == 0 and r1.player.camera.limit_right == 1280, "Room 1 camera X limits should match 0..1280")
	_assert(r1.player.camera.limit_top == 0 and r1.player.camera.limit_bottom == 360, "Room 1 camera Y limits should match 0..360")

	# 2. Take 1 damage and transition to Room 2 at spawn "from_room_01"
	r1.player.health_component.take_damage(1, Vector2.LEFT)
	_assert(gm.player_current_health == 3, "GameManager should track 3 HP before transition")

	await gm.change_room("res://scenes/rooms/room_02_hall.tscn", "from_room_01")
	await process_frame

	var r2 := current_scene as BaseRoom
	_assert(r2 != null and r2.name == "room_02_hall", "Room 2 should be loaded as current_scene")
	_assert(r2.player.health_component.current_health == 3, "Player HP (3) must persist across room transitions")
	_assert(r2.hud.get_filled_hearts_count() == 3, "HUD must display persisted 3 HP in Room 2")
	var sp_r2 := r2.find_spawn_point("from_room_01")
	_assert(sp_r2 != null and r2.player.global_position.is_equal_approx(sp_r2.global_position), "Player must spawn at SpawnPoint 'from_room_01'")
	_assert(r2.player.camera.limit_bottom == 720 and r2.player.camera.limit_right == 960, "Room 2 camera limits should match 960x720")

	# 3. Register Checkpoint 1 in Room 2, move to Room 3, then respawn_at_checkpoint
	var cp_pos := Vector2(520, 208)
	gm.register_checkpoint("res://scenes/rooms/room_02_hall.tscn", cp_pos, "cp_room_02")

	await gm.change_room("res://scenes/rooms/room_03_gauntlet.tscn", "from_room_02")
	await process_frame
	var r3 := current_scene as BaseRoom
	_assert(r3 != null and r3.name == "room_03_gauntlet", "Room 3 should be loaded")
	_assert(r3.player.health_component.current_health == 3, "Player HP should still be 3 in Room 3")

	# Simulate respawn from Room 3 back to Room 2 Checkpoint 1
	await gm.respawn_at_checkpoint("res://scenes/rooms/room_03_gauntlet.tscn")
	await process_frame
	var respawned_room := current_scene as BaseRoom
	_assert(respawned_room != null and respawned_room.name == "room_02_hall", "Respawn should return player to Room 2 where checkpoint was saved")
	_assert(respawned_room.player.global_position.distance_to(cp_pos) <= 4.0, "Respawned player should be at checkpoint_position")
	_assert(respawned_room.player.health_component.current_health == 4, "Respawned player should have full HP restored")
	var cp_node := respawned_room.get_node_or_null("Checkpoint1") as Checkpoint
	_assert(cp_node != null and cp_node.is_activated == true, "Saved checkpoint should visually remain activated on return")

	gm.fade_duration = 0.2
	gm.reset_run()

	if failures == 0:
		print("PASS: test_room_transitions")
		quit(0)
	else:
		quit(1)
