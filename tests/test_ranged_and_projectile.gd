extends SceneTree

var failures: int = 0

func _assert(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failures += 1

func _initialize() -> void:
	var ProjectileScene: PackedScene = load("res://scenes/projectiles/enemy_projectile.tscn")
	var RangedScene: PackedScene = load("res://scenes/enemies/ranged_enemy.tscn")

	_assert(ProjectileScene != null, "enemy_projectile.tscn should load")
	_assert(RangedScene != null, "ranged_enemy.tscn should load")
	if failures > 0:
		quit(1)
		return

	# 1. Teste isolado do projétil
	var proj := ProjectileScene.instantiate() as EnemyProjectile
	root.add_child(proj)
	await process_frame

	_assert(proj is HitboxComponent, "EnemyProjectile must extend HitboxComponent")
	_assert(proj.collision_layer == 32, "EnemyProjectile layer must be enemy_hitbox (32)")
	_assert(proj.collision_mask == 65, "EnemyProjectile mask must include world (1) + player_hurtbox (64) = 65")

	var start_x := proj.global_position.x
	proj.launch(Vector2.RIGHT)
	proj._physics_process(0.1)
	_assert(proj.global_position.x > start_x + 10.0, "EnemyProjectile should move right when launched right")

	# Destruição ao colidir com parede (StaticBody2D)
	var wall := StaticBody2D.new()
	root.add_child(wall)
	proj._on_body_entered(wall)
	_assert(proj.is_queued_for_deletion(), "EnemyProjectile should queue_free on wall impact")

	# 2. Teste do RangedEnemy (telegrafia + disparo)
	var arena := Node2D.new()
	root.add_child(arena)

	var ranged := RangedScene.instantiate() as RangedEnemy
	ranged.global_position = Vector2(200, 100)
	arena.add_child(ranged)

	var dummy_player := Node2D.new()
	dummy_player.global_position = Vector2(80, 100)
	arena.add_child(dummy_player)
	await process_frame

	_assert(ranged is BaseEnemy, "RangedEnemy must inherit BaseEnemy")
	ranged.set_target(dummy_player)
	ranged._process_ai(0.016)
	_assert(ranged.ranged_state == ranged.RangedState.TELEGRAPH, "RangedEnemy should enter TELEGRAPH when target is in range")
	_assert(ranged.facing_dir < 0.0, "RangedEnemy should face left toward player on the left")

	var children_before := arena.get_child_count()
	ranged._process_ai(ranged.charge_duration + 0.01)
	_assert(ranged.ranged_state == ranged.RangedState.COOLDOWN, "RangedEnemy should enter COOLDOWN after firing")
	_assert(arena.get_child_count() == children_before + 1, "RangedEnemy should spawn 1 EnemyProjectile in parent scene")

	if failures == 0:
		print("PASS: test_ranged_and_projectile")
		quit(0)
	else:
		quit(1)
