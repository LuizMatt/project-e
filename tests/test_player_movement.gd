extends SceneTree

var failures: int = 0

func _assert(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failures += 1

func _initialize() -> void:
	var PlayerScene: PackedScene = load("res://scenes/player/player.tscn")
	_assert(PlayerScene != null, "player.tscn should load")

	var player := PlayerScene.instantiate()
	root.add_child(player)
	await process_frame

	var health := player.get_node_or_null("HealthComponent") as HealthComponent
	var hurtbox := player.get_node_or_null("Hurtbox") as HurtboxComponent
	var attack_hitbox := player.get_node_or_null("AttackHitbox") as HitboxComponent

	_assert(health != null and health.max_health == 4, "Player must have HealthComponent with 4 max HP")
	_assert(hurtbox != null and hurtbox.collision_layer == 64 and hurtbox.collision_mask == 32, "Player Hurtbox must be layer 7 (64) and mask 6 (32)")
	_assert(attack_hitbox != null and attack_hitbox.collision_layer == 8 and attack_hitbox.collision_mask == 16, "Player AttackHitbox must be HitboxComponent on layer 4 (8) and mask 5 (16)")
	if failures > 0:
		quit(1)
		return

	# 1. Coyote Time: permite pulo logo após sair do chão (coyote_timer > 0)
	player._coyote_timer = 0.08
	player._jump_buffer_timer = 0.08
	var jumped: bool = player.try_consume_buffered_jump()
	_assert(jumped == true and player.velocity.y == player.jump_velocity, "Coyote + Jump Buffer should trigger jump")
	_assert(player._coyote_timer == 0.0 and player._jump_buffer_timer == 0.0, "Jump should consume coyote and jump buffer timers")

	# 2. Corte variável de pulo
	var full_jump_vy: float = player.velocity.y
	player.cut_jump()
	_assert(player.velocity.y > full_jump_vy and player.velocity.y < 0.0, "Releasing jump early should cut upward velocity")

	# 3. Dash com i-frames e consumo de air dash
	player._can_air_dash = true
	player._dash_cooldown_timer = 0.0
	player.facing_dir = 1.0
	var dashed: bool = player.try_start_dash()
	_assert(dashed == true and player.current_state == player.State.DASH, "Dash should enter State.DASH")
	_assert(health.is_invincible == true, "Dash must grant temporary invincibility (i-frames)")
	_assert(is_equal_approx(player.velocity.x, player.dash_speed) and is_equal_approx(player.velocity.y, 0.0), "Dash velocity should be horizontal with zero vertical gravity")

	# 4. Combo de ataque e dano recebido (HURT + DEAD)
	player._end_dash()
	health._process(1.0) # limpa i-frames do dash
	player.start_attack()
	_assert(attack_hitbox.get_node("CollisionShape2D").disabled == false, "Attack should enable AttackHitbox shape")

	health.take_damage(1, Vector2.LEFT)
	_assert(health.current_health == 3, "Player HP should drop to 3")
	_assert(player.current_state == player.State.HURT, "Player should enter State.HURT on damage")
	_assert(health.is_invincible == true, "Player should gain post-hit i-frames")

	health._process(1.0)
	health.take_damage(3, Vector2.LEFT)
	_assert(player.current_state == player.State.DEAD, "Player should enter State.DEAD at 0 HP")

	if failures == 0:
		print("PASS: test_player_movement")
		quit(0)
	else:
		quit(1)
