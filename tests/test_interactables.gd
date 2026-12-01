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

	# 3. Checkpoint: salva no GameManager e cura vida cheia (uma única vez)
	_assert(cp.collision_layer == 128 and cp.collision_mask == 2, "Checkpoint must be interactables (128) -> player (2)")
	player.health_component._process(1.0)
	player.health_component.take_damage(2, Vector2.LEFT)
	_assert(player.health_component.current_health == 2, "Player should be at 2 HP before checkpoint")

	var cp_signal_count := [0]
	var on_cp_updated := func(_id: String, _pos: Vector2) -> void:
		cp_signal_count[0] += 1
	gm.checkpoint_updated.connect(on_cp_updated)

	cp._on_body_entered(player)
	_assert(cp.is_activated == true, "Checkpoint should mark is_activated = true")
	_assert(player.health_component.current_health == 4, "Checkpoint should heal player to max health")
	_assert(gm.has_checkpoint == true and gm.checkpoint_id == "cp_test", "Checkpoint should register itself in GameManager")
	_assert(gm.checkpoint_position.is_equal_approx(Vector2(420, 200)), "GameManager should store checkpoint global_position")
	_assert(cp_signal_count[0] == 1, "Checkpoint should emit checkpoint_updated once on first activation")

	# Reentrar no checkpoint já ativado não deve curar novamente nem reemitir checkpoint_updated
	player.health_component._process(1.0)
	player.health_component.take_damage(2, Vector2.LEFT)
	_assert(player.health_component.current_health == 2, "Player should be at 2 HP before re-entering activated checkpoint")
	cp._on_body_entered(player)
	_assert(player.health_component.current_health == 2, "Activated checkpoint must NOT heal player a second time")
	_assert(cp_signal_count[0] == 1, "Activated checkpoint must NOT re-emit checkpoint_updated on re-touch")
	gm.checkpoint_updated.disconnect(on_cp_updated)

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

	# 5. Contato real em physics_frame com espinhos no chão (não sobrescrever last_safe_position)
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	floor_body.position = Vector2(200, 600)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(600, 32)
	floor_shape.shape = floor_rect
	floor_body.add_child(floor_shape)
	root.add_child(floor_body)

	var phys_spikes := SpikesScene.instantiate() as HitboxComponent
	phys_spikes.global_position = Vector2(260, 576)
	root.add_child(phys_spikes)

	var phys_player := PlayerScene.instantiate() as Player
	phys_player.global_position = Vector2(160, 569)
	root.add_child(phys_player)

	for _i in 15:
		await physics_frame
		if phys_player.is_on_floor():
			break
	_assert(phys_player.is_on_floor(), "Physics test player should stand on floor")

	# Permanece em solo seguro por > 0.25s antes de caminhar até os espinhos
	for _i in 18:
		await physics_frame

	Input.action_press("move_right")
	for _i in 60:
		await physics_frame
		if phys_player.health_component.current_health < 4:
			break
	Input.action_release("move_right")
	await physics_frame
	await physics_frame

	_assert(phys_player.health_component.current_health == 3, "Walking into spikes across physics frames should deal 1 damage (4 -> 3)")
	_assert(phys_player.global_position.x < phys_spikes.global_position.x - 28.0, "Player must teleport safely outside spikes, not onto spike coordinates")
	_assert(not phys_player._is_overlapping_hazard(), "Player must not remain overlapping hazard after teleport")

	# 6. Dano letal em espinhos: morre (0 HP) e NÃO teleporta para last_safe_position
	phys_player.health_component._process(1.0)
	phys_player.health_component.take_damage(2, Vector2.LEFT)
	for _i in 20:
		await physics_frame
		if phys_player.current_state != Player.State.HURT:
			break
	phys_player.health_component._process(1.0)
	_assert(phys_player.health_component.current_health == 1, "Player should have 1 HP before lethal spike test")

	var safe_spot := Vector2(140, 569)
	phys_player.set_safe_position(safe_spot)
	phys_player.global_position = Vector2(210, 569)
	await physics_frame

	Input.action_press("move_right")
	for _i in 30:
		await physics_frame
		if phys_player.health_component.current_health == 0:
			break
	Input.action_release("move_right")
	await physics_frame
	await physics_frame

	_assert(phys_player.health_component.current_health == 0, "Lethal spike hit should reduce HP to 0")
	_assert(phys_player.current_state == Player.State.DEAD, "Lethal spike hit should transition player to State.DEAD")
	_assert(not phys_player.global_position.is_equal_approx(safe_spot) and phys_player.global_position.x > 200.0, "Dead player must NOT be teleported back to last_safe_position on lethal spike hit")

	if failures == 0:
		print("PASS: test_interactables")
		quit(0)
	else:
		quit(1)
