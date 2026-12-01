class_name CastleBoss
extends CharacterBody2D

signal boss_health_changed(current: int, maximum: int)
signal phase_changed(new_phase: int)
signal boss_defeated()

enum BossState {
	INACTIVE,
	IDLE_COOLDOWN,
	CHARGE_DASH,
	GROUND_SLAM,
	PROJECTILE_FAN,
	PHASE_TRANSITION,
	DEAD,
}

@export var boss_name: String = "GUARDIÃO DO CASTELO"
@export var projectile_scene: PackedScene = preload("res://scenes/projectiles/enemy_projectile.tscn")
@export var phase1_cooldown: float = 0.75
@export var phase2_cooldown: float = 0.48
@export var telegraph_duration: float = 0.45
@export var phase2_speed_multiplier: float = 1.25
@export var dash_speed: float = 360.0
@export var dash_duration: float = 0.45
@export var slam_jump_velocity: float = -420.0
@export var slam_horizontal_speed: float = 200.0
@export var slam_active_duration: float = 0.18
@export var phase_transition_duration: float = 0.8

var current_state: BossState = BossState.INACTIVE
var phase: int = 1
var facing_dir: float = -1.0

var _target: Node2D = null
var _state_timer: float = 0.0
var _subphase: int = 0
var _attack_index: int = 0
var _base_color: Color = Color(0.85, 0.22, 0.28, 1.0)
var _flash_tween: Tween = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collision: CollisionShape2D = $CollisionShape2D
@onready var health_component: HealthComponent = $HealthComponent
@onready var hurtbox_collision: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var contact_collision: CollisionShape2D = $ContactHitbox/CollisionShape2D
@onready var slam_collision: CollisionShape2D = $SlamHitbox/CollisionShape2D
@onready var muzzle: Marker2D = $Muzzle

func _ready() -> void:
	sprite.modulate = _base_color
	slam_collision.disabled = true
	health_component.health_changed.connect(_on_health_changed)
	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)

func activate(target: Node2D) -> void:
	if current_state != BossState.INACTIVE:
		return
	_target = target
	current_state = BossState.IDLE_COOLDOWN
	_state_timer = 0.4
	boss_health_changed.emit(health_component.current_health, health_component.max_health)

func set_target(target: Node2D) -> void:
	_target = target

func _physics_process(delta: float) -> void:
	if current_state == BossState.DEAD:
		return

	if not is_on_floor():
		velocity += get_gravity() * delta

	if _target != null and not is_instance_valid(_target):
		_target = null

	match current_state:
		BossState.INACTIVE:
			velocity.x = 0.0

		BossState.IDLE_COOLDOWN:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			_face_target()
			_state_timer -= delta
			if _state_timer <= 0.0:
				_start_next_attack()

		BossState.CHARGE_DASH:
			_process_charge_dash(delta)

		BossState.GROUND_SLAM:
			_process_ground_slam(delta)

		BossState.PROJECTILE_FAN:
			_process_projectile_fan(delta)

		BossState.PHASE_TRANSITION:
			velocity.x = 0.0
			_state_timer -= delta
			sprite.modulate = Color(1.0, 0.55, 0.15, 1.0) if int(_state_timer * 18.0) % 2 == 0 else Color(1.0, 0.9, 0.4, 1.0)
			if _state_timer <= 0.0:
				sprite.modulate = _base_color
				current_state = BossState.IDLE_COOLDOWN
				_state_timer = phase2_cooldown * 0.6

	move_and_slide()

func _face_target() -> void:
	if _target == null:
		return
	var dir := 1.0 if _target.global_position.x >= global_position.x else -1.0
	facing_dir = dir
	sprite.flip_h = dir < 0.0
	muzzle.position.x = 24.0 * dir

func _get_speed_mult() -> float:
	return phase2_speed_multiplier if phase >= 2 else 1.0

func _get_telegraph_time() -> float:
	return telegraph_duration / _get_speed_mult()

func _enter_cooldown() -> void:
	slam_collision.set_deferred("disabled", true)
	sprite.modulate = _base_color
	velocity.x = 0.0
	current_state = BossState.IDLE_COOLDOWN
	_state_timer = phase2_cooldown if phase >= 2 else phase1_cooldown

func _start_next_attack() -> void:
	_face_target()
	var pool: Array[BossState] = [BossState.CHARGE_DASH, BossState.GROUND_SLAM]
	if phase >= 2:
		pool.append(BossState.PROJECTILE_FAN)

	var chosen := pool[_attack_index % pool.size()]
	_attack_index += 1
	start_attack_state(chosen)

func start_attack_state(state: BossState) -> void:
	current_state = state
	_subphase = 0
	_state_timer = _get_telegraph_time()
	velocity.x = 0.0
	match state:
		BossState.CHARGE_DASH:
			sprite.modulate = Color(1.0, 0.92, 0.25, 1.0)
		BossState.GROUND_SLAM:
			sprite.modulate = Color(1.0, 0.55, 0.15, 1.0)
		BossState.PROJECTILE_FAN:
			sprite.modulate = Color(0.75, 0.35, 1.0, 1.0)

func _process_charge_dash(delta: float) -> void:
	if _subphase == 0:
		velocity.x = -facing_dir * 30.0
		_state_timer -= delta
		if _state_timer <= 0.0:
			_subphase = 1
			_state_timer = dash_duration
			sprite.modulate = Color(1.0, 0.35, 0.2, 1.0)
			velocity.x = facing_dir * dash_speed * _get_speed_mult()
	else:
		velocity.x = facing_dir * dash_speed * _get_speed_mult()
		_state_timer -= delta
		if _state_timer <= 0.0 or is_on_wall():
			_enter_cooldown()

func _process_ground_slam(delta: float) -> void:
	if _subphase == 0:
		velocity.x = 0.0
		_state_timer -= delta
		if _state_timer <= 0.0:
			_subphase = 1
			_face_target()
			velocity.y = slam_jump_velocity
			velocity.x = facing_dir * slam_horizontal_speed * _get_speed_mult()
			sprite.modulate = Color(1.0, 0.4, 0.1, 1.0)
	elif _subphase == 1:
		if velocity.y > 0.0:
			velocity.y += get_gravity().y * 0.6 * delta
		if is_on_floor() and velocity.y >= 0.0:
			_subphase = 2
			_state_timer = slam_active_duration
			velocity.x = 0.0
			slam_collision.set_deferred("disabled", false)
			sprite.modulate = Color(1.0, 0.95, 0.7, 1.0)
	else:
		velocity.x = 0.0
		_state_timer -= delta
		if _state_timer <= 0.0:
			_enter_cooldown()

func _process_projectile_fan(delta: float) -> void:
	velocity.x = 0.0
	_face_target()
	_state_timer -= delta
	if _state_timer <= 0.0:
		fire_projectile_fan()
		_enter_cooldown()

func fire_projectile_fan() -> Array[EnemyProjectile]:
	var spawned: Array[EnemyProjectile] = []
	if projectile_scene == null:
		return spawned

	var base_dir := Vector2(facing_dir, 0.0)
	if _target != null and is_instance_valid(_target):
		var to_target := _target.global_position - muzzle.global_position
		if to_target.length_squared() > 1.0:
			base_dir = to_target.normalized()

	var spawn_parent := get_parent() if get_parent() != null else get_tree().current_scene
	var angles_deg := [-18.0, 0.0, 18.0]
	for deg in angles_deg:
		var proj := projectile_scene.instantiate() as EnemyProjectile
		spawn_parent.add_child(proj)
		proj.global_position = muzzle.global_position
		proj.speed = 210.0
		proj.launch(base_dir.rotated(deg_to_rad(deg)))
		spawned.append(proj)
	return spawned

func _on_health_changed(current: int, maximum: int) -> void:
	boss_health_changed.emit(current, maximum)

func _on_damaged(_amount: int, _knockback_dir: Vector2) -> void:
	if current_state == BossState.DEAD:
		return

	if phase == 1 and health_component.current_health > 0 and health_component.current_health <= int(health_component.max_health / 2):
		_start_phase_two()
		return

	if health_component.current_health > 0 and current_state != BossState.PHASE_TRANSITION:
		_play_damage_flash()

func _start_phase_two() -> void:
	phase = 2
	_base_color = Color(0.62, 0.12, 0.32, 1.0)
	slam_collision.set_deferred("disabled", true)
	current_state = BossState.PHASE_TRANSITION
	_state_timer = phase_transition_duration
	velocity = Vector2.ZERO
	health_component.set_temporary_invincibility(phase_transition_duration)
	phase_changed.emit(2)

func _play_damage_flash() -> void:
	if _flash_tween != null and _flash_tween.is_running():
		_flash_tween.kill()
	_flash_tween = create_tween()
	var restore_color := sprite.modulate
	sprite.modulate = Color(3.0, 0.7, 0.7, 1.0)
	_flash_tween.tween_property(sprite, "modulate", restore_color, 0.12)

func _on_died() -> void:
	current_state = BossState.DEAD
	if _flash_tween != null and _flash_tween.is_running():
		_flash_tween.kill()
	body_collision.set_deferred("disabled", true)
	hurtbox_collision.set_deferred("disabled", true)
	contact_collision.set_deferred("disabled", true)
	slam_collision.set_deferred("disabled", true)
	velocity = Vector2.ZERO
	boss_defeated.emit()

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", Vector2.ZERO, 0.35)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.35)
	await tween.finished
	if is_inside_tree():
		queue_free()
