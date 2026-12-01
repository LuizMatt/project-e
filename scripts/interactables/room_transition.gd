class_name RoomTransition
extends Area2D

signal transition_triggered(target_scene_path: String, target_spawn_id: String)

@export_file("*.tscn") var target_scene_path: String = ""
@export var target_spawn_id: String = "default"
@export var require_interact: bool = false

var _overlapping_player: Player = null
var _triggered: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _physics_process(_delta: float) -> void:
	if not require_interact or _triggered or _overlapping_player == null:
		return
	if Input.is_action_just_pressed("interact"):
		_trigger_transition(_overlapping_player)

func _on_body_entered(body: Node2D) -> void:
	var player := body as Player
	if player == null:
		return
	_overlapping_player = player
	if not require_interact:
		_trigger_transition(player)

func _on_body_exited(body: Node2D) -> void:
	if body == _overlapping_player:
		_overlapping_player = null

func _trigger_transition(player: Player) -> void:
	if _triggered or target_scene_path.is_empty():
		return
	if player.health_component.current_health <= 0 or player.controls_locked:
		return
	var gm := get_tree().root.get_node_or_null("GameManager")
	if gm == null or gm.is_transitioning:
		return
	_triggered = true
	transition_triggered.emit(target_scene_path, target_spawn_id)
	gm.change_room(target_scene_path, target_spawn_id)
