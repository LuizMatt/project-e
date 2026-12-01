extends SceneTree

var failures: int = 0

func _assert(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failures += 1

func _initialize() -> void:
	var gm := root.get_node("GameManager")
	gm.reset_run()

	var rooms := [
		"res://scenes/rooms/room_01_entrance.tscn",
		"res://scenes/rooms/room_02_hall.tscn",
		"res://scenes/rooms/room_03_gauntlet.tscn",
		"res://scenes/rooms/room_04_boss.tscn",
	]

	for path in rooms:
		var packed: PackedScene = load(path)
		_assert(packed != null, "Room scene should load: " + path)
		if packed == null:
			continue
		var room := packed.instantiate()
		root.add_child(room)
		await process_frame

		_assert(room is BaseRoom, path + " must extend BaseRoom")
		_assert(room.get_node_or_null("TileMapLayer") != null, path + " must contain TileMapLayer")
		_assert(room.get_node_or_null("player") is Player, path + " must contain Player")
		_assert(room.get_node_or_null("HUD") is HUD, path + " must contain HUD")
		_assert(room.find_spawn_point("default") != null, path + " must have a 'default' SpawnPoint")

		# Validate all RoomTransition targets exist
		for child in room.get_children():
			var tr := child as RoomTransition
			if tr != null:
				_assert(ResourceLoader.exists(tr.target_scene_path), path + " transition target must exist: " + tr.target_scene_path)

		# Room-specific invariants
		if path.ends_with("room_02_hall.tscn"):
			_assert(room.get_node_or_null("Checkpoint1") is Checkpoint, "Room 2 must contain Checkpoint1")
		elif path.ends_with("room_03_gauntlet.tscn"):
			_assert(room.get_node_or_null("Checkpoint2") is Checkpoint, "Room 3 must contain Checkpoint2")
			_assert(room.get_node_or_null("HealthPickup1") is HealthPickup, "Room 3 must contain HealthPickup1")
		elif path.ends_with("room_04_boss.tscn"):
			_assert(room is BossRoom, "Room 4 must extend BossRoom")
			_assert(room.get_node_or_null("CastleBoss") is CastleBoss, "Room 4 must contain CastleBoss")
			_assert(room.get_node_or_null("ArenaGate") != null, "Room 4 must contain ArenaGate")
			_assert(room.get_node_or_null("BossTrigger") != null, "Room 4 must contain BossTrigger")

		room.queue_free()
		await process_frame

	gm.reset_run()

	if failures == 0:
		print("PASS: test_castle_rooms")
		quit(0)
	else:
		quit(1)
