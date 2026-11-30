extends CharacterBody2D

@export var speed: float = 70.0
@export var knockback_speed_x: float = 200.0
@export var knockback_decel: float = 900.0

var direction: float = 1.0
var knockback: Vector2 = Vector2.ZERO
var _is_dying: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collision: CollisionShape2D = $CollisionShape2D
@onready var floor_detector: RayCast2D = $FloorDetector
@onready var health_component: HealthComponent = $HealthComponent
@onready var hurtbox_collision: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var contact_collision: CollisionShape2D = $ContactHitbox/CollisionShape2D

func _ready() -> void:
	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)

func _physics_process(delta: float) -> void:
	if _is_dying:
		return

	if not is_on_floor():
		velocity += get_gravity() * delta

	if knockback != Vector2.ZERO:
		velocity.x = knockback.x
		knockback = knockback.move_toward(Vector2.ZERO, knockback_decel * delta)
	else:
		if is_on_wall() or (is_on_floor() and not floor_detector.is_colliding()):
			flip_direction()
		velocity.x = direction * speed

	move_and_slide()

func flip_direction() -> void:
	direction *= -1.0
	sprite.flip_h = direction < 0.0
	floor_detector.position.x = 16.0 * direction

func _on_damaged(_amount: int, knockback_dir: Vector2) -> void:
	knockback = Vector2(knockback_dir.x * knockback_speed_x, 0.0)
	velocity.y = -110.0

	var tween := create_tween()
	sprite.modulate = Color(3.0, 0.4, 0.4, 1.0)
	tween.tween_property(sprite, "modulate", Color(1.0, 0.35, 0.35, 1.0), 0.15)

func _on_died() -> void:
	_is_dying = true
	body_collision.set_deferred("disabled", true)
	hurtbox_collision.set_deferred("disabled", true)
	contact_collision.set_deferred("disabled", true)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", Vector2.ZERO, 0.25)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.25)
	await tween.finished
	queue_free()
