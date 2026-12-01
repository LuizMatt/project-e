class_name RangedEnemy
extends BaseEnemy

enum RangedState { IDLE, TELEGRAPH, COOLDOWN }

@export var projectile_scene: PackedScene = preload("res://scenes/projectiles/enemy_projectile.tscn")
@export var charge_duration: float = 0.45
@export var fire_cooldown: float = 1.25

var ranged_state: RangedState = RangedState.IDLE
var facing_dir: float = -1.0
var _target: Node2D = null
var _state_timer: float = 0.0

@onready var detection_area: Area2D = $DetectionArea
@onready var muzzle: Marker2D = $Muzzle

func _on_enemy_ready() -> void:
	base_color = Color(0.65, 0.35, 1.0, 1.0)
	sprite.modulate = base_color
	detection_area.body_entered.connect(_on_detection_body_entered)
	detection_area.body_exited.connect(_on_detection_body_exited)

func set_target(target: Node2D) -> void:
	_target = target

func _on_detection_body_entered(body: Node2D) -> void:
	if body is Player:
		_target = body

func _on_detection_body_exited(body: Node2D) -> void:
	if body == _target:
		_target = null

func _process_ai(delta: float) -> void:
	velocity.x = 0.0

	if _target != null and not is_instance_valid(_target):
		_target = null

	if _target != null:
		_face_target(_target.global_position)

	match ranged_state:
		RangedState.IDLE:
			if _target != null:
				ranged_state = RangedState.TELEGRAPH
				_state_timer = charge_duration
				sprite.modulate = Color(1.0, 0.9, 0.35, 1.0)

		RangedState.TELEGRAPH:
			_state_timer -= delta
			if _state_timer <= 0.0:
				fire_projectile()
				sprite.modulate = base_color
				ranged_state = RangedState.COOLDOWN
				_state_timer = fire_cooldown

		RangedState.COOLDOWN:
			_state_timer -= delta
			if _state_timer <= 0.0:
				ranged_state = RangedState.IDLE

func _face_target(target_pos: Vector2) -> void:
	var dir := 1.0 if target_pos.x >= global_position.x else -1.0
	facing_dir = dir
	sprite.flip_h = dir < 0.0
	muzzle.position.x = 18.0 * dir

func fire_projectile() -> EnemyProjectile:
	if projectile_scene == null:
		return null
	var projectile := projectile_scene.instantiate() as EnemyProjectile
	var spawn_parent := get_parent() if get_parent() != null else get_tree().current_scene
	spawn_parent.add_child(projectile)
	projectile.global_position = muzzle.global_position
	projectile.launch(Vector2(facing_dir, 0.0))
	return projectile

func _on_enemy_damaged(_amount: int, _knockback_dir: Vector2) -> void:
	if ranged_state == RangedState.TELEGRAPH:
		ranged_state = RangedState.COOLDOWN
		_state_timer = fire_cooldown * 0.5
