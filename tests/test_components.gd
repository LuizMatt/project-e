extends SceneTree

var failures: int = 0

func _assert(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failures += 1

func _initialize() -> void:
	var HealthScript := load("res://scripts/components/health_component.gd")
	var HitboxScript := load("res://scripts/components/hitbox_component.gd")
	var HurtboxScript := load("res://scripts/components/hurtbox_component.gd")

	_assert(HealthScript != null, "HealthComponent script should exist")
	_assert(HitboxScript != null, "HitboxComponent script should exist")
	_assert(HurtboxScript != null, "HurtboxComponent script should exist")
	if failures > 0:
		quit(1)
		return

	# 1. Teste de HealthComponent isolado (dano, i-frames, cura e morte)
	var host := Node2D.new()
	root.add_child(host)
	await process_frame

	var health: Node = HealthScript.new()
	health.max_health = 4
	health.invincibility_duration = 0.2
	host.add_child(health)

	var died_count: Array[int] = [0]
	health.died.connect(func() -> void: died_count[0] += 1)

	_assert(health.current_health == 4, "Initial health should equal max_health (4)")

	health.take_damage(1, Vector2.RIGHT)
	_assert(health.current_health == 3, "Health should drop to 3 after 1 damage")
	_assert(health.is_invincible == true, "Should become invincible when invincibility_duration > 0")

	# Dano ignorado durante invencibilidade
	health.take_damage(2, Vector2.RIGHT)
	_assert(health.current_health == 3, "Damage during invincibility must be ignored")

	# Cura limitada a max_health
	health.heal(5)
	_assert(health.current_health == 4, "Heal should clamp at max_health (4)")

	# Expirar invencibilidade manualmente via avanço de processo
	health._process(0.25)
	_assert(health.is_invincible == false, "Invincibility should expire after duration")

	# Dano letal
	health.take_damage(10, Vector2.LEFT)
	_assert(health.current_health == 0, "Health should clamp at 0 on lethal damage")
	_assert(died_count[0] == 1, "died signal should emit exactly once")

	# 2. Teste de integração Hitbox -> Hurtbox -> HealthComponent
	var health2: Node = HealthScript.new()
	health2.max_health = 3
	health2.invincibility_duration = 0.0
	host.add_child(health2)

	var hurtbox: Area2D = HurtboxScript.new()
	hurtbox.health_component = health2
	hurtbox.global_position = Vector2(100, 0)
	host.add_child(hurtbox)

	var hitbox: Area2D = HitboxScript.new()
	hitbox.damage = 2
	hitbox.is_hazard = true
	hitbox.global_position = Vector2(80, 0)
	host.add_child(hitbox)

	var hazard_triggered: Array[bool] = [false]
	hurtbox.hazard_hit.connect(func(_hb: Area2D) -> void: hazard_triggered[0] = true)

	hurtbox._on_area_entered(hitbox)
	_assert(health2.current_health == 1, "Hurtbox should forward hitbox.damage (2) to HealthComponent")
	_assert(hazard_triggered[0] == true, "Hurtbox should emit hazard_hit when hitbox.is_hazard is true")

	if failures == 0:
		print("PASS: test_components")
		quit(0)
	else:
		quit(1)
