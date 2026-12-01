extends SceneTree

var failures: int = 0

func _assert(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failures += 1

func _initialize() -> void:
	var EnemyScene: PackedScene = load("res://scenes/enemies/patrol_enemy.tscn")
	_assert(EnemyScene != null, "patrol_enemy.tscn should load")
	if failures > 0:
		quit(1)
		return

	var enemy := EnemyScene.instantiate()
	root.add_child(enemy)
	await process_frame

	_assert(enemy is BaseEnemy, "patrol_enemy must inherit from BaseEnemy")

	var health := enemy.get_node_or_null("HealthComponent") as HealthComponent
	var hurtbox := enemy.get_node_or_null("Hurtbox") as HurtboxComponent
	var contact_hitbox := enemy.get_node_or_null("ContactHitbox") as HitboxComponent
	var player_detector := enemy.get_node_or_null("PlayerDetector") as RayCast2D

	_assert(health != null, "patrol_enemy must have a HealthComponent")
	_assert(hurtbox != null, "patrol_enemy must have a HurtboxComponent")
	_assert(contact_hitbox != null, "patrol_enemy must have a ContactHitbox (HitboxComponent)")
	_assert(player_detector != null, "patrol_enemy must have a PlayerDetector RayCast2D")

	if failures == 0:
		_assert(health.current_health == 3, "patrol_enemy should start with 3 HP")
		_assert(hurtbox.collision_layer == 16 and hurtbox.collision_mask == 8, "Hurtbox must be layer 5 (16) and mask 4 (8)")
		_assert(contact_hitbox.collision_layer == 32 and contact_hitbox.collision_mask == 64, "ContactHitbox must be layer 6 (32) and mask 7 (64)")
		_assert(player_detector.collision_mask == 2, "PlayerDetector must scan layer 2 (player)")

		# Teste de investida (WINDUP -> LUNGE -> COOLDOWN -> PATROL)
		enemy.start_lunge_windup()
		_assert(enemy.patrol_state == enemy.PatrolState.WINDUP, "Should enter WINDUP state when player detected")
		enemy._process_ai(enemy.windup_duration + 0.01)
		_assert(enemy.patrol_state == enemy.PatrolState.LUNGE, "Should transition from WINDUP to LUNGE")
		enemy._process_ai(0.05)
		_assert(absf(enemy.velocity.x) >= enemy.lunge_speed - 1.0, "Should move at lunge_speed during LUNGE")
		enemy._process_ai(enemy.lunge_duration + 0.01)
		_assert(enemy.patrol_state == enemy.PatrolState.COOLDOWN, "Should transition from LUNGE to COOLDOWN")
		enemy._process_ai(enemy.lunge_cooldown + 0.01)
		_assert(enemy.patrol_state == enemy.PatrolState.PATROL, "Should return to PATROL after COOLDOWN")

		# Teste de dano e knockback herdado de BaseEnemy
		var sword := HitboxComponent.new()
		sword.damage = 1
		sword.global_position = enemy.global_position + Vector2(-20, 0)
		root.add_child(sword)

		hurtbox._on_area_entered(sword)
		_assert(health.current_health == 2, "patrol_enemy should lose 1 HP when hit by player HitboxComponent")
		_assert(enemy.knockback.x > 0.0, "patrol_enemy should receive rightward knockback when hit from the left")
		_assert(enemy._flash_tween != null and enemy._flash_tween.is_running(), "Non-lethal damage should start damage flash tween")

		# Teste de morte durante flash ativo: flash tween deve ser encerrado e nao reiniciar
		health.is_invincible = false
		health.take_damage(2, Vector2.RIGHT)
		_assert(enemy.is_dying, "Lethal damage should set is_dying = true")
		_assert(enemy._flash_tween == null or not enemy._flash_tween.is_running(), "Lethal damage must kill any active flash tween instead of racing death fade")

	if failures == 0:
		print("PASS: test_patrol_enemy")
		quit(0)
	else:
		quit(1)
