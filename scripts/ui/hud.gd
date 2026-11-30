class_name HUD
extends CanvasLayer

const FULL_COLOR := Color(0.92, 0.22, 0.28, 1.0)
const EMPTY_COLOR := Color(0.22, 0.20, 0.26, 0.85)
const PIP_SIZE := Vector2(14, 10)

@onready var hearts_container: HBoxContainer = $MarginContainer/HeartsContainer

var _filled_count: int = 0

func update_health(current: int, maximum: int) -> void:
	_ensure_pip_count(maximum)
	_filled_count = clampi(current, 0, maximum)
	for i in range(hearts_container.get_child_count()):
		var pip := hearts_container.get_child(i) as ColorRect
		pip.color = FULL_COLOR if i < _filled_count else EMPTY_COLOR

func get_filled_hearts_count() -> int:
	return _filled_count

func _ensure_pip_count(maximum: int) -> void:
	while hearts_container.get_child_count() < maximum:
		var pip := ColorRect.new()
		pip.custom_minimum_size = PIP_SIZE
		pip.color = FULL_COLOR
		hearts_container.add_child(pip)
	while hearts_container.get_child_count() > maximum:
		var extra := hearts_container.get_child(hearts_container.get_child_count() - 1)
		hearts_container.remove_child(extra)
		extra.queue_free()
