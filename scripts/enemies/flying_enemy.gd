class_name FlyingEnemy
extends BaseEnemy

enum FlyState { HOVER, SWOOP, RETURN }

@export var hover_amplitude: float = 10.0
@export var hover_frequency: float = 3.0
@export var swoop_speed: float = 180.0
@export var return_speed: float = 130.0
@export var swoop_duration: float = 0.65
@export var swoop_cooldown: float = 0.9

var fly_state: FlyState = FlyState.HOVER
var home_position: Vector2 = Vector2.ZERO

var _hover_time: float = 0.0
var _swoop_timer: float = 0.0
var _cooldown_timer: float = 0.0
var _swoop_dir: Vector2 = Vector2.ZERO
var _target: Node2D = null

@onready var detection_area: Area2D = $DetectionArea

func _on_enemy_ready() -> void:
	uses_gravity = false
	base_color = Color(0.25, 0.85, 0.85, 1.0)
	sprite.modulate = base_color
	home_position = global_position
	detection_area.body_entered.connect(_on_detection_body_entered)
	detection_area.body_exited.connect(_on_detection_body_exited)

func _on_detection_body_entered(body: Node2D) -> void:
	if body is Player:
		_target = body

func _on_detection_body_exited(body: Node2D) -> void:
	if body == _target:
		_target = null

func start_swoop_toward(target_pos: Vector2) -> void:
	var delta_vec := target_pos - global_position
	_swoop_dir = delta_vec.normalized() if delta_vec.length() > 1.0 else Vector2.DOWN
	fly_state = FlyState.SWOOP
	_swoop_timer = swoop_duration
	sprite.flip_h = _swoop_dir.x < 0.0

func _process_ai(delta: float) -> void:
	_cooldown_timer = maxf(_cooldown_timer - delta, 0.0)

	if _target != null and not is_instance_valid(_target):
		_target = null

	match fly_state:
		FlyState.HOVER:
			_hover_time += delta
			var desired_y := home_position.y + sin(_hover_time * hover_frequency) * hover_amplitude
			velocity = Vector2((home_position.x - global_position.x) * 4.0, (desired_y - global_position.y) * 6.0)
			if _target != null and _cooldown_timer <= 0.0:
				start_swoop_toward(_target.global_position)

		FlyState.SWOOP:
			velocity = _swoop_dir * swoop_speed
			_swoop_timer -= delta
			if _swoop_timer <= 0.0 or is_on_wall() or is_on_floor():
				fly_state = FlyState.RETURN
				_cooldown_timer = swoop_cooldown

		FlyState.RETURN:
			var to_home := home_position - global_position
			if to_home.length() <= 6.0:
				global_position = home_position
				velocity = Vector2.ZERO
				fly_state = FlyState.HOVER
			else:
				velocity = to_home.normalized() * return_speed
				sprite.flip_h = velocity.x < 0.0

func _on_enemy_damaged(_amount: int, _knockback_dir: Vector2) -> void:
	if fly_state == FlyState.SWOOP:
		fly_state = FlyState.RETURN
		_cooldown_timer = swoop_cooldown
