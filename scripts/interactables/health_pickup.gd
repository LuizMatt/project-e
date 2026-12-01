class_name HealthPickup
extends Area2D

@export var heal_amount: int = 1

var _collected: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if _collected:
		return
	var player := body as Player
	if player == null:
		return
	if player.health_component.current_health <= 0 or player.health_component.current_health >= player.health_component.max_health:
		return

	_collected = true
	player.health_component.heal(heal_amount)
	set_deferred("monitoring", false)
	queue_free()
