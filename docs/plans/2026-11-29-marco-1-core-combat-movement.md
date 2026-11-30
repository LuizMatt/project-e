# Marco 1 — Fundação Modular, Movimento Ágil & Combate Core Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Estruturar os componentes modulares de combate (`HealthComponent`, `HitboxComponent`, `HurtboxComponent`), a máquina de estados ágil do Player (pulo variável, *Coyote Time*, *Jump Buffer*, `Dash` no `Shift` com *i-frames*, combo de 2 golpes + ataque aéreo, dano/morte), o inimigo terrestre genérico (`patrol_enemy`) com dano bilateral e a HUD de 4 pontos de vida.

**Architecture:** Composição de nós reutilizáveis no Godot 4.7 comunicando-se exclusivamente por sinais ("sinal para cima, chamada para baixo"), desacoplando lógica de vida/dano dos corpos físicos (`CharacterBody2D`). O Player e os inimigos colidem fisicamente apenas com a camada `world` (`1`), enquanto ataques e dano de contato ocorrem entre pares dedicados de `HitboxComponent` e `HurtboxComponent`.

**Tech Stack:** Godot Engine 4.7 (`GDScript` estaticamente tipado), testes automatizados headless via `SceneTree` (`Godot_v4.7.2-stable_win64.exe --headless`).

## Global Constraints

- Engine alvo: Godot `4.7`, resolução base `640x360`, stretch mode `canvas_items`, filtro de textura `Nearest` (`default_texture_filter=0`).
- Nomenclatura de inimigos 100% genérica por comportamento (`patrol_enemy`, sem nomes temáticos nichados).
- Camadas de física 2D obrigatórias: `1=world (bit 1)`, `2=player (bit 2)`, `3=enemy (bit 4)`, `4=player_hitbox (bit 8)`, `5=enemy_hurtbox (bit 16)`, `6=enemy_hitbox (bit 32)`, `7=player_hurtbox (bit 64)`, `8=interactables (bit 128)`.
- Mapeamento de teclas obrigatório: `A` (`move_left`), `D` (`move_right`), `Espaço` (`jump`), `Shift` (`dash`), `Clique Esquerdo` (`attack`), `E` (`interact`), `Esc` (`pause`).
- Alterações de estado de colisão dentro de callbacks físicos (`area_entered`, `died`) devem usar `set_deferred`.
- Executável CLI do Godot neste ambiente Windows: `"C:\Users\luizm\Desktop\Godot_v4.7.2-stable_win64.exe"`.

---

## Mapa de Arquivos do Marco 1

- **Configuração:**
  - Modificar: `project.godot` (camadas de física 1–8, inputs `dash`, `interact`, `pause`, caminho atualizado da `main_scene`).
- **Componentes (`scripts/components/`):**
  - Criar: `scripts/components/health_component.gd` (vida atual/máxima, cura, dano, *i-frames* temporários e sinais).
  - Criar: `scripts/components/hitbox_component.gd` (`Area2D` ofensiva com `damage`, `knockback_force`, `is_hazard`).
  - Criar: `scripts/components/hurtbox_component.gd` (`Area2D` defensiva ligada a um `HealthComponent`, com re-checagem pós-*i-frames*).
- **Inimigo Genérico (`scripts/enemies/`, `scenes/enemies/`):**
  - Criar (migrado de `scripts/enemy.gd`): `scripts/enemies/patrol_enemy.gd`
  - Criar (migrado de `scenes/enemy.tscn`): `scenes/enemies/patrol_enemy.tscn`
  - Remover antigos: `scripts/enemy.gd`, `scripts/enemy.gd.uid`, `scenes/enemy.tscn`
- **Jogador (`scripts/player/`, `scenes/player/`):**
  - Criar (migrado de `scripts/player.gd`): `scripts/player/player.gd`
  - Criar (migrado de `scenes/player.tscn`): `scenes/player/player.tscn`
  - Remover antigos: `scripts/player.gd`, `scripts/player.gd.uid`, `scenes/player.tscn` (e eventuais cópias soltas na raiz `player.tscn` / `world.tscn` não rastreadas).
- **UI e Sala de Testes (`scripts/ui/`, `scenes/ui/`, `scripts/rooms/`, `scenes/rooms/`):**
  - Criar: `scripts/ui/hud.gd` e `scenes/ui/hud.tscn` (exibição reativa dos 4 pontos de vida).
  - Criar: `scripts/rooms/world.gd` e `scenes/rooms/world.tscn` (migrado de `scenes/world.tscn`, conectando Player + HUD + `patrol_enemy`).
  - Remover antigo: `scenes/world.tscn`.
- **Testes Automatizados Headless (`tests/`):**
  - Criar: `tests/test_components.gd`
  - Criar: `tests/test_patrol_enemy.gd`
  - Criar: `tests/test_player_movement.gd`
  - Criar: `tests/test_hud_and_world.gd`

---

### Task 1: Configuração do Projeto e Organização de Pastas Genéricas

**Files:**
- Modify: `project.godot`
- Create: `scripts/player/player.gd`
- Create: `scenes/player/player.tscn`
- Create: `scripts/enemies/patrol_enemy.gd`
- Create: `scenes/enemies/patrol_enemy.tscn`
- Create: `scenes/rooms/world.tscn`
- Delete: `scripts/player.gd`, `scripts/player.gd.uid`, `scenes/player.tscn`, `scripts/enemy.gd`, `scripts/enemy.gd.uid`, `scenes/enemy.tscn`, `scenes/world.tscn` (e duplicatas não rastreadas `player.tscn` / `world.tscn` na raiz se existirem)

**Interfaces:**
- Consumes: Arquivos atuais do protótipo inicial.
- Produces:
  - Input actions registradas no `InputMap`: `move_left`, `move_right`, `jump`, `dash`, `attack`, `interact`, `pause`.
  - Camadas físicas nomeadas 1 a 8 em `project.godot`.
  - Caminhos canônicos: `res://scenes/player/player.tscn`, `res://scenes/enemies/patrol_enemy.tscn`, `res://scenes/rooms/world.tscn`.

- [ ] **Step 1: Atualizar `project.godot` com inputs completos, camadas 1–8 e caminho da cena principal**

Substituir o conteúdo de `project.godot` por:

```ini
; Engine configuration file.
; It's best edited using the editor UI and not directly,
; since the parameters that go here are not all obvious.
;
; Format:
;   [section] ; section goes between []
;   param=value ; assign values to parameters

config_version=5

[application]

config/name="project-e"
run/main_scene="res://scenes/rooms/world.tscn"
config/features=PackedStringArray("4.7", "Forward Plus")
config/icon="res://assets/icons/icon.svg"

[display]

window/size/viewport_width=640
window/size/viewport_height=360
window/stretch/mode="canvas_items"

[input]

move_left={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":65,"key_label":0,"unicode":97,"location":0,"echo":false,"script":null)
]
}
move_right={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":68,"key_label":0,"unicode":100,"location":0,"echo":false,"script":null)
]
}
jump={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":32,"key_label":0,"unicode":32,"location":0,"echo":false,"script":null)
]
}
dash={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":4194325,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
]
}
attack={
"deadzone": 0.2,
"events": [Object(InputEventMouseButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"button_mask":0,"position":Vector2(0, 0),"global_position":Vector2(0, 0),"factor":1.0,"button_index":1,"canceled":false,"pressed":false,"double_click":false,"script":null)
]
}
interact={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":69,"key_label":0,"unicode":101,"location":0,"echo":false,"script":null)
]
}
pause={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":4194305,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
]
}

[layer_names]

2d_physics/layer_1="world"
2d_physics/layer_2="player"
2d_physics/layer_3="enemy"
2d_physics/layer_4="player_hitbox"
2d_physics/layer_5="enemy_hurtbox"
2d_physics/layer_6="enemy_hitbox"
2d_physics/layer_7="player_hurtbox"
2d_physics/layer_8="interactables"

[physics]

3d/physics_engine="Jolt Physics"

[rendering]

environment/defaults/default_clear_color=Color(0.149, 0.169, 0.231, 1)
textures/canvas_textures/default_texture_filter=0
rendering_device/driver.windows="d3d12"
```

- [ ] **Step 2: Migrar cenas e scripts atuais para as novas subpastas e renomear `enemy` para `patrol_enemy`**

Mover os scripts atuais para as novas subpastas e remover os arquivos antigos / duplicados:

```powershell
New-Item -ItemType Directory -Force scripts/player, scripts/enemies, scenes/player, scenes/enemies, scenes/rooms | Out-Null
Move-Item -Force scripts/player.gd scripts/player/player.gd
Move-Item -Force scripts/enemy.gd scripts/enemies/patrol_enemy.gd
Remove-Item -Force -ErrorAction SilentlyContinue scripts/player.gd.uid, scripts/enemy.gd.uid, scenes/player.tscn, scenes/enemy.tscn, scenes/world.tscn, player.tscn, world.tscn
```

Criar `scenes/player/player.tscn`, `scenes/enemies/patrol_enemy.tscn` e `scenes/rooms/world.tscn` com os caminhos atualizados:

`scenes/player/player.tscn`:
```ini
[gd_scene format=3 uid="uid://duwpnb7gsxi27"]

[ext_resource type="Script" path="res://scripts/player/player.gd" id="1_onrkg"]
[ext_resource type="Texture2D" uid="uid://b8ptn4rhxe3ef" path="res://assets/icons/icon.svg" id="2_i3pqv"]

[sub_resource type="RectangleShape2D" id="RectangleShape2D_feb2p"]
size = Vector2(32, 32)

[sub_resource type="RectangleShape2D" id="RectangleShape2D_gp73r"]
size = Vector2(32, 28)

[node name="player" type="CharacterBody2D" unique_id=665754835]
collision_layer = 2
collision_mask = 1
script = ExtResource("1_onrkg")

[node name="Sprite2D" type="Sprite2D" parent="." unique_id=197839149]
scale = Vector2(0.25, 0.25)
texture = ExtResource("2_i3pqv")

[node name="CollisionShape2D" type="CollisionShape2D" parent="." unique_id=499038547]
shape = SubResource("RectangleShape2D_feb2p")
debug_color = Color(0.8935523, 0.30384097, 0.28270116, 0.41960785)

[node name="Camera2D" type="Camera2D" parent="." unique_id=823146329]
limit_left = 0
limit_bottom = 360

[node name="AttackHitbox" type="Area2D" parent="." unique_id=2091800666]
collision_layer = 8
collision_mask = 16

[node name="CollisionShape2D" type="CollisionShape2D" parent="AttackHitbox" unique_id=1699658467]
position = Vector2(32, 0)
shape = SubResource("RectangleShape2D_gp73r")
disabled = true
debug_color = Color(0.099902265, 0.6298002, 0.44847554, 0.41960785)
```

`scenes/enemies/patrol_enemy.tscn`:
```ini
[gd_scene format=3 uid="uid://b5m8qx4n1t6vp"]

[ext_resource type="Script" path="res://scripts/enemies/patrol_enemy.gd" id="1_enemy_script"]
[ext_resource type="Texture2D" uid="uid://b8ptn4rhxe3ef" path="res://assets/icons/icon.svg" id="2_enemy_icon"]

[sub_resource type="RectangleShape2D" id="RectangleShape2D_body"]
size = Vector2(32, 32)

[sub_resource type="RectangleShape2D" id="RectangleShape2D_hurt"]
size = Vector2(34, 34)

[node name="patrol_enemy" type="CharacterBody2D" unique_id=987654321]
collision_layer = 4
collision_mask = 1
script = ExtResource("1_enemy_script")

[node name="Sprite2D" type="Sprite2D" parent="." unique_id=987654322]
modulate = Color(1, 0.35, 0.35, 1)
scale = Vector2(0.25, 0.25)
texture = ExtResource("2_enemy_icon")

[node name="CollisionShape2D" type="CollisionShape2D" parent="." unique_id=987654323]
shape = SubResource("RectangleShape2D_body")

[node name="FloorDetector" type="RayCast2D" parent="." unique_id=987654324]
position = Vector2(16, 0)
target_position = Vector2(0, 24)
collision_mask = 1

[node name="Hurtbox" type="Area2D" parent="." unique_id=987654325]
collision_layer = 16
collision_mask = 8

[node name="CollisionShape2D" type="CollisionShape2D" parent="Hurtbox" unique_id=987654326]
shape = SubResource("RectangleShape2D_hurt")
debug_color = Color(0.9, 0.1, 0.1, 0.4)
```

`scenes/rooms/world.tscn`:
```ini
[gd_scene format=4 uid="uid://cfpf0m7dethd8"]

[ext_resource type="PackedScene" uid="uid://duwpnb7gsxi27" path="res://scenes/player/player.tscn" id="1_f3sb7"]
[ext_resource type="Texture2D" uid="uid://cvjhep8g0kwvy" path="res://assets/sprites/castle-floor-0001.png" id="2_fj7yv"]
[ext_resource type="PackedScene" uid="uid://b5m8qx4n1t6vp" path="res://scenes/enemies/patrol_enemy.tscn" id="3_enemy_scene"]

[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_tlwt5"]
texture = ExtResource("2_fj7yv")
texture_region_size = Vector2i(32, 32)
0:0/0 = 0
0:0/0/physics_layer_0/polygon_0/points = PackedVector2Array(-16, -16, 16, -16, 16, 16, -16, 16)
1:0/0 = 0
1:0/0/physics_layer_0/polygon_0/points = PackedVector2Array(-16, -16, 16, -16, 16, 16, -16, 16)

[sub_resource type="TileSet" id="TileSet_feb2p"]
tile_size = Vector2i(32, 32)
physics_layer_0/collision_layer = 1
sources/1 = SubResource("TileSetAtlasSource_tlwt5")

[node name="world" type="Node2D" unique_id=444272971]

[node name="TileMapLayer" type="TileMapLayer" parent="." unique_id=1731100097]
tile_map_data = PackedByteArray("AAD+/wkAAQAAAAAAAAD//wkAAQABAAAAAAAAAAkAAQAAAAAAAAABAAkAAQABAAAAAAACAAkAAQAAAAAAAAADAAkAAQABAAAAAAAEAAkAAQAAAAAAAAAFAAkAAQABAAAAAAAGAAkAAQAAAAAAAAAHAAkAAQABAAAAAAAIAAkAAQAAAAAAAAAJAAkAAQABAAAAAAAKAAkAAQAAAAAAAAALAAkAAQABAAAAAAAMAAkAAQAAAAAAAAANAAkAAQABAAAAAAAOAAkAAQAAAAAAAAAPAAkAAQABAAAAAAAQAAkAAQAAAAAAAAARAAkAAQABAAAAAAASAAkAAQAAAAAAAAATAAkAAQABAAAAAAAUAAkAAQAAAAAAAAAVAAkAAQABAAAAAAAWAAkAAQAAAAAAAAAXAAkAAQABAAAAAAAYAAkAAQAAAAAAAAD+/woAAQAAAAAAAAD//woAAQABAAAAAAAAAAoAAQAAAAAAAAABAAoAAQABAAAAAAACAAoAAQAAAAAAAAADAAoAAQABAAAAAAAEAAoAAQAAAAAAAAAFAAoAAQABAAAAAAAGAAoAAQAAAAAAAAAHAAoAAQABAAAAAAAIAAoAAQAAAAAAAAAJAAoAAQABAAAAAAAKAAoAAQAAAAAAAAALAAoAAQABAAAAAAAMAAoAAQAAAAAAAAANAAoAAQABAAAAAAAOAAoAAQAAAAAAAAAPAAoAAQABAAAAAAAQAAoAAQAAAAAAAAARAAoAAQABAAAAAAASAAoAAQAAAAAAAAATAAoAAQABAAAAAAAUAAoAAQAAAAAAAAAVAAoAAQABAAAAAAAWAAoAAQAAAAAAAAAXAAoAAQABAAAAAAAYAAoAAQAAAAAAAAD+/wsAAQAAAAAAAAD//wsAAQABAAAAAAAAAAsAAQAAAAAAAAABAAsAAQABAAAAAAACAAsAAQAAAAAAAAADAAsAAQABAAAAAAAEAAsAAQAAAAAAAAAFAAsAAQABAAAAAAAGAAsAAQAAAAAAAAAHAAsAAQABAAAAAAAIAAsAAQAAAAAAAAAJAAsAAQABAAAAAAAKAAsAAQAAAAAAAAALAAsAAQABAAAAAAAMAAsAAQAAAAAAAAANAAsAAQABAAAAAAAOAAsAAQAAAAAAAAAPAAsAAQABAAAAAAAQAAsAAQAAAAAAAAARAAsAAQABAAAAAAASAAsAAQAAAAAAAAATAAsAAQABAAAAAAAUAAsAAQAAAAAAAAAVAAsAAQABAAAAAAAWAAsAAQAAAAAAAAAXAAsAAQABAAAAAAAYAAsAAQAAAAAAAAA=")
tile_set = SubResource("TileSet_feb2p")

[node name="player" parent="." unique_id=665754835 instance=ExtResource("1_f3sb7")]
position = Vector2(64, 250)

[node name="patrol_enemy" parent="." unique_id=987654320 instance=ExtResource("3_enemy_scene")]
position = Vector2(350, 250)
```

- [ ] **Step 3: Validar carregamento headless da nova estrutura e inputs**

Run:
```powershell
& "C:\Users\luizm\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path C:\Users\luizm\desktop\project-e --quit
```
Expected: Exit code `0`, sem erros de recursos ausentes (`Parse Error` ou `Cannot load source code`).

- [ ] **Step 4: Commit da reorganização estrutural**

```powershell
git add -A
git commit -m "refactor: organize domain folders, add input actions, and configure 2d physics layers"
```

---

### Task 2: Componentes Reutilizáveis (`HealthComponent`, `HitboxComponent`, `HurtboxComponent`)

**Files:**
- Create: `scripts/components/health_component.gd`
- Create: `scripts/components/hitbox_component.gd`
- Create: `scripts/components/hurtbox_component.gd`
- Test: `tests/test_components.gd`

**Interfaces:**
- Consumes: Camadas físicas do `project.godot`.
- Produces:
  - `class_name HealthComponent extends Node`:
    - `@export var max_health: int = 4`
    - `@export var invincibility_duration: float = 0.0`
    - `var current_health: int`
    - `var is_invincible: bool`
    - `func take_damage(amount: int, knockback_dir: Vector2 = Vector2.ZERO) -> void`
    - `func heal(amount: int) -> void`
    - `func set_temporary_invincibility(duration: float) -> void`
    - Sinais: `health_changed(current: int, maximum: int)`, `damaged(amount: int, knockback_dir: Vector2)`, `healed(amount: int)`, `invincibility_started()`, `invincibility_ended()`, `died()`
  - `class_name HitboxComponent extends Area2D`:
    - `@export var damage: int = 1`
    - `@export var knockback_force: float = 200.0`
    - `@export var is_hazard: bool = false`
  - `class_name HurtboxComponent extends Area2D`:
    - `@export var health_component: HealthComponent`
    - Sinal: `hazard_hit(hitbox: HitboxComponent)`

- [ ] **Step 1: Escrever o teste automatizado `tests/test_components.gd`**

Criar `tests/test_components.gd`:

```gdscript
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
```

- [ ] **Step 2: Rodar o teste para confirmar falha inicial**

Run:
```powershell
& "C:\Users\luizm\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path C:\Users\luizm\desktop\project-e --script res://tests/test_components.gd
```
Expected: FAIL com código de saída `1` (`HealthComponent script should exist`).

- [ ] **Step 3: Implementar `HealthComponent`, `HitboxComponent` e `HurtboxComponent`**

Criar `scripts/components/health_component.gd`:

```gdscript
class_name HealthComponent
extends Node

signal health_changed(current: int, maximum: int)
signal damaged(amount: int, knockback_dir: Vector2)
signal healed(amount: int)
signal invincibility_started()
signal invincibility_ended()
signal died()

@export var max_health: int = 4
@export var invincibility_duration: float = 0.0

var current_health: int = 0
var is_invincible: bool = false
var _invincibility_timer: float = 0.0
var _is_dead: bool = false

func _ready() -> void:
	current_health = max_health
	health_changed.emit(current_health, max_health)

func _process(delta: float) -> void:
	if is_invincible:
		_invincibility_timer -= delta
		if _invincibility_timer <= 0.0:
			_invincibility_timer = 0.0
			is_invincible = false
			invincibility_ended.emit()

func take_damage(amount: int, knockback_dir: Vector2 = Vector2.ZERO) -> void:
	if _is_dead or is_invincible or amount <= 0:
		return

	current_health = maxi(current_health - amount, 0)
	health_changed.emit(current_health, max_health)
	damaged.emit(amount, knockback_dir)

	if current_health == 0:
		_is_dead = true
		died.emit()
	elif invincibility_duration > 0.0:
		set_temporary_invincibility(invincibility_duration)

func heal(amount: int) -> void:
	if _is_dead or amount <= 0 or current_health >= max_health:
		return

	var previous := current_health
	current_health = mini(current_health + amount, max_health)
	var restored := current_health - previous
	if restored > 0:
		health_changed.emit(current_health, max_health)
		healed.emit(restored)

func set_temporary_invincibility(duration: float) -> void:
	if _is_dead or duration <= 0.0:
		return

	var was_invincible := is_invincible
	is_invincible = true
	_invincibility_timer = maxf(_invincibility_timer, duration)
	if not was_invincible:
		invincibility_started.emit()
```

Criar `scripts/components/hitbox_component.gd`:

```gdscript
class_name HitboxComponent
extends Area2D

@export var damage: int = 1
@export var knockback_force: float = 200.0
@export var is_hazard: bool = false
```

Criar `scripts/components/hurtbox_component.gd`:

```gdscript
class_name HurtboxComponent
extends Area2D

signal hazard_hit(hitbox: HitboxComponent)

@export var health_component: HealthComponent

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	if health_component != null:
		health_component.invincibility_ended.connect(_on_invincibility_ended)

func _on_area_entered(area: Area2D) -> void:
	var hitbox := area as HitboxComponent
	if hitbox == null or health_component == null:
		return
	_apply_hitbox(hitbox)

func _on_invincibility_ended() -> void:
	if not monitoring or health_component == null:
		return
	for area in get_overlapping_areas():
		var hitbox := area as HitboxComponent
		if hitbox != null:
			_apply_hitbox(hitbox)
			if health_component.is_invincible or health_component.current_health <= 0:
				break

func _apply_hitbox(hitbox: HitboxComponent) -> void:
	if health_component.is_invincible or health_component.current_health <= 0:
		return

	var dir_x := 1.0 if hitbox.global_position.x <= global_position.x else -1.0
	health_component.take_damage(hitbox.damage, Vector2(dir_x, -1.0))

	if hitbox.is_hazard:
		hazard_hit.emit(hitbox)
```

- [ ] **Step 4: Importar classes globais (`class_name`) e rodar `tests/test_components.gd`**

Run:
```powershell
& "C:\Users\luizm\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path C:\Users\luizm\desktop\project-e --import
& "C:\Users\luizm\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path C:\Users\luizm\desktop\project-e --script res://tests/test_components.gd
```
Expected: `PASS: test_components` com código de saída `0`.

- [ ] **Step 5: Commit dos componentes de combate**

```powershell
git add scripts/components/ tests/test_components.gd
git commit -m "feat(components): add reusable HealthComponent, HitboxComponent, and HurtboxComponent"
```

---

### Task 3: Inimigo Terrestre Genérico (`patrol_enemy`) com Componentes e Dano de Contato

**Files:**
- Modify: `scripts/enemies/patrol_enemy.gd`
- Modify: `scenes/enemies/patrol_enemy.tscn`
- Test: `tests/test_patrol_enemy.gd`

**Interfaces:**
- Consumes: `HealthComponent`, `HitboxComponent`, `HurtboxComponent` (Task 2).
- Produces:
  - `scenes/enemies/patrol_enemy.tscn` com nós filhos:
    - `HealthComponent` (`max_health = 3`, `invincibility_duration = 0.10`)
    - `Hurtbox` (`HurtboxComponent`, `collision_layer = 16` [`enemy_hurtbox`], `collision_mask = 8` [`player_hitbox`])
    - `ContactHitbox` (`HitboxComponent`, `collision_layer = 32` [`enemy_hitbox`], `collision_mask = 64` [`player_hurtbox`], `damage = 1`, `knockback_force = 180.0`)

- [ ] **Step 1: Escrever o teste automatizado `tests/test_patrol_enemy.gd`**

Criar `tests/test_patrol_enemy.gd`:

```gdscript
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
```

- [ ] **Step 2: Rodar `tests/test_patrol_enemy.gd` para confirmar falha inicial**

Run:
```powershell
& "C:\Users\luizm\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path C:\Users\luizm\desktop\project-e --script res://tests/test_patrol_enemy.gd
```
Expected: FAIL com código de saída `1` (`patrol_enemy must have a HealthComponent`).

- [ ] **Step 3: Atualizar `scripts/enemies/patrol_enemy.gd` e `scenes/enemies/patrol_enemy.tscn`**

Substituir `scripts/enemies/patrol_enemy.gd`:

```gdscript
extends CharacterBody2D

@export var speed: float = 70.0
@export var knockback_speed_x: float = 200.0
@export var knockback_decel: float = 900.0

var direction: float = 1.0
var knockback: Vector2 = Vector2.ZERO
var _is_dying: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var body_collision: CollisionShape2D = $CollisionShape2D
@onready var floor_detector: RayCast2D = $FloorDetector
@onready var health_component: HealthComponent = $HealthComponent
@onready var hurtbox_collision: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var contact_collision: CollisionShape2D = $ContactHitbox/CollisionShape2D

func _ready() -> void:
	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)

func _physics_process(delta: float) -> void:
	if _is_dying:
		return

	if not is_on_floor():
		velocity += get_gravity() * delta

	if knockback != Vector2.ZERO:
		velocity.x = knockback.x
		knockback = knockback.move_toward(Vector2.ZERO, knockback_decel * delta)
	else:
		if is_on_wall() or (is_on_floor() and not floor_detector.is_colliding()):
			flip_direction()
		velocity.x = direction * speed

	move_and_slide()

func flip_direction() -> void:
	direction *= -1.0
	sprite.flip_h = direction < 0.0
	floor_detector.position.x = 16.0 * direction

func _on_damaged(_amount: int, knockback_dir: Vector2) -> void:
	knockback = Vector2(knockback_dir.x * knockback_speed_x, 0.0)
	velocity.y = -110.0

	var tween := create_tween()
	sprite.modulate = Color(3.0, 0.4, 0.4, 1.0)
	tween.tween_property(sprite, "modulate", Color(1.0, 0.35, 0.35, 1.0), 0.15)

func _on_died() -> void:
	_is_dying = true
	body_collision.set_deferred("disabled", true)
	hurtbox_collision.set_deferred("disabled", true)
	contact_collision.set_deferred("disabled", true)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", Vector2.ZERO, 0.25)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.25)
	await tween.finished
	queue_free()
```

Substituir `scenes/enemies/patrol_enemy.tscn`:

```ini
[gd_scene format=3 uid="uid://b5m8qx4n1t6vp"]

[ext_resource type="Script" path="res://scripts/enemies/patrol_enemy.gd" id="1_enemy_script"]
[ext_resource type="Texture2D" uid="uid://b8ptn4rhxe3ef" path="res://assets/icons/icon.svg" id="2_enemy_icon"]
[ext_resource type="Script" path="res://scripts/components/health_component.gd" id="3_health"]
[ext_resource type="Script" path="res://scripts/components/hurtbox_component.gd" id="4_hurtbox"]
[ext_resource type="Script" path="res://scripts/components/hitbox_component.gd" id="5_hitbox"]

[sub_resource type="RectangleShape2D" id="RectangleShape2D_body"]
size = Vector2(32, 32)

[sub_resource type="RectangleShape2D" id="RectangleShape2D_hurt"]
size = Vector2(34, 34)

[sub_resource type="RectangleShape2D" id="RectangleShape2D_contact"]
size = Vector2(28, 28)

[node name="patrol_enemy" type="CharacterBody2D" unique_id=987654321]
collision_layer = 4
collision_mask = 1
script = ExtResource("1_enemy_script")

[node name="Sprite2D" type="Sprite2D" parent="." unique_id=987654322]
modulate = Color(1, 0.35, 0.35, 1)
scale = Vector2(0.25, 0.25)
texture = ExtResource("2_enemy_icon")

[node name="CollisionShape2D" type="CollisionShape2D" parent="." unique_id=987654323]
shape = SubResource("RectangleShape2D_body")

[node name="FloorDetector" type="RayCast2D" parent="." unique_id=987654324]
position = Vector2(16, 0)
target_position = Vector2(0, 24)
collision_mask = 1

[node name="HealthComponent" type="Node" parent="." unique_id=987654327]
script = ExtResource("3_health")
max_health = 3
invincibility_duration = 0.1

[node name="Hurtbox" type="Area2D" parent="." node_paths=PackedStringArray("health_component") unique_id=987654325]
collision_layer = 16
collision_mask = 8
script = ExtResource("4_hurtbox")
health_component = NodePath("../HealthComponent")

[node name="CollisionShape2D" type="CollisionShape2D" parent="Hurtbox" unique_id=987654326]
shape = SubResource("RectangleShape2D_hurt")
debug_color = Color(0.9, 0.1, 0.1, 0.4)

[node name="ContactHitbox" type="Area2D" parent="." unique_id=987654328]
collision_layer = 32
collision_mask = 64
script = ExtResource("5_hitbox")
damage = 1
knockback_force = 180.0

[node name="CollisionShape2D" type="CollisionShape2D" parent="ContactHitbox" unique_id=987654329]
shape = SubResource("RectangleShape2D_contact")
debug_color = Color(0.95, 0.55, 0.1, 0.4)
```

- [ ] **Step 4: Rodar `tests/test_patrol_enemy.gd` para verificar aprovação**

Run:
```powershell
& "C:\Users\luizm\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path C:\Users\luizm\desktop\project-e --script res://tests/test_patrol_enemy.gd
```
Expected: `PASS: test_patrol_enemy` com código de saída `0`.

- [ ] **Step 5: Commit da migração do `patrol_enemy`**

```powershell
git add scripts/enemies/patrol_enemy.gd scenes/enemies/patrol_enemy.tscn tests/test_patrol_enemy.gd
git commit -m "feat(enemies): migrate generic patrol_enemy to components with contact hitbox"
```

---

### Task 4: Máquina de Estados Ágil do Player (Coyote Time, Jump Buffer, Dash `Shift`, Combo & Dano)

**Files:**
- Modify: `scripts/player/player.gd`
- Modify: `scenes/player/player.tscn`
- Test: `tests/test_player_movement.gd`

**Interfaces:**
- Consumes: `HealthComponent`, `HitboxComponent`, `HurtboxComponent` (Task 2).
- Produces:
  - `class_name Player extends CharacterBody2D`:
    - `enum State { IDLE, RUN, JUMP, FALL, DASH, ATTACK, HURT, DEAD }`
    - `signal player_died()`
    - `@onready var health_component: HealthComponent = $HealthComponent`
    - `var current_state: State`
    - `var last_safe_position: Vector2`
    - Métodos testáveis de simulação/controle: `try_start_dash() -> bool`, `try_consume_buffered_jump() -> bool`, `cut_jump() -> void`, `start_attack() -> void`

- [ ] **Step 1: Escrever o teste automatizado `tests/test_player_movement.gd`**

Criar `tests/test_player_movement.gd`:

```gdscript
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
```

- [ ] **Step 2: Rodar `tests/test_player_movement.gd` para confirmar falha inicial**

Run:
```powershell
& "C:\Users\luizm\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path C:\Users\luizm\desktop\project-e --script res://tests/test_player_movement.gd
```
Expected: FAIL com código de saída `1`.

- [ ] **Step 3: Implementar máquina de estados completa em `scripts/player/player.gd` e atualizar `scenes/player/player.tscn`**

Substituir `scripts/player/player.gd`:

```gdscript
class_name Player
extends CharacterBody2D

signal player_died()

enum State { IDLE, RUN, JUMP, FALL, DASH, ATTACK, HURT, DEAD }

@export_group("Movement")
@export var speed: float = 260.0
@export var jump_velocity: float = -380.0
@export var jump_cut_multiplier: float = 0.5
@export var coyote_time: float = 0.10
@export var jump_buffer_time: float = 0.10

@export_group("Dash")
@export var dash_speed: float = 520.0
@export var dash_duration: float = 0.15
@export var dash_cooldown: float = 0.45

@export_group("Combat")
@export var attack_1_duration: float = 0.14
@export var attack_2_duration: float = 0.18
@export var combo_window: float = 0.25
@export var hurt_duration: float = 0.18
@export var hurt_knockback: Vector2 = Vector2(180.0, -140.0)

var current_state: State = State.IDLE
var facing_dir: float = 1.0
var last_safe_position: Vector2 = Vector2.ZERO

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _can_air_dash: bool = true

var _attack_timer: float = 0.0
var _combo_step: int = 0
var _combo_queued: bool = false
var _combo_reset_timer: float = 0.0

var _hurt_timer: float = 0.0
var _blink_accum: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var health_component: HealthComponent = $HealthComponent
@onready var hurtbox_collision: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var attack_hitbox: HitboxComponent = $AttackHitbox
@onready var attack_collision: CollisionShape2D = $AttackHitbox/CollisionShape2D

func _ready() -> void:
	last_safe_position = global_position
	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)
	health_component.invincibility_ended.connect(_on_invincibility_ended)

func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_update_invincibility_visual(delta)

	match current_state:
		State.DEAD:
			if not is_on_floor():
				velocity += get_gravity() * delta
			velocity.x = move_toward(velocity.x, 0.0, speed * 4.0 * delta)
			move_and_slide()
			return

		State.HURT:
			if not is_on_floor():
				velocity += get_gravity() * delta
			velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
			_hurt_timer -= delta
			if _hurt_timer <= 0.0:
				current_state = State.IDLE if is_on_floor() else State.FALL
			move_and_slide()
			return

		State.DASH:
			velocity = Vector2(facing_dir * dash_speed, 0.0)
			_dash_timer -= delta
			if _dash_timer <= 0.0:
				_end_dash()
			move_and_slide()
			return

		State.ATTACK:
			_apply_standard_movement(delta, is_on_floor())
			if Input.is_action_just_pressed("attack") and _combo_step == 1:
				_combo_queued = true
			if Input.is_action_just_pressed("dash") and try_start_dash():
				move_and_slide()
				return
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_finish_attack_step()
			move_and_slide()
			return

		_:
			_process_free_state(delta)
			move_and_slide()
			if is_on_floor():
				last_safe_position = global_position

func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
		_can_air_dash = true
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)

	_dash_cooldown_timer = maxf(_dash_cooldown_timer - delta, 0.0)

	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0:
			_combo_step = 0

func _process_free_state(delta: float) -> void:
	if Input.is_action_just_pressed("dash") and try_start_dash():
		return

	_apply_standard_movement(delta, false)
	try_consume_buffered_jump()

	if Input.is_action_just_released("jump"):
		cut_jump()

	if Input.is_action_just_pressed("attack"):
		start_attack()
		return

	if not is_on_floor():
		current_state = State.JUMP if velocity.y < 0.0 else State.FALL
	elif absf(velocity.x) > 1.0:
		current_state = State.RUN
	else:
		current_state = State.IDLE

func _apply_standard_movement(delta: float, dampen_ground_attack: bool) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	var input_dir := Input.get_axis("move_left", "move_right")
	if input_dir != 0.0:
		_set_facing(signf(input_dir))
		var target_speed := speed * (0.45 if dampen_ground_attack else 1.0)
		velocity.x = input_dir * target_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)

func _set_facing(dir: float) -> void:
	facing_dir = dir
	sprite.flip_h = dir < 0.0
	attack_hitbox.scale.x = dir

func try_consume_buffered_jump() -> bool:
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		current_state = State.JUMP
		return true
	return false

func cut_jump() -> void:
	if velocity.y < 0.0:
		velocity.y *= jump_cut_multiplier

func try_start_dash() -> bool:
	if _dash_cooldown_timer > 0.0:
		return false
	if not is_on_floor() and not _can_air_dash:
		return false

	if not is_on_floor():
		_can_air_dash = false

	_cancel_attack_hitbox()
	var input_dir := Input.get_axis("move_left", "move_right")
	if input_dir != 0.0:
		_set_facing(signf(input_dir))

	current_state = State.DASH
	_dash_timer = dash_duration
	_dash_cooldown_timer = dash_cooldown
	velocity = Vector2(facing_dir * dash_speed, 0.0)
	health_component.set_temporary_invincibility(dash_duration)
	return true

func _end_dash() -> void:
	velocity.x = facing_dir * speed * 0.6
	current_state = State.IDLE if is_on_floor() else State.FALL

func start_attack() -> void:
	current_state = State.ATTACK
	_combo_queued = false

	if is_on_floor() and _combo_step == 1 and _combo_reset_timer > 0.0:
		_combo_step = 2
		_attack_timer = attack_2_duration
		attack_hitbox.damage = 1
		velocity.x = facing_dir * (speed * 0.5)
	else:
		_combo_step = 1
		_attack_timer = attack_1_duration
		attack_hitbox.damage = 1

	attack_collision.disabled = false

func _finish_attack_step() -> void:
	attack_collision.disabled = true
	if _combo_queued and is_on_floor() and _combo_step == 1:
		_combo_reset_timer = combo_window
		start_attack()
		return

	_combo_reset_timer = combo_window if _combo_step == 1 else 0.0
	if _combo_step >= 2:
		_combo_step = 0
	current_state = State.IDLE if is_on_floor() else State.FALL

func _cancel_attack_hitbox() -> void:
	attack_collision.set_deferred("disabled", true)
	_combo_queued = false

func _on_damaged(_amount: int, knockback_dir: Vector2) -> void:
	_cancel_attack_hitbox()
	current_state = State.HURT
	_hurt_timer = hurt_duration
	var push_x := knockback_dir.x if knockback_dir.x != 0.0 else -facing_dir
	velocity = Vector2(push_x * hurt_knockback.x, hurt_knockback.y)

func _on_died() -> void:
	_cancel_attack_hitbox()
	hurtbox_collision.set_deferred("disabled", true)
	current_state = State.DEAD
	sprite.modulate = Color(0.5, 0.5, 0.5, 0.6)
	player_died.emit()

func _update_invincibility_visual(delta: float) -> void:
	if current_state == State.DEAD:
		return
	if health_component.is_invincible and current_state != State.DASH:
		_blink_accum += delta * 24.0
		sprite.modulate.a = 0.35 if int(_blink_accum) % 2 == 0 else 1.0
	elif current_state == State.DASH:
		sprite.modulate = Color(0.6, 0.95, 1.0, 0.85)
	else:
		sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)

func _on_invincibility_ended() -> void:
	if current_state != State.DEAD:
		sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
```

Substituir `scenes/player/player.tscn`:

```ini
[gd_scene format=3 uid="uid://duwpnb7gsxi27"]

[ext_resource type="Script" path="res://scripts/player/player.gd" id="1_onrkg"]
[ext_resource type="Texture2D" uid="uid://b8ptn4rhxe3ef" path="res://assets/icons/icon.svg" id="2_i3pqv"]
[ext_resource type="Script" path="res://scripts/components/health_component.gd" id="3_health"]
[ext_resource type="Script" path="res://scripts/components/hurtbox_component.gd" id="4_hurtbox"]
[ext_resource type="Script" path="res://scripts/components/hitbox_component.gd" id="5_hitbox"]

[sub_resource type="RectangleShape2D" id="RectangleShape2D_feb2p"]
size = Vector2(28, 30)

[sub_resource type="RectangleShape2D" id="RectangleShape2D_hurt"]
size = Vector2(24, 28)

[sub_resource type="RectangleShape2D" id="RectangleShape2D_gp73r"]
size = Vector2(34, 28)

[node name="player" type="CharacterBody2D" unique_id=665754835]
collision_layer = 2
collision_mask = 1
script = ExtResource("1_onrkg")

[node name="Sprite2D" type="Sprite2D" parent="." unique_id=197839149]
scale = Vector2(0.25, 0.25)
texture = ExtResource("2_i3pqv")

[node name="CollisionShape2D" type="CollisionShape2D" parent="." unique_id=499038547]
shape = SubResource("RectangleShape2D_feb2p")
debug_color = Color(0.8935523, 0.30384097, 0.28270116, 0.41960785)

[node name="Camera2D" type="Camera2D" parent="." unique_id=823146329]
limit_left = 0
limit_bottom = 360

[node name="HealthComponent" type="Node" parent="." unique_id=198273645]
script = ExtResource("3_health")
max_health = 4
invincibility_duration = 0.8

[node name="Hurtbox" type="Area2D" parent="." node_paths=PackedStringArray("health_component") unique_id=198273646]
collision_layer = 64
collision_mask = 32
script = ExtResource("4_hurtbox")
health_component = NodePath("../HealthComponent")

[node name="CollisionShape2D" type="CollisionShape2D" parent="Hurtbox" unique_id=198273647]
shape = SubResource("RectangleShape2D_hurt")
debug_color = Color(0.2, 0.6, 1, 0.35)

[node name="AttackHitbox" type="Area2D" parent="." unique_id=2091800666]
collision_layer = 8
collision_mask = 16
script = ExtResource("5_hitbox")
damage = 1
knockback_force = 200.0

[node name="CollisionShape2D" type="CollisionShape2D" parent="AttackHitbox" unique_id=1699658467]
position = Vector2(30, 0)
shape = SubResource("RectangleShape2D_gp73r")
disabled = true
debug_color = Color(0.099902265, 0.6298002, 0.44847554, 0.41960785)
```

- [ ] **Step 4: Importar `Player` global e rodar `tests/test_player_movement.gd`**

Run:
```powershell
& "C:\Users\luizm\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path C:\Users\luizm\desktop\project-e --import
& "C:\Users\luizm\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path C:\Users\luizm\desktop\project-e --script res://tests/test_player_movement.gd
```
Expected: `PASS: test_player_movement` com código de saída `0`.

- [ ] **Step 5: Commit da máquina de estados ágil do Player**

```powershell
git add scripts/player/player.gd scenes/player/player.tscn tests/test_player_movement.gd
git commit -m "feat(player): add state machine, coyote/buffer jump, shift dash with i-frames, and 2-hit combo"
```

---

### Task 5: HUD Reativa de 4 Pontos de Vida e Integração na Sala Principal

**Files:**
- Create: `scripts/ui/hud.gd`
- Create: `scenes/ui/hud.tscn`
- Create: `scripts/rooms/world.gd`
- Modify: `scenes/rooms/world.tscn`
- Modify: `docs/ROADMAP_E_ARQUITETURA.md` (marcar itens do Marco 1 como concluídos `[x]`)
- Test: `tests/test_hud_and_world.gd`

**Interfaces:**
- Consumes: `Player.health_component.health_changed(current: int, maximum: int)` e `Player.player_died()` (Task 4).
- Produces:
  - `class_name HUD extends CanvasLayer`:
    - `func update_health(current: int, maximum: int) -> void`
    - `func get_filled_hearts_count() -> int`
  - `scenes/rooms/world.tscn` conectando `player` → `HUD` e reiniciando a cena após `1.0s` caso o Player morra no Marco 1 (antes dos Checkpoints entrarem no Marco 2).

- [ ] **Step 1: Escrever o teste automatizado `tests/test_hud_and_world.gd`**

Criar `tests/test_hud_and_world.gd`:

```gdscript
extends SceneTree

var failures: int = 0

func _assert(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: ", message)
		failures += 1

func _initialize() -> void:
	var WorldScene: PackedScene = load("res://scenes/rooms/world.tscn")
	_assert(WorldScene != null, "world.tscn should load")
	if failures > 0:
		quit(1)
		return

	var world := WorldScene.instantiate()
	root.add_child(world)

	var player := world.get_node_or_null("player") as Player
	var hud := world.get_node_or_null("HUD") as HUD

	_assert(player != null, "world must contain player")
	_assert(hud != null, "world must contain HUD")
	if failures > 0:
		quit(1)
		return

	_assert(hud.get_filled_hearts_count() == 4, "HUD should initialize with 4 filled health pips")

	player.health_component.take_damage(1, Vector2.LEFT)
	_assert(hud.get_filled_hearts_count() == 3, "HUD should update immediately to 3 filled pips when player takes 1 damage")

	player.health_component._process(1.0)
	player.health_component.take_damage(2, Vector2.LEFT)
	_assert(hud.get_filled_hearts_count() == 1, "HUD should show 1 filled pip after losing 3 total HP")

	player.health_component.heal(1)
	_assert(hud.get_filled_hearts_count() == 2, "HUD should show 2 filled pips after healing 1 HP")

	if failures == 0:
		print("PASS: test_hud_and_world")
		quit(0)
	else:
		quit(1)
```

- [ ] **Step 2: Rodar `tests/test_hud_and_world.gd` para confirmar falha inicial**

Run:
```powershell
& "C:\Users\luizm\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path C:\Users\luizm\desktop\project-e --script res://tests/test_hud_and_world.gd
```
Expected: FAIL com código de saída `1` (`world must contain HUD`).

- [ ] **Step 3: Criar `scripts/ui/hud.gd`, `scenes/ui/hud.tscn`, `scripts/rooms/world.gd` e conectar em `scenes/rooms/world.tscn`**

Criar `scripts/ui/hud.gd`:

```gdscript
class_name HUD
extends CanvasLayer

const FULL_COLOR := Color(0.92, 0.22, 0.28, 1.0)
const EMPTY_COLOR := Color(0.22, 0.20, 0.26, 0.85)
const PIP_SIZE := Vector2(14, 10)

@onready var hearts_container: HBoxContainer = $MarginContainer/HeartsContainer

var _filled_count: int = 0

func update_health(current: int, maximum: int) -> void:
	_ensure_pip_count(maximum)
	_filled_count = clampi(current, 0, maximum)
	for i in range(hearts_container.get_child_count()):
		var pip := hearts_container.get_child(i) as ColorRect
		pip.color = FULL_COLOR if i < _filled_count else EMPTY_COLOR

func get_filled_hearts_count() -> int:
	return _filled_count

func _ensure_pip_count(maximum: int) -> void:
	while hearts_container.get_child_count() < maximum:
		var pip := ColorRect.new()
		pip.custom_minimum_size = PIP_SIZE
		pip.color = FULL_COLOR
		hearts_container.add_child(pip)
	while hearts_container.get_child_count() > maximum:
		var extra := hearts_container.get_child(hearts_container.get_child_count() - 1)
		hearts_container.remove_child(extra)
		extra.queue_free()
```

Criar `scenes/ui/hud.tscn`:

```ini
[gd_scene format=3 uid="uid://c8h4u2d9p1x7k"]

[ext_resource type="Script" path="res://scripts/ui/hud.gd" id="1_hud"]

[node name="HUD" type="CanvasLayer" unique_id=771122334]
script = ExtResource("1_hud")

[node name="MarginContainer" type="MarginContainer" parent="." unique_id=771122335]
offset_left = 12.0
offset_top = 10.0
offset_right = 140.0
offset_bottom = 28.0

[node name="HeartsContainer" type="HBoxContainer" parent="MarginContainer" unique_id=771122336]
layout_mode = 2
theme_override_constants/separation = 4
```

Criar `scripts/rooms/world.gd`:

```gdscript
extends Node2D

@onready var player: Player = $player
@onready var hud: HUD = $HUD

func _ready() -> void:
	player.health_component.health_changed.connect(hud.update_health)
	hud.update_health(player.health_component.current_health, player.health_component.max_health)
	player.player_died.connect(_on_player_died)

func _on_player_died() -> void:
	await get_tree().create_timer(1.0).timeout
	if is_inside_tree():
		get_tree().reload_current_scene()
```

Atualizar `scenes/rooms/world.tscn` adicionando o script `world.gd` e a instância da `HUD`:

```ini
[gd_scene format=4 uid="uid://cfpf0m7dethd8"]

[ext_resource type="PackedScene" uid="uid://duwpnb7gsxi27" path="res://scenes/player/player.tscn" id="1_f3sb7"]
[ext_resource type="Texture2D" uid="uid://cvjhep8g0kwvy" path="res://assets/sprites/castle-floor-0001.png" id="2_fj7yv"]
[ext_resource type="PackedScene" uid="uid://b5m8qx4n1t6vp" path="res://scenes/enemies/patrol_enemy.tscn" id="3_enemy_scene"]
[ext_resource type="Script" path="res://scripts/rooms/world.gd" id="4_world_script"]
[ext_resource type="PackedScene" uid="uid://c8h4u2d9p1x7k" path="res://scenes/ui/hud.tscn" id="5_hud_scene"]

[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_tlwt5"]
texture = ExtResource("2_fj7yv")
texture_region_size = Vector2i(32, 32)
0:0/0 = 0
0:0/0/physics_layer_0/polygon_0/points = PackedVector2Array(-16, -16, 16, -16, 16, 16, -16, 16)
1:0/0 = 0
1:0/0/physics_layer_0/polygon_0/points = PackedVector2Array(-16, -16, 16, -16, 16, 16, -16, 16)

[sub_resource type="TileSet" id="TileSet_feb2p"]
tile_size = Vector2i(32, 32)
physics_layer_0/collision_layer = 1
sources/1 = SubResource("TileSetAtlasSource_tlwt5")

[node name="world" type="Node2D" unique_id=444272971]
script = ExtResource("4_world_script")

[node name="TileMapLayer" type="TileMapLayer" parent="." unique_id=1731100097]
tile_map_data = PackedByteArray("AAD+/wkAAQAAAAAAAAD//wkAAQABAAAAAAAAAAkAAQAAAAAAAAABAAkAAQABAAAAAAACAAkAAQAAAAAAAAADAAkAAQABAAAAAAAEAAkAAQAAAAAAAAAFAAkAAQABAAAAAAAGAAkAAQAAAAAAAAAHAAkAAQABAAAAAAAIAAkAAQAAAAAAAAAJAAkAAQABAAAAAAAKAAkAAQAAAAAAAAALAAkAAQABAAAAAAAMAAkAAQAAAAAAAAANAAkAAQABAAAAAAAOAAkAAQAAAAAAAAAPAAkAAQABAAAAAAAQAAkAAQAAAAAAAAARAAkAAQABAAAAAAASAAkAAQAAAAAAAAATAAkAAQABAAAAAAAUAAkAAQAAAAAAAAAVAAkAAQABAAAAAAAWAAkAAQAAAAAAAAAXAAkAAQABAAAAAAAYAAkAAQAAAAAAAAD+/woAAQAAAAAAAAD//woAAQABAAAAAAAAAAoAAQAAAAAAAAABAAoAAQABAAAAAAACAAoAAQAAAAAAAAADAAoAAQABAAAAAAAEAAoAAQAAAAAAAAAFAAoAAQABAAAAAAAGAAoAAQAAAAAAAAAHAAoAAQABAAAAAAAIAAoAAQAAAAAAAAAJAAoAAQABAAAAAAAKAAoAAQAAAAAAAAALAAoAAQABAAAAAAAMAAoAAQAAAAAAAAANAAoAAQABAAAAAAAOAAoAAQAAAAAAAAAPAAoAAQABAAAAAAAQAAoAAQAAAAAAAAARAAoAAQABAAAAAAASAAoAAQAAAAAAAAATAAoAAQABAAAAAAAUAAoAAQAAAAAAAAAVAAoAAQABAAAAAAAWAAoAAQAAAAAAAAAXAAoAAQABAAAAAAAYAAoAAQAAAAAAAAD+/wsAAQAAAAAAAAD//wsAAQABAAAAAAAAAAsAAQAAAAAAAAABAAsAAQABAAAAAAACAAsAAQAAAAAAAAADAAsAAQABAAAAAAAEAAsAAQAAAAAAAAAFAAsAAQABAAAAAAAGAAsAAQAAAAAAAAAHAAsAAQABAAAAAAAIAAsAAQAAAAAAAAAJAAsAAQABAAAAAAAKAAsAAQAAAAAAAAALAAsAAQABAAAAAAAMAAsAAQAAAAAAAAANAAsAAQABAAAAAAAOAAsAAQAAAAAAAAAPAAsAAQABAAAAAAAQAAsAAQAAAAAAAAARAAsAAQABAAAAAAASAAsAAQAAAAAAAAATAAsAAQABAAAAAAAUAAsAAQAAAAAAAAAVAAsAAQABAAAAAAAWAAsAAQAAAAAAAAAXAAsAAQABAAAAAAAYAAsAAQAAAAAAAAA=")
tile_set = SubResource("TileSet_feb2p")

[node name="player" parent="." unique_id=665754835 instance=ExtResource("1_f3sb7")]
position = Vector2(64, 250)

[node name="patrol_enemy" parent="." unique_id=987654320 instance=ExtResource("3_enemy_scene")]
position = Vector2(350, 250)

[node name="HUD" parent="." unique_id=771122334 instance=ExtResource("5_hud_scene")]
```

- [ ] **Step 4: Rodar toda a suíte de testes do Marco 1 e atualizar o progresso em `docs/ROADMAP_E_ARQUITETURA.md`**

Run:
```powershell
& "C:\Users\luizm\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path C:\Users\luizm\desktop\project-e --import
& "C:\Users\luizm\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path C:\Users\luizm\desktop\project-e --script res://tests/test_components.gd
& "C:\Users\luizm\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path C:\Users\luizm\desktop\project-e --script res://tests/test_patrol_enemy.gd
& "C:\Users\luizm\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path C:\Users\luizm\desktop\project-e --script res://tests/test_player_movement.gd
& "C:\Users\luizm\Desktop\Godot_v4.7.2-stable_win64.exe" --headless --path C:\Users\luizm\desktop\project-e --script res://tests/test_hud_and_world.gd
```
Expected: Todos os 4 testes imprimem `PASS` e retornam código `0`. Em seguida, marcar `[x]` nos itens `1.1`, `1.2` e `1.3` de `docs/ROADMAP_E_ARQUITETURA.md`.

- [ ] **Step 5: Commit da HUD, integração de sala e atualização do Roadmap**

```powershell
git add scripts/ui/ scenes/ui/ scripts/rooms/ scenes/rooms/world.tscn tests/test_hud_and_world.gd docs/ROADMAP_E_ARQUITETURA.md
git commit -m "feat(ui): add 4-pip health HUD and wire Marco 1 combat loop in world"
```
