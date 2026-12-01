class_name BaseEnemy
extends CharacterBody2D

@export var uses_gravity: bool = true
@export var knockback_speed_x: float = 200.0
@export var knockback_decel: float = 900.0
@export var knockback_jump_y: float = -110.0
@export var base_color: Color = Color(1.0, 0.35, 0.35, 1.0)

var knockback: Vector2 = Vector2.ZERO
var is_dying: bool = false
var _flash_tween: Tween

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collision: CollisionShape2D = $CollisionShape2D
@onready var health_component: HealthComponent = $HealthComponent
@onready var hurtbox_collision: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var contact_collision: CollisionShape2D = get_node_or_null("ContactHitbox/CollisionShape2D") as CollisionShape2D

func _ready() -> void:
	sprite.modulate = base_color
	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)
	_on_enemy_ready()

func _on_enemy_ready() -> void:
	pass

func _physics_process(delta: float) -> void:
	if is_dying:
		return

	if uses_gravity and not is_on_floor():
		velocity += get_gravity() * delta

	if knockback != Vector2.ZERO:
		velocity.x = knockback.x
		if not uses_gravity:
			velocity.y = knockback.y
		knockback = knockback.move_toward(Vector2.ZERO, knockback_decel * delta)
	else:
		_process_ai(delta)

	move_and_slide()

func _process_ai(_delta: float) -> void:
	pass

func _on_damaged(amount: int, knockback_dir: Vector2) -> void:
	if uses_gravity:
		knockback = Vector2(knockback_dir.x * knockback_speed_x, 0.0)
		velocity.y = knockback_jump_y
	else:
		var push_dir := knockback_dir.normalized() if knockback_dir != Vector2.ZERO else Vector2.RIGHT
		knockback = push_dir * knockback_speed_x

	if health_component.current_health > 0:
		_play_damage_flash()
	_on_enemy_damaged(amount, knockback_dir)

func _on_enemy_damaged(_amount: int, _knockback_dir: Vector2) -> void:
	pass

func _play_damage_flash() -> void:
	if _flash_tween != null and _flash_tween.is_running():
		_flash_tween.kill()
	_flash_tween = create_tween()
	sprite.modulate = Color(3.0, 0.4, 0.4, 1.0)
	_flash_tween.tween_property(sprite, "modulate", base_color, 0.15)

func _on_died() -> void:
	is_dying = true
	if _flash_tween != null and _flash_tween.is_running():
		_flash_tween.kill()
	body_collision.set_deferred("disabled", true)
	hurtbox_collision.set_deferred("disabled", true)
	if contact_collision != null:
		contact_collision.set_deferred("disabled", true)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", Vector2.ZERO, 0.25)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.25)
	await tween.finished
	if is_inside_tree():
		queue_free()
