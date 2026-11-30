# Project-E — Arquitetura & Grande Roadmap (To-Do)

Documento guia oficial do **project-e**, definindo a visão do jogo, arquitetura técnica no **Godot 4.7** e a lista completa de funcionalidades dividida em marcos sequenciais.

---

## Sumário

1. [Visão Geral e Escopo (v1.0)](#1-visão-geral-e-escopo-v10)
2. [Controles Planejados (`InputMap`)](#2-controles-planejados-inputmap)
3. [Arquitetura Técnica (Godot 4.7)](#3-arquitetura-técnica-godot-47)
   - [Estrutura de Pastas Alvo](#31-estrutura-de-pastas-alvo)
   - [Matriz de Camadas de Física 2D](#32-matriz-de-camadas-de-física-2d)
   - [Componentes Reutilizáveis](#33-componentes-reutilizáveis)
   - [Estados e Parâmetros do Jogador](#34-estados-e-parâmetros-do-jogador)
   - [Autoloads Globais](#35-autoloads-globais)
4. [Grande To-Do (Roadmap em Marcos)](#4-grande-to-do-roadmap-em-marcos)
   - [Baseline Atual (Já Concluído)](#baseline-atual-já-concluído)
   - [Marco 1 — Fundação Modular, Movimento Ágil & Combate Core](#marco-1--fundação-modular-movimento-ágil--combate-core)
   - [Marco 2 — Bestiário do Castelo, Armadilhas & Checkpoints](#marco-2--bestiário-do-castelo-armadilhas--checkpoints)
   - [Marco 3 — Salas Conectadas & Boss Final](#marco-3--salas-conectadas--boss-final)
   - [Marco 4 — Game Feel, Arte, Áudio & Menus](#marco-4--game-feel-arte-áudio--menus)
5. [Boas Práticas e Prevenção de Bugs no Godot 4](#5-boas-práticas-e-prevenção-de-bugs-no-godot-4)

---

## 1. Visão Geral e Escopo (v1.0)

- **Gênero:** Action Platformer 2D Linear em Pixel Art.
- **Referências de Ritmo:** *Katana ZERO* / *Mega Man Zero* (movimentação ágil e combate responsivo) + estrutura clássica de castelo (*Castlevania*).
- **Resolução Base:** `640x360` (`canvas_items` stretch mode, filtro `Nearest` para pixel art nítida).
- **Sistema de Sobrevivência:** **4 pontos de vida (HP)**, invencibilidade curta pós-dano (*i-frames*), itens de recuperação de vida e **Checkpoints** entre seções.
- **Meta Fechada da Versão 1.0:**
  - **1 Castelo Completo** dividido em **4 salas conectadas** (Entrada → Salão Vertical → Antessala de Desafio → Arena do Boss).
  - **3 arquétipos genéricos de inimigos comuns** (Terrestre Patrulheiro, Atirador à Distância, Inimigo Aéreo).
  - **1 Boss Final** com 2 fases de comportamento.
  - Ciclo completo de jogo: Menu Inicial, HUD, Pause, Game Over (retorno ao Checkpoint) e Tela de Vitória.

---

## 2. Controles Planejados (`InputMap`)

| Ação no Godot | Tecla / Botão Principal | Função no Jogo |
| :--- | :--- | :--- |
| `move_left` | `A` | Mover para a esquerda |
| `move_right` | `D` | Mover para a direita |
| `jump` | `Espaço` | Pulo com altura variável (segurar sobe mais, soltar corta a subida) |
| `dash` | `Shift` (Esquerdo) | Esquiva rápida horizontal com *i-frames* |
| `attack` | `Botão Esquerdo do Mouse` | Ataque corpo-a-corpo (combo rápido de 2 golpes + ataque aéreo) |
| `interact` | `E` | Interagir com objetos/portas manuais quando necessário |
| `pause` | `Esc` | Abrir/fechar menu de pausa |

---

## 3. Arquitetura Técnica (Godot 4.7)

### 3.1 Estrutura de Pastas Alvo

Conforme o projeto crescer nos marcos, os arquivos devem seguir esta organização:

```text
project-e/
├── assets/
│   ├── audio/
│   │   ├── music/          # Trilhas (castelo, boss, menu)
│   │   └── sfx/            # Efeitos sonoros curtos (.wav / .ogg)
│   ├── fonts/              # Fonte pixel-art para UI
│   ├── icons/
│   └── sprites/
│       ├── player/
│       ├── enemies/
│       ├── environment/    # Tilesets de castelo, objetos, parallax
│       └── ui/             # Corações de vida, barras, botões
├── docs/
│   └── ROADMAP_E_ARQUITETURA.md
├── scenes/
│   ├── components/         # Cenas de Hitbox, Hurtbox, Health (quando necessário)
│   ├── enemies/            # patrol_enemy.tscn, ranged_enemy.tscn, flying_enemy.tscn, boss.tscn
│   ├── interactables/      # checkpoint.tscn, health_pickup.tscn, spikes.tscn, room_door.tscn
│   ├── player/             # player.tscn
│   ├── projectiles/        # enemy_projectile.tscn
│   ├── rooms/              # room_01_entrance.tscn ... room_04_boss.tscn
│   └── ui/                 # hud.tscn, main_menu.tscn, pause_menu.tscn, game_over.tscn, victory.tscn
└── scripts/
	├── autoload/           # game_manager.gd, audio_manager.gd
	├── components/         # health_component.gd, hitbox_component.gd, hurtbox_component.gd
	├── enemies/            # base_enemy.gd + scripts específicos de cada inimigo e boss
	├── interactables/      # scripts de armadilhas, cura, portas e checkpoints
	├── player/             # player.gd
	└── ui/                 # scripts de menus e HUD
```

---

### 3.2 Matriz de Camadas de Física 2D

Configuração oficial para `Project Settings -> Layer Names -> 2D Physics`:

| Layer # | Nome da Camada | O que fica nesta `collision_layer` | Quem procura ela (`collision_mask`) |
| :---: | :--- | :--- | :--- |
| **1** | `world` | `TileMapLayer` (chão, paredes, plataformas) | Player (`2`), Inimigos (`3`), Projéteis (para destruir na parede) |
| **2** | `player` | Corpo físico (`CharacterBody2D`) do Player | Sensores de visão de inimigos e gatilhos de sala/interativos (`8`) |
| **3** | `enemy` | Corpo físico (`CharacterBody2D`) de Inimigos e Boss | Apenas `world` (`1`) — evita que o corpo físico trave o dash do player |
| **4** | `player_hitbox` | `HitboxComponent` da espada do Player | `enemy_hurtbox` (`5`) |
| **5** | `enemy_hurtbox` | `HurtboxComponent` de Inimigos e Boss | Observa `player_hitbox` (`4`) |
| **6** | `enemy_hitbox` | Ataques/contato de inimigos, projéteis inimigos e espinhos | `player_hurtbox` (`7`) |
| **7** | `player_hurtbox` | `HurtboxComponent` do Player | Observa `enemy_hitbox` (`6`) |
| **8** | `interactables` | Checkpoints, itens de cura, zonas de transição de sala | Observa `player` (`2`) |

> **Por que Player (`2`) e Enemy (`3`) não colidem fisicamente entre si?**
> Em jogos ágeis (*Hollow Knight*, *Mega Man Zero*, *Dead Cells*), a colisão sólida entre corpos trava o movimento. Os dois colidem apenas com o chão/paredes (`world`), enquanto o dano de contato é resolvido de forma limpa entre `enemy_hitbox` (`6`) e `player_hurtbox` (`7`). Isso permite atravessar inimigos usando o **Dash** sem empacar.

---

### 3.3 Componentes Reutilizáveis

Toda entidade que vive, ataca ou recebe dano usa composição de nós em vez de repetir código:

1. **`HealthComponent` (`class_name HealthComponent extends Node`)**
   - **Propriedades (`@export`):** `max_health: int = 4`, `invincibility_duration: float = 0.0`.
   - **Estado interno:** `current_health: int`, `is_invincible: bool`.
   - **Métodos:** `take_damage(amount: int, knockback_dir: Vector2) -> void`, `heal(amount: int) -> void`, `set_temporary_invincibility(duration: float) -> void`.
   - **Sinais:**
	 - `health_changed(current: int, maximum: int)`
	 - `damaged(amount: int, knockback_dir: Vector2)`
	 - `healed(amount: int)`
	 - `invincibility_started()` / `invincibility_ended()`
	 - `died()`

2. **`HitboxComponent` (`class_name HitboxComponent extends Area2D`)**
   - **Propriedades (`@export`):** `damage: int = 1`, `knockback_force: float = 200.0`, `is_hazard: bool = false` (`true` para espinhos/fossos que reposicionam o jogador).
   - **Papel:** Carrega os dados ofensivos. Não processa vida; apenas existe nas camadas `player_hitbox` (`4`) ou `enemy_hitbox` (`6`).

3. **`HurtboxComponent` (`class_name HurtboxComponent extends Area2D`)**
   - **Propriedades (`@export`):** `health_component: HealthComponent`.
   - **Papel:** Escuta `area_entered`. Quando detecta uma `HitboxComponent` e o `HealthComponent` não está invencível, calcula a direção do impacto (`sign(global_position.x - hitbox.global_position.x)`) e chama `health_component.take_damage(...)`. Emite `hazard_hit()` caso `hitbox.is_hazard == true`.

---

### 3.4 Estados e Parâmetros do Jogador

O `player.gd` utiliza uma máquina de estados enxuta baseada em `enum State { IDLE, RUN, JUMP, FALL, DASH, ATTACK, HURT, DEAD }`.

**Valores de referência iniciais (ajustáveis via `@export`):**
- **Vida Máxima:** `4` pontos de vida.
- **Velocidade Horizontal (`SPEED`):** `260.0 px/s` (ajustada a partir dos `300.0` atuais para maior precisão na viewport `640x360`).
- **Pulo:**
  - `JUMP_VELOCITY`: `-380.0`
  - **Corte de pulo variável:** se soltar `jump` enquanto `velocity.y < 0`, multiplica `velocity.y *= 0.5`.
  - **Coyote Time:** `0.10s` após sair de uma plataforma sem pular.
  - **Jump Buffer:** `0.10s` antes de tocar o chão.
- **Dash (`Shift`):**
  - `DASH_SPEED`: `520.0 px/s`
  - `DASH_DURATION`: `0.15s` (gravidade suspensa durante o dash)
  - `DASH_COOLDOWN`: `0.45s` (permite 1 dash no ar, resetado ao tocar no chão)
  - Ativa invencibilidade na `HurtboxComponent` enquanto o dash dura.
- **Dano Recebido (`HURT`):**
  - Empurrão curto (`knockback`) de `0.18s` + invencibilidade pós-dano (*i-frames*) de `0.80s` com efeito visual de piscar.
- **Posição Segura (`last_safe_position`):**
  - Atualizada periodicamente quando `is_on_floor()` em chão seguro (longe de bordas/espinhos), usada para devolver o player caso caia em espinhos e ainda tenha vida restante.

---

### 3.5 Autoloads Globais

- **`GameManager` (`scripts/autoload/game_manager.gd`):**
  - Armazena `player_current_health`, `player_max_health`.
  - Armazena dados do último checkpoint salvo (`checkpoint_scene_path: String`, `checkpoint_spawn_id: String`).
  - Gerencia `change_room(target_scene_path: String, target_spawn_id: String)` com efeito de *fade* rápido.
  - Gerencia `respawn_at_checkpoint()` e reinício de partida.
- **`AudioManager` (`scripts/autoload/audio_manager.gd` — introduzido no Marco 4):**
  - Toca trilhas contínuas sem cortar na troca de salas normais e gerencia pool simples de `AudioStreamPlayer` para SFX.

---

## 4. Grande To-Do (Roadmap em Marcos)

Use as caixas `[ ]` abaixo para acompanhar sua evolução. **Regra principal:** finalize e teste um marco antes de puxar tarefas do próximo.

---

### Baseline Atual (Já Concluído)

- [x] Configuração inicial do projeto Godot 4.7 em `640x360` com filtro `Nearest`.
- [x] `TileMapLayer` inicial com textura de chão de castelo (`32x32`) e colisão física na camada `world`.
- [x] Movimentação horizontal básica (`A`/`D`), pulo simples (`Espaço`) e `Camera2D` básica no Player.
- [x] Protótipo de ataque do Player ativando hitbox temporária no clique esquerdo.
- [x] Protótipo de inimigo patrulheiro com detecção de parede/borda (`RayCast2D`), vida, knockback, flash de dano e morte.

---

### Marco 1 — Fundação Modular, Movimento Ágil & Combate Core

> **Objetivo:** Deixar o controle do personagem viciante e o combate funcionando nos dois sentidos (player bate e apanha), ainda usando visuais simples/placeholders.

#### 1.1 Organização e Componentes
- [ ] Reorganizar subpastas iniciais em `scenes/` e `scripts/` (`player/`, `enemies/`, `components/`, `ui/`, `rooms/`).
- [ ] Renomear a camada `4` (`player_attack` → `player_hitbox`) e configurar as camadas `6` (`enemy_hitbox`), `7` (`player_hurtbox`) e `8` (`interactables`) no `project.godot`, além de adicionar `dash` (`Shift`), `interact` (`E`) e `pause` (`Esc`) no `InputMap`.
- [ ] Criar `HealthComponent`, `HitboxComponent` e `HurtboxComponent` em `scripts/components/`.
- [ ] Migrar o `player` e o `enemy` atuais para usarem os 3 componentes novos.

#### 1.2 Movimentação Ágil do Player
- [ ] Estruturar estados claros no `player.gd` (`IDLE`, `RUN`, `JUMP`, `FALL`, `DASH`, `ATTACK`, `HURT`, `DEAD`).
- [ ] Implementar **Coyote Time** (`0.10s`), **Jump Buffer** (`0.10s`) e **pulo de altura variável**.
- [ ] Implementar **Dash no `Shift`** com suspensão de gravidade, cooldown, limite de 1 dash aéreo e *i-frames* durante a esquiva.

#### 1.3 Combate Bilateral e HUD Básica
- [ ] Adicionar `HitboxComponent` de contato/ataque no inimigo para causar dano ao Player.
- [ ] Implementar reação de dano no Player (`HURT` com knockback curto + `0.80s` de *i-frames* piscando) e estado de morte (`DEAD`).
- [ ] Refinar ataque do Player para combo ágil de 2 golpes terrestres + ataque aéreo sem travar o movimento no ar.
- [ ] Criar `hud.tscn` (`CanvasLayer`) exibindo os 4 pontos de vida do Player sincronizados via sinal `health_changed`.

> **Critério de Conclusão do Marco 1:** Na sala de testes, o Player pula com precisão cirúrgica, atravessa o inimigo no `Shift` sem tomar dano, toma dano + knockback se errar o tempo, vê sua vida cair na HUD, derrota inimigos e morre ao chegar a 0 de vida.

---

### Marco 2 — Bestiário do Castelo, Armadilhas & Checkpoints

> **Objetivo:** Criar as peças de gameplay que vão rechear as salas do castelo.

#### 2.1 Base de Inimigos e os 3 Arquétipos Genéricos
- [ ] Criar `base_enemy.gd` centralizando gravidade, knockback, flash de dano e morte.
- [ ] **Inimigo 1 — Terrestre Patrulheiro (`patrol_enemy`):** evoluir o inimigo atual com `RayCast2D` / área frontal para dar uma investida ou ataque curto quando o Player se aproxima.
- [ ] **Inimigo 2 — Atirador à Distância (`ranged_enemy`):** detecta a direção do Player, faz breve telegrafia visual (carregamento do tiro) e dispara `enemy_projectile.tscn`.
- [ ] **Inimigo 3 — Aéreo (`flying_enemy`):** flutua no ar sem gravidade e avança na direção do Player ao detectá-lo, retornando à altura base depois.

#### 2.2 Elementos de Fase e Sobrevivência
- [ ] Criar Autoload inicial `GameManager` (`scripts/autoload/game_manager.gd`) guardando vida atual e último Checkpoint ativo.
- [ ] Criar **Espinhos (`spikes.tscn`)** marcados como `is_hazard = true`: tiram 1 de vida e devolvem o Player para `last_safe_position` (ou matam se for o último ponto de vida).
- [ ] Criar **Item de Cura (`health_pickup.tscn`)** que restaura `+1` de HP (`@export var heal_amount: int = 1`) ao encostar.
- [ ] Criar **Checkpoint (`checkpoint.tscn`)** que salva a posição atual no `GameManager` e restaura toda a vida do Player ao ser ativado (com feedback visual de ativação).

> **Critério de Conclusão do Marco 2:** Em uma sala de testes expandida, os 3 tipos de inimigos funcionam juntos sem bugs de colisão, projéteis somem ao bater na parede ou acertar o Player, espinhos reposicionam o Player corretamente e o Checkpoint salva/cura.

---

### Marco 3 — Salas Conectadas & Boss Final

> **Objetivo:** Construir a jornada completa das 4 salas do castelo até a luta final.

#### 3.1 Sistema de Salas e Transição
- [ ] Expandir o `GameManager` para suportar troca entre cenas (`change_room(target_scene_path, target_spawn_id)`) mantendo HP e Checkpoint salvo.
- [ ] Criar `RoomDoor` / `RoomTransition` (`Area2D` na camada `interactables`) + nó `SpawnPoint` identificado por ID (`ex: "from_room_01"`).
- [ ] Configurar transição com *fade-out / fade-in* curto (`0.2s`), travando o controle do Player durante a passagem.
- [ ] Configurar limites automáticos da `Camera2D` por sala usando um `ReferenceRect` ou dimensões do `TileMapLayer`.

#### 3.2 Construção das 4 Salas (Level Design)
- [ ] **Sala 1 (`room_01_entrance.tscn`):** Entrada apresentando movimentação, pulo sobre fossos/espinhos leves e Inimigos Terrestres (`patrol_enemy`).
- [ ] **Sala 2 (`room_02_hall.tscn`):** Salão vertical com plataformas exigindo pulo preciso + Dash contra Atiradores (`ranged_enemy`) e Aéreos (`flying_enemy`); inclui **Checkpoint 1**.
- [ ] **Sala 3 (`room_03_gauntlet.tscn`):** Corredor intenso combinando os 3 inimigos e armadilhas, terminando em uma antessala calma com **Checkpoint 2 + Cura** antes do chefe.
- [ ] **Sala 4 (`room_04_boss.tscn`):** Arena fechada (grade/porta fecha ao entrar) com gatilho de início da luta e barra de vida do Boss na HUD.

#### 3.3 Boss Final do Castelo
- [ ] Criar `boss.tscn` e máquina de estados dedicada (`IDLE_COOLDOWN`, `CHARGE_DASH`, `GROUND_SLAM`, `PROJECTILE_FAN`, `PHASE_TRANSITION`, `DEAD`).
- [ ] Implementar telegrafia clara antes de cada golpe (preparação de `0.4s–0.6s` para o jogador ler e reagir com Pulo ou Dash).
- [ ] Implementar **Fase 2 (abaixo de 50% de HP):** breve rugido/transição invencível, aumento leve de velocidade e liberação do 3º padrão de ataque.
- [ ] Disparar evento de vitória quando o Boss morrer.

> **Critério de Conclusão do Marco 3:** É possível jogar do início da Sala 1 até derrotar o Boss na Sala 4 sem precisar reiniciar pelo editor; morrer em qualquer sala ou no Boss renasce corretamente no último Checkpoint ativado.

---

### Marco 4 — Game Feel, Arte, Áudio & Menus

> **Objetivo:** Dar acabamento audiovisual, impacto nos golpes e fechar o ciclo completo de telas.

#### 4.1 Game Feel ("Juice")
- [ ] Implementar **Hitstop** (`Engine.time_scale` ou pausa local por `~0.04s`) ao acertar ataques fortes ou tomar dano.
- [ ] Implementar **Screen Shake** suave na `Camera2D` (impactos pesados, ataques do Boss e morte).
- [ ] Adicionar partículas simples (`GPUParticles2D` ou `CPUParticles2D`): poeira ao pular/pousar, rastro/fantasma no Dash (`Shift`) e faíscas de corte no acerto.

#### 4.2 Arte e Animações Pixel Art
- [ ] Substituir `Sprite2D` placeholder (`icon.svg`) do Player por `AnimatedSprite2D` com animações: `idle`, `run`, `jump`, `fall`, `dash`, `attack_1`, `attack_2`, `hurt`, `death`.
- [ ] Adicionar sprites e animações dos 3 inimigos, projéteis, Checkpoints e do Boss.
- [ ] Expandir o Tileset do castelo (paredes, colunas, plataformas, espinhos, decoração de fundo e `Parallax2D` simples).

#### 4.3 Áudio e Telas Finais
- [ ] Criar `AudioManager` e integrar SFX essenciais (espada, acerto em inimigo, dash, pulo, pouso, dano no player, cura, checkpoint, golpes do boss).
- [ ] Adicionar música de exploração do castelo e música da batalha contra o Boss.
- [ ] Criar **Menu Principal (`main_menu.tscn`)** (*Iniciar Jogo*, *Controles*, *Sair*).
- [ ] Criar **Menu de Pause (`pause_menu.tscn`)** (`get_tree().paused = true` com `process_mode = PROCESS_MODE_ALWAYS` na UI).
- [ ] Criar telas de **Game Over** (*Tentar do Checkpoint* / *Menu Principal*) e **Vitória** ao concluir o castelo.

> **Critério de Conclusão do Marco 4 (Jogo v1.0 Pronto):** Build exportável do Godot onde qualquer pessoa consegue abrir o jogo pelo Menu, entender os controles, atravessar o castelo com som, animações e impacto satisfatório, vencer o Boss e ver os créditos/tela de vitória.

---

## 5. Boas Práticas e Prevenção de Bugs no Godot 4

1. **Nunca altere física direto dentro de callbacks de colisão:** Ao desativar `CollisionShape2D` ou `monitoring` dentro de `area_entered` / `died`, use sempre `set_deferred("disabled", true)` (padrão já iniciado em `scripts/enemy.gd`).
2. **Comunicação "Sinal para cima, chamada para baixo":** Componentes filhos (`HealthComponent`, `HurtboxComponent`) nunca buscam nós externos com `get_node("../../HUD")` — eles apenas emitem sinais (`health_changed`, `died`), e a cena dona ou o `GameManager` escuta.
3. **Trava de controle em transições:** Durante `HURT`, `DEAD` e trocas de sala (`RoomTransition`), o input de movimento/ataque/dash do Player fica bloqueado para impedir que o jogador caia fora do mapa ou troque de sala duas vezes seguidas.
4. **Cuidado com `await` em nós que podem ser destruídos:** Ao usar `await get_tree().create_timer(...)` em ataques ou inimigos, garanta que o estado seja limpo corretamente caso a entidade tome dano ou morra no meio do timer (ou prefira nós `Timer` filhos da própria cena).
