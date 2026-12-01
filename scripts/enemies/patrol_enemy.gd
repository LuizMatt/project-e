class_name PatrolEnemy
extends BaseEnemy

enum PatrolState { PATROL, WINDUP, LUNGE, COOLDOWN }

@export var speed: float = 70.0
@export var lunge_speed: float = 210.0
@export var windup_duration: float = 0.28
@export var lunge_duration: float = 0.22
@export var lunge_cooldown: float = 0.65
@export var detect_range: float = 110.0

var direction: float = 1.0
var patrol_state: PatrolState = PatrolState.PATROL
var _state_timer: float = 0.0

@onready var floor_detector: RayCast2D = $FloorDetector
@onready var player_detector: RayCast2D = $PlayerDetector

func _on_enemy_ready() -> void:
	_update_direction_nodes()

func _process_ai(delta: float) -> void:
	match patrol_state:
		PatrolState.PATROL:
			if is_on_wall() or (is_on_floor() and not floor_detector.is_colliding()):
				flip_direction()
			elif trigger_lunge_if_player_detected():
				return
			velocity.x = direction * speed

		PatrolState.WINDUP:
			velocity.x = 0.0
			_state_timer -= delta
			if _state_timer <= 0.0:
				patrol_state = PatrolState.LUNGE
				_state_timer = lunge_duration
				sprite.modulate = base_color

		PatrolState.LUNGE:
			if is_on_wall() or (is_on_floor() and not floor_detector.is_colliding()):
				velocity.x = 0.0
				patrol_state = PatrolState.COOLDOWN
				_state_timer = lunge_cooldown
				return
			velocity.x = direction * lunge_speed
			_state_timer -= delta
			if _state_timer <= 0.0:
				velocity.x = 0.0
				patrol_state = PatrolState.COOLDOWN
				_state_timer = lunge_cooldown

		PatrolState.COOLDOWN:
			velocity.x = 0.0
			_state_timer -= delta
			if _state_timer <= 0.0:
				patrol_state = PatrolState.PATROL

func trigger_lunge_if_player_detected() -> bool:
	if player_detector.is_colliding():
		start_lunge_windup()
		return true
	return false

func start_lunge_windup() -> void:
	patrol_state = PatrolState.WINDUP
	_state_timer = windup_duration
	velocity.x = 0.0
	sprite.modulate = Color(1.0, 0.85, 0.25, 1.0)

func flip_direction() -> void:
	direction *= -1.0
	_update_direction_nodes()

func _update_direction_nodes() -> void:
	sprite.flip_h = direction < 0.0
	floor_detector.position.x = 16.0 * direction
	player_detector.target_position = Vector2(detect_range * direction, 0.0)

func _on_enemy_damaged(_amount: int, _knockback_dir: Vector2) -> void:
	if patrol_state == PatrolState.WINDUP or patrol_state == PatrolState.LUNGE:
		patrol_state = PatrolState.COOLDOWN
		_state_timer = lunge_cooldown
