extends SceneTree

var failures: int = 0

func _assert(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failures += 1

func _initialize() -> void:
	var FlyingScene: PackedScene = load("res://scenes/enemies/flying_enemy.tscn")
	_assert(FlyingScene != null, "flying_enemy.tscn should load")
	if failures > 0:
		quit(1)
		return

	var enemy := FlyingScene.instantiate() as FlyingEnemy
	enemy.global_position = Vector2(300, 120)
	root.add_child(enemy)
	await process_frame

	_assert(enemy is BaseEnemy, "FlyingEnemy must inherit BaseEnemy")
	_assert(enemy.uses_gravity == false, "FlyingEnemy must have uses_gravity = false")
	_assert(enemy.home_position.is_equal_approx(Vector2(300, 120)), "home_position should capture initial spawn position")

	# 1. Hover não cai com gravidade
	enemy._physics_process(0.1)
	_assert(absf(enemy.global_position.y - 120.0) < 25.0, "FlyingEnemy should hover near home_position without falling")

	# 2. Rasante (SWOOP) avança em direção ao alvo
	enemy.start_swoop_toward(Vector2(200, 220))
	_assert(enemy.fly_state == enemy.FlyState.SWOOP, "Should enter SWOOP state")
	enemy._process_ai(0.05)
	_assert(enemy.velocity.x < 0.0 and enemy.velocity.y > 0.0, "Velocity should point toward bottom-left target during SWOOP")

	# 3. Após duração do swoop, entra em RETURN
	enemy._process_ai(enemy.swoop_duration + 0.01)
	_assert(enemy.fly_state == enemy.FlyState.RETURN, "Should transition to RETURN after swoop_duration")

	# 4. Ao chegar perto de home_position, volta para HOVER
	enemy.global_position = enemy.home_position
	enemy._process_ai(0.016)
	_assert(enemy.fly_state == enemy.FlyState.HOVER, "Should return to HOVER upon reaching home_position")

	if failures == 0:
		print("PASS: test_flying_enemy")
		quit(0)
	else:
		quit(1)
