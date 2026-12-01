extends Node2D

@onready var player: Player = $player
@onready var hud: HUD = $HUD

func _ready() -> void:
	var gm := _get_game_manager()
	if gm != null:
		var spawn_pos: Vector2 = gm.get_respawn_position(scene_file_path, player.global_position)
		player.global_position = spawn_pos
		player.last_safe_position = spawn_pos

	player.health_component.health_changed.connect(_on_player_health_changed)
	_on_player_health_changed(player.health_component.current_health, player.health_component.max_health)
	player.player_died.connect(_on_player_died)

func _get_game_manager() -> Node:
	if get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("GameManager")

func _on_player_health_changed(current: int, maximum: int) -> void:
	hud.update_health(current, maximum)
	var gm := _get_game_manager()
	if gm != null:
		gm.sync_player_health(current, maximum)

func _on_player_died() -> void:
	await get_tree().create_timer(1.0).timeout
	if is_inside_tree():
		get_tree().reload_current_scene()
