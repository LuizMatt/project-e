class_name HurtboxComponent
extends Area2D

signal hazard_hit(hitbox: HitboxComponent)

@export var health_component: HealthComponent

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	if health_component != null:
		health_component.invincibility_ended.connect(_on_invincibility_ended)

func _on_area_entered(area: Area2D) -> void:
	var hitbox := area as HitboxComponent
	if hitbox == null or health_component == null:
		return
	_apply_hitbox(hitbox)

func _on_invincibility_ended() -> void:
	if not monitoring or health_component == null:
		return
	for area in get_overlapping_areas():
		var hitbox := area as HitboxComponent
		if hitbox != null:
			_apply_hitbox(hitbox)
			if health_component.is_invincible or health_component.current_health <= 0:
				break

func _apply_hitbox(hitbox: HitboxComponent) -> void:
	if health_component.is_invincible or health_component.current_health <= 0:
		return

	var dir_x := 1.0 if hitbox.global_position.x <= global_position.x else -1.0
	health_component.take_damage(hitbox.damage, Vector2(dir_x, -1.0))

	if hitbox.is_hazard:
		hazard_hit.emit(hitbox)
