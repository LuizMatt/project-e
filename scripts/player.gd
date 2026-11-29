extends CharacterBody2D

const SPEED = 300.0
const JUMP_VELOCITY = -400.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var attack_hitbox: Area2D = $AttackHitbox
@onready var attack_collision: CollisionShape2D = $AttackHitbox/CollisionShape2D

var is_attacking: bool = false

func _physics_process(delta: float) -> void:
	# Gravidade
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Pulo
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Movimento horizontal (A e D)
	var direction := Input.get_axis("move_left", "move_right")
	if direction:
		velocity.x = direction * SPEED
		# Vira o sprite e o hitbox para a direção do movimento
		if direction > 0:
			sprite.flip_h = false
			attack_hitbox.scale.x = 1.0
		elif direction < 0:
			sprite.flip_h = true
			attack_hitbox.scale.x = -1.0
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	# Ataque (Clique do mouse)
	if Input.is_action_just_pressed("attack") and not is_attacking:
		attack()

	move_and_slide()

func attack() -> void:
	is_attacking = true
	attack_collision.disabled = false
	print("Atacou! Hitbox ativada.")
	
	# Mantém a hitbox ativa por 0.15 segundos
	await get_tree().create_timer(0.15).timeout
	attack_collision.disabled = true
	is_attacking = false
