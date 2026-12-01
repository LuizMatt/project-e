extends Node

signal checkpoint_updated(checkpoint_id: String, position: Vector2)

const DEFAULT_MAX_HEALTH: int = 4

var player_max_health: int = DEFAULT_MAX_HEALTH
var player_current_health: int = DEFAULT_MAX_HEALTH

var has_checkpoint: bool = false
var checkpoint_scene_path: String = ""
var checkpoint_position: Vector2 = Vector2.ZERO
var checkpoint_id: String = ""

func sync_player_health(current: int, maximum: int) -> void:
	player_max_health = maxi(maximum, 1)
	player_current_health = clampi(current, 0, player_max_health)

func register_checkpoint(scene_path: String, pos: Vector2, id: String = "") -> void:
	has_checkpoint = true
	checkpoint_scene_path = scene_path
	checkpoint_position = pos
	checkpoint_id = id
	checkpoint_updated.emit(id, pos)

func get_respawn_position(scene_path: String, default_pos: Vector2) -> Vector2:
	if has_checkpoint and (checkpoint_scene_path == scene_path or checkpoint_scene_path.is_empty()):
		return checkpoint_position
	return default_pos

func reset_run() -> void:
	player_max_health = DEFAULT_MAX_HEALTH
	player_current_health = DEFAULT_MAX_HEALTH
	has_checkpoint = false
	checkpoint_scene_path = ""
	checkpoint_position = Vector2.ZERO
	checkpoint_id = ""
