class_name Player
extends CharacterBody2D

signal player_died()

enum State { IDLE, RUN, JUMP, FALL, DASH, ATTACK, HURT, DEAD }

@export_group("Movement")
@export var speed: float = 260.0
@export var jump_velocity: float = -380.0
@export var jump_cut_multiplier: float = 0.5
@export var coyote_time: float = 0.10
@export var jump_buffer_time: float = 0.10
@export var safe_position_interval: float = 0.20

@export_group("Dash")
@export var dash_speed: float = 520.0
@export var dash_duration: float = 0.15
@export var dash_cooldown: float = 0.45

@export_group("Combat")
@export var attack_1_duration: float = 0.14
@export var attack_2_duration: float = 0.18
@export var attack_active_duration: float = 0.08
@export var combo_window: float = 0.25
@export var hurt_duration: float = 0.18
@export var hurt_knockback: Vector2 = Vector2(180.0, -140.0)

var current_state: State = State.IDLE
var facing_dir: float = 1.0
var controls_locked: bool = false
var last_safe_position: Vector2 = Vector2.ZERO
var _pending_safe_pos: Vector2 = Vector2.ZERO
var _safe_pos_timer: float = 0.0

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _can_air_dash: bool = true

var _attack_timer: float = 0.0
var _attack_active_timer: float = 0.0
var _combo_step: int = 0
var _combo_queued: bool = false
var _combo_reset_timer: float = 0.0

var _hurt_timer: float = 0.0
var _blink_accum: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var camera: Camera2D = $Camera2D
@onready var health_component: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $Hurtbox
@onready var hurtbox_collision: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var attack_hitbox: HitboxComponent = $AttackHitbox
@onready var attack_collision: CollisionShape2D = $AttackHitbox/CollisionShape2D

func _ready() -> void:
	set_safe_position(global_position)
	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)
	health_component.invincibility_ended.connect(_on_invincibility_ended)
	hurtbox.hazard_hit.connect(_on_hazard_hit)

func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_update_invincibility_visual(delta)

	if controls_locked and current_state != State.DEAD:
		if not is_on_floor():
			velocity += get_gravity() * delta
		velocity.x = move_toward(velocity.x, 0.0, speed * 4.0 * delta)
		move_and_slide()
		return

	match current_state:
		State.DEAD:
			if not is_on_floor():
				velocity += get_gravity() * delta
			velocity.x = move_toward(velocity.x, 0.0, speed * 4.0 * delta)
			move_and_slide()
			return

		State.HURT:
			if not is_on_floor():
				velocity += get_gravity() * delta
			velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
			_hurt_timer -= delta
			if _hurt_timer <= 0.0:
				current_state = State.IDLE if is_on_floor() else State.FALL
			move_and_slide()
			return

		State.DASH:
			velocity = Vector2(facing_dir * dash_speed, 0.0)
			_dash_timer -= delta
			if _dash_timer <= 0.0:
				_end_dash()
			move_and_slide()
			return

		State.ATTACK:
			_apply_standard_movement(delta, is_on_floor())
			if Input.is_action_just_pressed("attack") and _combo_step == 1:
				_combo_queued = true
			if Input.is_action_just_pressed("dash") and try_start_dash():
				move_and_slide()
				return
			_attack_active_timer -= delta
			if _attack_active_timer <= 0.0 and not attack_collision.disabled:
				attack_collision.disabled = true
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_finish_attack_step()
			move_and_slide()
			return

		_:
			_process_free_state(delta)
			move_and_slide()
			_update_safe_position(delta)

func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
		_can_air_dash = true
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)

	_dash_cooldown_timer = maxf(_dash_cooldown_timer - delta, 0.0)

	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0:
			_combo_step = 0

func _process_free_state(delta: float) -> void:
	if Input.is_action_just_pressed("dash") and try_start_dash():
		return

	_apply_standard_movement(delta, false)
	try_consume_buffered_jump()

	if Input.is_action_just_released("jump"):
		cut_jump()

	if Input.is_action_just_pressed("attack"):
		start_attack()
		return

	if not is_on_floor():
		current_state = State.JUMP if velocity.y < 0.0 else State.FALL
	elif absf(velocity.x) > 1.0:
		current_state = State.RUN
	else:
		current_state = State.IDLE

func _apply_standard_movement(delta: float, dampen_ground_attack: bool) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	var input_dir := Input.get_axis("move_left", "move_right")
	if input_dir != 0.0:
		_set_facing(signf(input_dir))
		var target_speed := speed * (0.45 if dampen_ground_attack else 1.0)
		velocity.x = input_dir * target_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)

func _set_facing(dir: float) -> void:
	facing_dir = dir
	sprite.flip_h = dir < 0.0
	attack_hitbox.scale.x = dir

func set_facing_direction(dir: float) -> void:
	if dir == 0.0:
		return
	_set_facing(signf(dir))

func set_controls_locked(locked: bool) -> void:
	controls_locked = locked
	if locked:
		_cancel_attack_hitbox()
		_jump_buffer_timer = 0.0
		_dash_timer = 0.0
		if current_state == State.DASH or current_state == State.ATTACK:
			current_state = State.IDLE if is_on_floor() else State.FALL

func apply_camera_limits(bounds: Rect2i) -> void:
	if camera == null:
		return
	camera.limit_left = bounds.position.x
	camera.limit_top = bounds.position.y
	camera.limit_right = bounds.position.x + bounds.size.x
	camera.limit_bottom = bounds.position.y + bounds.size.y

func try_consume_buffered_jump() -> bool:
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		current_state = State.JUMP
		return true
	return false

func cut_jump() -> void:
	if velocity.y < 0.0:
		velocity.y *= jump_cut_multiplier

func try_start_dash() -> bool:
	if _dash_cooldown_timer > 0.0:
		return false
	if not is_on_floor() and not _can_air_dash:
		return false

	if not is_on_floor():
		_can_air_dash = false

	_cancel_attack_hitbox()
	var input_dir := Input.get_axis("move_left", "move_right")
	if input_dir != 0.0:
		_set_facing(signf(input_dir))

	current_state = State.DASH
	_dash_timer = dash_duration
	_dash_cooldown_timer = dash_cooldown
	velocity = Vector2(facing_dir * dash_speed, 0.0)
	health_component.set_temporary_invincibility(dash_duration)
	return true

func _end_dash() -> void:
	velocity.x = facing_dir * speed * 0.6
	current_state = State.IDLE if is_on_floor() else State.FALL

func start_attack() -> void:
	current_state = State.ATTACK
	_combo_queued = false

	if is_on_floor() and _combo_step == 1 and _combo_reset_timer > 0.0:
		_combo_step = 2
		_attack_timer = attack_2_duration
		attack_hitbox.damage = 1
		velocity.x = facing_dir * (speed * 0.5)
	else:
		_combo_step = 1
		_attack_timer = attack_1_duration
		attack_hitbox.damage = 1

	_attack_active_timer = attack_active_duration
	attack_collision.disabled = false

func _finish_attack_step() -> void:
	attack_collision.disabled = true
	if _combo_queued and is_on_floor() and _combo_step == 1:
		_combo_reset_timer = combo_window
		start_attack()
		return

	_combo_reset_timer = combo_window if _combo_step == 1 else 0.0
	if _combo_step >= 2:
		_combo_step = 0
	current_state = State.IDLE if is_on_floor() else State.FALL

func _cancel_attack_hitbox() -> void:
	attack_collision.set_deferred("disabled", true)
	_attack_active_timer = 0.0
	_combo_queued = false

func _on_damaged(_amount: int, knockback_dir: Vector2) -> void:
	_cancel_attack_hitbox()
	current_state = State.HURT
	_hurt_timer = hurt_duration
	var push_x := knockback_dir.x if knockback_dir.x != 0.0 else -facing_dir
	velocity = Vector2(push_x * hurt_knockback.x, hurt_knockback.y)

func set_safe_position(pos: Vector2) -> void:
	last_safe_position = pos
	_pending_safe_pos = pos
	_safe_pos_timer = 0.0

func _is_overlapping_hazard() -> bool:
	if hurtbox == null:
		return false
	for area in hurtbox.get_overlapping_areas():
		var hitbox := area as HitboxComponent
		if hitbox != null and hitbox.is_hazard:
			return true
	return false

func _update_safe_position(delta: float) -> void:
	if is_on_floor() and not _is_overlapping_hazard():
		_safe_pos_timer += delta
		if _safe_pos_timer >= safe_position_interval:
			last_safe_position = _pending_safe_pos
			_pending_safe_pos = global_position
			_safe_pos_timer = 0.0
	else:
		_safe_pos_timer = 0.0

func _on_hazard_hit(_hitbox: HitboxComponent) -> void:
	if health_component.current_health <= 0:
		return
	global_position = last_safe_position
	velocity = Vector2.ZERO
	_hurt_timer = 0.08
	_safe_pos_timer = 0.0
	_pending_safe_pos = last_safe_position

func _on_died() -> void:
	_cancel_attack_hitbox()
	hurtbox_collision.set_deferred("disabled", true)
	current_state = State.DEAD
	sprite.modulate = Color(0.5, 0.5, 0.5, 0.6)
	player_died.emit()

func _update_invincibility_visual(delta: float) -> void:
	if current_state == State.DEAD:
		return
	if health_component.is_invincible and current_state != State.DASH:
		_blink_accum += delta * 24.0
		sprite.modulate.a = 0.35 if int(_blink_accum) % 2 == 0 else 1.0
	elif current_state == State.DASH:
		sprite.modulate = Color(0.6, 0.95, 1.0, 0.85)
	else:
		sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)

func _on_invincibility_ended() -> void:
	if current_state != State.DEAD:
		sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
