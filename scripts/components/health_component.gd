class_name HealthComponent
extends Node

signal health_changed(current: int, maximum: int)
signal damaged(amount: int, knockback_dir: Vector2)
signal healed(amount: int)
signal invincibility_started()
signal invincibility_ended()
signal died()

@export var max_health: int = 4
@export var invincibility_duration: float = 0.0

var current_health: int = 0
var is_invincible: bool = false
var _invincibility_timer: float = 0.0
var _is_dead: bool = false

func _ready() -> void:
	current_health = max_health
	health_changed.emit(current_health, max_health)

func _process(delta: float) -> void:
	if is_invincible:
		_invincibility_timer -= delta
		if _invincibility_timer <= 0.0:
			_invincibility_timer = 0.0
			is_invincible = false
			invincibility_ended.emit()

func take_damage(amount: int, knockback_dir: Vector2 = Vector2.ZERO) -> void:
	if _is_dead or is_invincible or amount <= 0:
		return

	current_health = maxi(current_health - amount, 0)
	health_changed.emit(current_health, max_health)
	damaged.emit(amount, knockback_dir)

	if current_health == 0:
		_is_dead = true
		died.emit()
	elif invincibility_duration > 0.0:
		set_temporary_invincibility(invincibility_duration)

func heal(amount: int) -> void:
	if _is_dead or amount <= 0 or current_health >= max_health:
		return

	var previous := current_health
	current_health = mini(current_health + amount, max_health)
	var restored := current_health - previous
	if restored > 0:
		health_changed.emit(current_health, max_health)
		healed.emit(restored)

func set_health(value: int) -> void:
	if _is_dead:
		return
	current_health = clampi(value, 0, max_health)
	health_changed.emit(current_health, max_health)

func set_temporary_invincibility(duration: float) -> void:
	if _is_dead or duration <= 0.0:
		return

	var was_invincible := is_invincible
	is_invincible = true
	_invincibility_timer = maxf(_invincibility_timer, duration)
	if not was_invincible:
		invincibility_started.emit()
