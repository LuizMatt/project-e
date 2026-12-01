class_name HUD
extends CanvasLayer

const FULL_COLOR := Color(0.92, 0.22, 0.28, 1.0)
const EMPTY_COLOR := Color(0.22, 0.20, 0.26, 0.85)
const PIP_SIZE := Vector2(14, 10)

@onready var hearts_container: HBoxContainer = $MarginContainer/HeartsContainer
@onready var boss_bar_container: VBoxContainer = $BossBarContainer
@onready var boss_name_label: Label = $BossBarContainer/BossNameLabel
@onready var boss_health_bar: ProgressBar = $BossBarContainer/BossHealthBar
@onready var victory_banner: PanelContainer = $VictoryBanner

var _filled_count: int = 0

func update_health(current: int, maximum: int) -> void:
	_ensure_pip_count(maximum)
	_filled_count = clampi(current, 0, maximum)
	for i in range(hearts_container.get_child_count()):
		var pip := hearts_container.get_child(i) as ColorRect
		pip.color = FULL_COLOR if i < _filled_count else EMPTY_COLOR

func get_filled_hearts_count() -> int:
	return _filled_count

func show_boss_bar(boss_name: String, current: int, maximum: int) -> void:
	boss_name_label.text = boss_name
	boss_health_bar.max_value = maxi(maximum, 1)
	boss_health_bar.value = clampi(current, 0, maximum)
	boss_bar_container.visible = true

func update_boss_health(current: int, maximum: int) -> void:
	boss_health_bar.max_value = maxi(maximum, 1)
	boss_health_bar.value = clampi(current, 0, maximum)

func hide_boss_bar() -> void:
	boss_bar_container.visible = false

func is_boss_bar_visible() -> bool:
	return boss_bar_container.visible

func show_victory() -> void:
	victory_banner.visible = true

func hide_victory() -> void:
	victory_banner.visible = false

func is_victory_visible() -> bool:
	return victory_banner.visible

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
