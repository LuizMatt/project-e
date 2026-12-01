extends SceneTree

var failures: int = 0

func _assert(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failures += 1

func _initialize() -> void:
	var Room04Scene: PackedScene = load("res://scenes/rooms/room_04_boss.tscn")
	_assert(Room04Scene != null, "room_04_boss.tscn should load")
	if failures > 0:
		quit(1)
		return

	var gm := root.get_node("GameManager")
	gm.reset_run()

	var room := Room04Scene.instantiate() as BossRoom
	root.add_child(room)
	await process_frame

	var boss := room.boss
	var hud := room.hud
	_assert(boss != null, "BossRoom must contain CastleBoss")
	_assert(boss.current_state == CastleBoss.BossState.INACTIVE, "Boss should start INACTIVE before trigger")
	_assert(hud.is_boss_bar_visible() == false, "Boss health bar should be hidden before fight starts")
	_assert(room.arena_gate.visible == false, "ArenaGate should start open/hidden")

	# Start boss fight
	room.start_boss_fight()
	await process_frame
	_assert(room.fight_started == true, "fight_started should be true")
	_assert(room.arena_gate.visible == true, "ArenaGate should close/become visible when fight starts")
	_assert(hud.is_boss_bar_visible() == true, "Boss health bar should be visible when fight starts")
	_assert(boss.current_state == CastleBoss.BossState.IDLE_COOLDOWN, "Boss should enter IDLE_COOLDOWN upon activation")

	# Advance past cooldown to trigger Phase 1 first attack (CHARGE_DASH)
	for _i in range(30):
		boss._physics_process(0.02)
	_assert(boss.current_state == CastleBoss.BossState.CHARGE_DASH, "Boss should enter CHARGE_DASH in Phase 1")

	# Trigger Phase 2 transition by bringing HP to 50% (8/16)
	var phases_emitted: Array[int] = []
	boss.phase_changed.connect(func(p: int) -> void: phases_emitted.append(p))

	boss.health_component.take_damage(8, Vector2.RIGHT)
	_assert(boss.phase == 2, "Boss should enter Phase 2 at 50% HP")
	_assert(boss.current_state == CastleBoss.BossState.PHASE_TRANSITION, "Boss should enter PHASE_TRANSITION state")
	_assert(boss.health_component.is_invincible == true, "Boss should be temporarily invincible during PHASE_TRANSITION")
	_assert(phases_emitted.size() == 1 and phases_emitted[0] == 2, "phase_changed(2) should emit once")

	# Test PROJECTILE_FAN spawns 3 EnemyProjectiles
	var fan := boss.fire_projectile_fan()
	_assert(fan.size() == 3, "fire_projectile_fan should spawn 3 projectiles")
	for proj in fan:
		_assert(proj is EnemyProjectile, "Each fan shot must be an EnemyProjectile")

	# End invincibility and defeat boss
	boss.health_component._process(1.0)
	_assert(boss.health_component.is_invincible == false, "Boss invincibility should expire after phase transition")

	var victory_emitted: Array[bool] = []
	gm.victory_achieved.connect(func() -> void: victory_emitted.append(true))

	boss.health_component.take_damage(8, Vector2.RIGHT)
	await process_frame

	_assert(boss.current_state == CastleBoss.BossState.DEAD, "Boss should enter DEAD state at 0 HP")
	_assert(room.fight_won == true, "BossRoom fight_won should be true")
	_assert(hud.is_boss_bar_visible() == false, "Boss health bar should hide on victory")
	_assert(hud.is_victory_visible() == true, "HUD victory banner should be shown on boss defeat")
	_assert(room.arena_gate.visible == false, "ArenaGate should reopen after boss defeat")
	_assert(gm.has_victory == true and victory_emitted.size() == 1, "GameManager.victory_achieved should fire once")

	gm.reset_run()

	if failures == 0:
		print("PASS: test_boss")
		quit(0)
	else:
		quit(1)
