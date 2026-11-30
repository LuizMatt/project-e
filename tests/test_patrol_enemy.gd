extends SceneTree

var failures: int = 0

func _assert(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failures += 1

func _initialize() -> void:
	var EnemyScene: PackedScene = load("res://scenes/enemies/patrol_enemy.tscn")
	_assert(EnemyScene != null, "patrol_enemy.tscn should load")

	var enemy := EnemyScene.instantiate()
	root.add_child(enemy)
	await process_frame

	var health := enemy.get_node_or_null("HealthComponent") as HealthComponent
	var hurtbox := enemy.get_node_or_null("Hurtbox") as HurtboxComponent
	var contact_hitbox := enemy.get_node_or_null("ContactHitbox") as HitboxComponent

	_assert(health != null, "patrol_enemy must have a HealthComponent")
	_assert(hurtbox != null, "patrol_enemy must have a HurtboxComponent")
	_assert(contact_hitbox != null, "patrol_enemy must have a ContactHitbox (HitboxComponent)")

	if failures == 0:
		_assert(health.current_health == 3, "patrol_enemy should start with 3 HP")
		_assert(hurtbox.collision_layer == 16 and hurtbox.collision_mask == 8, "Hurtbox must be layer 5 (16) and mask 4 (8)")
		_assert(contact_hitbox.collision_layer == 32 and contact_hitbox.collision_mask == 64, "ContactHitbox must be layer 6 (32) and mask 7 (64)")

		var sword := HitboxComponent.new()
		sword.damage = 1
		sword.global_position = enemy.global_position + Vector2(-20, 0)
		root.add_child(sword)

		hurtbox._on_area_entered(sword)
		_assert(health.current_health == 2, "patrol_enemy should lose 1 HP when hit by player HitboxComponent")
		_assert(enemy.knockback.x > 0.0, "patrol_enemy should receive rightward knockback when hit from the left")

	if failures == 0:
		print("PASS: test_patrol_enemy")
		quit(0)
	else:
		quit(1)
