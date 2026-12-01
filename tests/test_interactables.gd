extends SceneTree

var failures: int = 0

func _assert(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failures += 1

func _initialize() -> void:
	var PlayerScene: PackedScene = load("res://scenes/player/player.tscn")
	var SpikesScene: PackedScene = load("res://scenes/interactables/spikes.tscn")
	var PickupScene: PackedScene = load("res://scenes/interactables/health_pickup.tscn")
	var CheckpointScene: PackedScene = load("res://scenes/interactables/checkpoint.tscn")

	_assert(SpikesScene != null, "spikes.tscn should load")
	_assert(PickupScene != null, "health_pickup.tscn should load")
	_assert(CheckpointScene != null, "checkpoint.tscn should load")
	if failures > 0:
		quit(1)
		return

	var gm := root.get_node("GameManager")
	gm.reset_run()

	var player := PlayerScene.instantiate() as Player
	player.global_position = Vector2(100, 200)
	root.add_child(player)

	var spikes := SpikesScene.instantiate() as HitboxComponent
	spikes.global_position = Vector2(260, 260)
	root.add_child(spikes)

	var pickup := PickupScene.instantiate() as HealthPickup
	pickup.global_position = Vector2(300, 200)
	root.add_child(pickup)

	var cp := CheckpointScene.instantiate() as Checkpoint
	cp.checkpoint_id = "cp_test"
	cp.global_position = Vector2(420, 200)
	root.add_child(cp)
	await process_frame

	# 1. Espinhos: is_hazard = true, dano = 1, devolve player para last_safe_position
	_assert(spikes.is_hazard == true, "Spikes must have is_hazard = true")
	_assert(spikes.collision_layer == 32 and spikes.collision_mask == 64, "Spikes must be enemy_hitbox (32) -> player_hurtbox (64)")

	player.last_safe_position = Vector2(120, 180)
	player.global_position = Vector2(260, 250)
	var player_hurtbox := player.get_node("Hurtbox") as HurtboxComponent
	player_hurtbox._on_area_entered(spikes)
	_assert(player.health_component.current_health == 3, "Spikes should deal 1 damage (4 -> 3)")
	_assert(player.global_position.is_equal_approx(Vector2(120, 180)), "Player should teleport back to last_safe_position after hitting spikes")

	# 2. Item de cura: restaura +1 HP e se consome
	_assert(pickup.collision_layer == 128 and pickup.collision_mask == 2, "HealthPickup must be interactables (128) -> player (2)")
	pickup._on_body_entered(player)
	_assert(player.health_component.current_health == 4, "HealthPickup should heal player back to 4 HP")
	_assert(pickup.is_queued_for_deletion(), "HealthPickup should queue_free after healing")

	# Item de cura não deve ser consumido com vida cheia
	var pickup2 := PickupScene.instantiate() as HealthPickup
	root.add_child(pickup2)
	await process_frame
	pickup2._on_body_entered(player)
	_assert(not pickup2.is_queued_for_deletion(), "HealthPickup must not be consumed when player is at full health")

	# 3. Checkpoint: salva no GameManager e cura vida cheia
	_assert(cp.collision_layer == 128 and cp.collision_mask == 2, "Checkpoint must be interactables (128) -> player (2)")
	player.health_component._process(1.0)
	player.health_component.take_damage(2, Vector2.LEFT)
	_assert(player.health_component.current_health == 2, "Player should be at 2 HP before checkpoint")

	cp._on_body_entered(player)
	_assert(cp.is_activated == true, "Checkpoint should mark is_activated = true")
	_assert(player.health_component.current_health == 4, "Checkpoint should heal player to max health")
	_assert(gm.has_checkpoint == true and gm.checkpoint_id == "cp_test", "Checkpoint should register itself in GameManager")
	_assert(gm.checkpoint_position.is_equal_approx(Vector2(420, 200)), "GameManager should store checkpoint global_position")

	# 4. Jogador morto não deve consumir HealthPickup nem ativar Checkpoint
	gm.reset_run()
	var cp2 := CheckpointScene.instantiate() as Checkpoint
	cp2.checkpoint_id = "cp_dead"
	cp2.global_position = Vector2(520, 200)
	root.add_child(cp2)
	await process_frame

	player.health_component._process(1.0)
	player.health_component.take_damage(4, Vector2.LEFT)
	_assert(player.health_component.current_health == 0, "Player should be dead (0 HP) for dead-player interactable test")

	pickup2._on_body_entered(player)
	_assert(not pickup2.is_queued_for_deletion(), "Dead player must not consume HealthPickup")
	_assert(player.health_component.current_health == 0, "Dead player must remain at 0 HP after touching HealthPickup")

	cp2._on_body_entered(player)
	_assert(cp2.is_activated == false, "Dead player must not activate Checkpoint")
	_assert(gm.has_checkpoint == false, "Dead player must not register Checkpoint in GameManager")

	if failures == 0:
		print("PASS: test_interactables")
		quit(0)
	else:
		quit(1)
