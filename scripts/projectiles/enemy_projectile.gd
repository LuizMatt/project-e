class_name EnemyProjectile
extends HitboxComponent

@export var speed: float = 190.0
@export var max_lifetime: float = 3.0

var direction: Vector2 = Vector2.LEFT
var _life_timer: float = 0.0
var _destroyed: bool = false

func _ready() -> void:
	_life_timer = max_lifetime
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func launch(dir: Vector2) -> void:
	direction = dir.normalized() if dir != Vector2.ZERO else Vector2.LEFT
	rotation = direction.angle()

func _physics_process(delta: float) -> void:
	if _destroyed:
		return
	global_position += direction * speed * delta
	_life_timer -= delta
	if _life_timer <= 0.0:
		_destroy()

func _on_body_entered(_body: Node2D) -> void:
	_destroy()

func _on_area_entered(_area: Area2D) -> void:
	_destroy()

func _destroy() -> void:
	if _destroyed:
		return
	_destroyed = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	queue_free()
