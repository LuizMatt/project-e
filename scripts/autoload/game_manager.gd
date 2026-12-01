extends Node

signal checkpoint_updated(checkpoint_id: String, position: Vector2)
signal room_transition_started(target_scene: String)
signal room_transition_finished(scene_path: String)
signal victory_achieved()

const DEFAULT_MAX_HEALTH: int = 4
const FIRST_ROOM_PATH: String = "res://scenes/rooms/room_01_entrance.tscn"

var player_max_health: int = DEFAULT_MAX_HEALTH
var player_current_health: int = DEFAULT_MAX_HEALTH

var has_checkpoint: bool = false
var checkpoint_scene_path: String = ""
var checkpoint_position: Vector2 = Vector2.ZERO
var checkpoint_id: String = ""

var pending_spawn_id: String = ""
var is_transitioning: bool = false
var is_respawning: bool = false
var has_victory: bool = false
var fade_duration: float = 0.2

var _fade_layer: CanvasLayer = null
var _fade_rect: ColorRect = null

func _ready() -> void:
	_setup_fade_overlay()

func _setup_fade_overlay() -> void:
	if _fade_layer != null:
		return
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "TransitionFadeLayer"
	_fade_layer.layer = 100
	add_child(_fade_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeRect"
	_fade_rect.color = Color(0.0, 0.0, 0.0, 1.0)
	_fade_rect.modulate.a = 0.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)

func sync_player_health(current: int, maximum: int) -> void:
	player_max_health = maxi(maximum, 1)
	player_current_health = clampi(current, 0, player_max_health)

func register_checkpoint(scene_path: String, pos: Vector2, id: String = "") -> void:
	has_checkpoint = true
	checkpoint_scene_path = scene_path
	checkpoint_position = pos
	checkpoint_id = id
	checkpoint_updated.emit(id, pos)

func get_respawn_position(scene_path: String, default_pos: Vector2) -> Vector2:
	if has_checkpoint and (checkpoint_scene_path == scene_path or checkpoint_scene_path.is_empty()):
		return checkpoint_position
	return default_pos

func consume_pending_spawn_id() -> String:
	var id := pending_spawn_id
	pending_spawn_id = ""
	return id

func consume_respawn_flag() -> bool:
	var flag := is_respawning
	is_respawning = false
	return flag

func change_room(target_scene_path: String, target_spawn_id: String = "") -> void:
	if is_transitioning or target_scene_path.is_empty():
		return
	if not ResourceLoader.exists(target_scene_path):
		push_error("GameManager.change_room: target scene not found: " + target_scene_path)
		return

	is_transitioning = true
	room_transition_started.emit(target_scene_path)

	var current_player := _find_current_player()
	if current_player != null:
		current_player.set_controls_locked(true)

	await _fade_to(1.0)

	pending_spawn_id = target_spawn_id
	var err := get_tree().change_scene_to_file(target_scene_path)
	if err != OK:
		push_error("GameManager.change_room: failed to load scene (%d): %s" % [err, target_scene_path])
		pending_spawn_id = ""
		is_respawning = false
		await _fade_to(0.0)
		if current_player != null and is_instance_valid(current_player):
			current_player.set_controls_locked(false)
		is_transitioning = false
		return

	await get_tree().process_frame

	var new_player := _find_current_player()
	if new_player != null:
		new_player.set_controls_locked(true)

	await _fade_to(0.0)

	if new_player != null and is_instance_valid(new_player):
		new_player.set_controls_locked(false)

	is_transitioning = false
	room_transition_finished.emit(target_scene_path)

func respawn_at_checkpoint(fallback_scene_path: String = FIRST_ROOM_PATH) -> void:
	if is_transitioning:
		return
	player_current_health = player_max_health
	is_respawning = true
	var target_scene := checkpoint_scene_path if (has_checkpoint and not checkpoint_scene_path.is_empty()) else fallback_scene_path
	await change_room(target_scene, "")

func restart_castle_run() -> void:
	if is_transitioning:
		return
	reset_run()
	await change_room(FIRST_ROOM_PATH, "default")

func trigger_victory() -> void:
	if has_victory:
		return
	has_victory = true
	victory_achieved.emit()

func reset_run() -> void:
	player_max_health = DEFAULT_MAX_HEALTH
	player_current_health = DEFAULT_MAX_HEALTH
	has_checkpoint = false
	checkpoint_scene_path = ""
	checkpoint_position = Vector2.ZERO
	checkpoint_id = ""
	pending_spawn_id = ""
	is_respawning = false
	has_victory = false

func _fade_to(target_alpha: float) -> void:
	_setup_fade_overlay()
	if fade_duration <= 0.0:
		_fade_rect.modulate.a = target_alpha
		return
	var tween := create_tween()
	tween.tween_property(_fade_rect, "modulate:a", target_alpha, fade_duration)
	await tween.finished

func _find_current_player() -> Player:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	var direct := scene.get_node_or_null("player") as Player
	if direct != null:
		return direct
	return scene.find_child("player", true, false) as Player
