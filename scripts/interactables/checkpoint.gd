class_name Checkpoint
extends Area2D

signal activated(checkpoint_id: String)

@export var checkpoint_id: String = "cp_1"
@export var inactive_color: Color = Color(0.45, 0.5, 0.65, 1.0)
@export var active_color: Color = Color(0.25, 0.85, 1.0, 1.0)

var is_activated: bool = false

@onready var visual: Polygon2D = $Visual

func _ready() -> void:
	visual.color = inactive_color
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	var player := body as Player
	if player == null:
		return
	if player.health_component.current_health <= 0:
		return

	var scene_path := ""
	if get_tree().current_scene != null:
		scene_path = get_tree().current_scene.scene_file_path

	var gm := get_tree().root.get_node_or_null("GameManager")
	if gm != null:
		gm.register_checkpoint(scene_path, global_position, checkpoint_id)
	player.health_component.heal(player.health_component.max_health)

	if not is_activated:
		is_activated = true
		visual.color = active_color
		var tween := create_tween()
		tween.tween_property(visual, "scale", Vector2(1.25, 1.25), 0.12)
		tween.tween_property(visual, "scale", Vector2.ONE, 0.12)
		activated.emit(checkpoint_id)
