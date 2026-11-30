extends CharacterBody2D

const SPEED: float = 70.0

@export var max_health: int = 3
var current_health: int

var direction: float = 1.0 # 1 = direita, -1 = esquerda
var knockback: Vector2 = Vector2.ZERO

@onready var sprite: Sprite2D = $Sprite2D
@onready var floor_detector: RayCast2D = $FloorDetector
@onready var hurtbox: Area2D = $Hurtbox

func _ready() -> void:
	current_health = max_health
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)

func _physics_process(delta: float) -> void:
	# Aplica gravidade
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Se estiver sob knockback, desacelera
	if knockback != Vector2.ZERO:
		velocity.x = knockback.x
		knockback = knockback.move_toward(Vector2.ZERO, 900.0 * delta)
	else:
		# Inverte se bater na parede ou se a plataforma acabar à frente
		if is_on_wall() or (is_on_floor() and not floor_detector.is_colliding()):
			flip_direction()

		velocity.x = direction * SPEED

	move_and_slide()

func flip_direction() -> void:
	direction *= -1.0
	sprite.flip_h = direction < 0
	floor_detector.position.x = 16.0 * direction

func _on_hurtbox_area_entered(area: Area2D) -> void:
	# Empurra na direção oposta ao golpe
	var hit_dir_x := 1.0 if area.global_position.x < global_position.x else -1.0
	take_damage(1, Vector2(hit_dir_x, -1.0))

func take_damage(amount: int, knockback_dir: Vector2) -> void:
	current_health -= amount
	print("Inimigo atingido! Vida restante: ", current_health)
	
	# Aplica empurrão
	knockback = Vector2(knockback_dir.x * 200.0, -120.0)

	# Efeito visual de Flash
	var tween := create_tween()
	sprite.modulate = Color(3.0, 0.4, 0.4, 1.0)
	tween.tween_property(sprite, "modulate", Color(1.0, 0.35, 0.35, 1.0), 0.15)

	# Se zerar a vida, executa animação de derrota
	if current_health <= 0:
		die()

func die() -> void:
	# Desativa colisões para não receber novos ataques
	$CollisionShape2D.set_deferred("disabled", true)
	$Hurtbox/CollisionShape2D.set_deferred("disabled", true)
	
	print("Inimigo derrotado!")
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", Vector2.ZERO, 0.25)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.25)
	await tween.finished
	queue_free()
