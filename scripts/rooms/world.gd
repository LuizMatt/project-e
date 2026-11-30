extends Node2D

@onready var player: Player = $player
@onready var hud: HUD = $HUD

func _ready() -> void:
	player.health_component.health_changed.connect(hud.update_health)
	hud.update_health(player.health_component.current_health, player.health_component.max_health)
	player.player_died.connect(_on_player_died)

func _on_player_died() -> void:
	await get_tree().create_timer(1.0).timeout
	if is_inside_tree():
		get_tree().reload_current_scene()
