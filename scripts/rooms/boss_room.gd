class_name BossRoom
extends BaseRoom

@onready var boss: CastleBoss = $CastleBoss
@onready var boss_trigger: Area2D = $BossTrigger
@onready var arena_gate: StaticBody2D = $ArenaGate
@onready var arena_gate_collision: CollisionShape2D = $ArenaGate/CollisionShape2D

var fight_started: bool = false
var fight_won: bool = false

func _on_room_ready() -> void:
	arena_gate.visible = false
	arena_gate_collision.disabled = true
	boss_trigger.body_entered.connect(_on_boss_trigger_entered)
	boss.boss_health_changed.connect(_on_boss_health_changed)
	boss.boss_defeated.connect(_on_boss_defeated)

func _on_boss_trigger_entered(body: Node2D) -> void:
	if fight_started or not (body is Player):
		return
	start_boss_fight()

func start_boss_fight() -> void:
	if fight_started:
		return
	fight_started = true
	arena_gate.visible = true
	arena_gate_collision.set_deferred("disabled", false)
	boss_trigger.set_deferred("monitoring", false)
	hud.show_boss_bar(boss.boss_name, boss.health_component.current_health, boss.health_component.max_health)
	boss.activate(player)

func _on_boss_health_changed(current: int, maximum: int) -> void:
	if fight_started and not fight_won:
		hud.update_boss_health(current, maximum)

func _on_boss_defeated() -> void:
	fight_won = true
	hud.hide_boss_bar()
	arena_gate.visible = false
	arena_gate_collision.set_deferred("disabled", true)
	var gm := _get_game_manager()
	if gm != null:
		gm.trigger_victory()
	hud.show_victory()
