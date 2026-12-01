class_name BaseRoom
extends Node2D

@onready var player: Player = $player
@onready var hud: HUD = $HUD
@onready var tile_map_layer: TileMapLayer = get_node_or_null("TileMapLayer") as TileMapLayer
@onready var camera_bounds_rect: ReferenceRect = get_node_or_null("CameraBounds") as ReferenceRect

var _handling_death: bool = false

func _ready() -> void:
	_setup_player_spawn_and_health()
	_sync_existing_checkpoints()
	_apply_room_camera_limits()

	player.health_component.health_changed.connect(_on_player_health_changed)
	_on_player_health_changed(player.health_component.current_health, player.health_component.max_health)
	player.player_died.connect(_on_player_died)
	_on_room_ready()

func _on_room_ready() -> void:
	pass

func _unhandled_input(event: InputEvent) -> void:
	var gm := _get_game_manager()
	if gm == null or not gm.has_victory:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		gm.restart_castle_run()

func _get_game_manager() -> Node:
	if get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("GameManager")

func _setup_player_spawn_and_health() -> void:
	var gm := _get_game_manager()
	var spawn_pos: Vector2 = player.global_position
	var spawn_facing: float = player.facing_dir

	if gm != null:
		var pending_id: String = gm.consume_pending_spawn_id()
		var respawning: bool = gm.consume_respawn_flag()

		if not pending_id.is_empty():
			var marker := find_spawn_point(pending_id)
			if marker != null:
				spawn_pos = marker.global_position
				spawn_facing = marker.facing_dir
		elif respawning and gm.has_checkpoint and (gm.checkpoint_scene_path == scene_file_path or gm.checkpoint_scene_path.is_empty()):
			spawn_pos = gm.checkpoint_position
		else:
			var default_marker := find_spawn_point("default")
			if default_marker != null:
				spawn_pos = default_marker.global_position
				spawn_facing = default_marker.facing_dir

		if gm.player_current_health > 0:
			player.health_component.set_health(gm.player_current_health)

	player.global_position = spawn_pos
	player.set_safe_position(spawn_pos)
	player.set_facing_direction(spawn_facing)

func find_spawn_point(target_id: String) -> SpawnPoint:
	for node in _collect_descendants(self):
		var sp := node as SpawnPoint
		if sp != null and sp.spawn_id == target_id:
			return sp
	return null

func _sync_existing_checkpoints() -> void:
	var gm := _get_game_manager()
	if gm == null or not gm.has_checkpoint:
		return
	for node in _collect_descendants(self):
		var cp := node as Checkpoint
		if cp != null and cp.checkpoint_id == gm.checkpoint_id:
			cp.set_already_activated()

func _apply_room_camera_limits() -> void:
	var bounds := compute_camera_bounds()
	if bounds.size.x > 0 and bounds.size.y > 0:
		player.apply_camera_limits(bounds)

func compute_camera_bounds() -> Rect2i:
	if camera_bounds_rect != null:
		var pos := Vector2i(roundi(camera_bounds_rect.global_position.x), roundi(camera_bounds_rect.global_position.y))
		var sz := Vector2i(roundi(camera_bounds_rect.size.x), roundi(camera_bounds_rect.size.y))
		return Rect2i(pos, sz)

	if tile_map_layer != null and tile_map_layer.tile_set != null:
		var used: Rect2i = tile_map_layer.get_used_rect()
		if used.size.x > 0 and used.size.y > 0:
			var tile_sz: Vector2i = tile_map_layer.tile_set.tile_size
			var origin := Vector2i(roundi(tile_map_layer.global_position.x), roundi(tile_map_layer.global_position.y))
			return Rect2i(
				origin + used.position * tile_sz,
				used.size * tile_sz
			)

	return Rect2i(0, 0, 640, 360)

func _on_player_health_changed(current: int, maximum: int) -> void:
	hud.update_health(current, maximum)
	var gm := _get_game_manager()
	if gm != null:
		gm.sync_player_health(current, maximum)

func _on_player_died() -> void:
	if _handling_death:
		return
	_handling_death = true
	await get_tree().create_timer(0.8).timeout
	if not is_inside_tree():
		return
	var gm := _get_game_manager()
	if gm != null:
		gm.respawn_at_checkpoint(scene_file_path)
	else:
		get_tree().reload_current_scene()

func _collect_descendants(root_node: Node) -> Array[Node]:
	var result: Array[Node] = []
	for child in root_node.get_children():
		result.append(child)
		result.append_array(_collect_descendants(child))
	return result
