# Fatia 1 — Teste no Quest + Simulação + Modo Janela — Plano de Implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Objetivo:** validar no Quest 3 que o app híbrido roda em painel sem pausar, e depois entregar uma partida completa do tower defense jogável no modo janela (PC e painel do Quest).

**Arquitetura:**
- **Simulação**: GDScript puro (`RefCounted`, sem nós), em ticks fixos de 30/s. Só muda de estado por comandos e pelo próprio tick, e é testada sem tela com GUT.
- **Apresentação**: o modo janela lê o estado, interpola entre ticks e converte cliques em comandos.
- **Dados**: classes, inimigos, upgrades, ondas e mapa são `Resource` (`.tres`).

**Tecnologias:**
- Godot 4 (versão fixada na Task 1) e GDScript.
- GUT 9.x para testes.
- Plugin Godot OpenXR Vendors v5+ para hybrid apps.

**Spec:** `docs/specs/2026-12-19-tower-defense-vr-design.md`

## Restrições globais

- **Plataforma**: Quest 3/3S standalone. Desenvolvimento e testes da simulação rodam no PC, no editor e em modo headless.
- **Linguagem**: GDScript. Nada de C#.
- **Simulação**:
  - Tick fixo: `TICK_RATE = 30`.
  - Nenhum script em `sim/` pode estender `Node` ou acessar `Input`, câmera ou cena.
  - Aleatoriedade só pelo `RandomNumberGenerator` da simulação, com seed.
- **Espaço da simulação**: 2D (`Vector2`) no plano do chão, com 1.0 = 1 casa da grade. A apresentação mapeia `(x, y)` para `(x, 0, y)` em 3D.
- **Tipos de dano da fatia**: `PHYSICAL`, `HOLY`, `FIRE`. Prata fica fora.
- **Interface do modo janela**: só apontar e clicar, com alvos grandes. Nada depende de teclado ou botão direito.
- **Placeholders visuais** são aceitáveis nesta fatia.
- **Nomes de código** em inglês. Textos para o jogador em português.

## Ordem do tick (decidida, todas as tasks respeitam)

1. Spawns de ondas
2. Movimento dos inimigos e vazamentos
3. Coragem: drenagem, recuperação e pânico
4. Ataques das unidades que não estão em pânico. Registram "impactos" com tipo, posição e raio.
5. Resolução de mortes: recompensa uma única vez e geração de corpos
6. Destruição de corpos pelos impactos de fogo/sagrado deste tick
7. Necromancia
8. Decaimento dos corpos
9. Checagem de vitória/derrota

## Foco de revisão

Casos que a spec implica e que nenhum teste "natural" cobre. Cada um tem um teste na task indicada.

1. **Inimigo morto por várias unidades no mesmo tick** paga a recompensa e gera o corpo só uma vez. (Task 5)
2. **Inimigo levantado pelo Necromante não deixa corpo** ao morrer, o que evita um ciclo infinito. Decisão do Claude. (Task 9)
3. **Corpo queimado no mesmo tick em que um Necromante tentaria levantá-lo** não é levantado. (Task 9)
4. **App volta de uma pausa longa**, por exemplo um painel suspenso: o delta enorme não executa centenas de ticks de uma vez, porque há um limite de ticks por frame. (Task 11)
5. **Vender uma unidade em pânico ou que estava dando aura de suporte** não causa erro, e a aura deixa de valer no tick seguinte. (Task 8)

---

## Estrutura de arquivos

> Na prática, o jogo ficou na raiz do repositório, sem a subpasta `game/`, e `range` virou `attack_range`
> (`range` é uma função da GDScript).

```
spike/                          # Task 0, projeto Godot separado e descartável
game/
  project.godot
  addons/gut/                   # GUT
  addons/godotopenxrvendors/    # plugin XR
  run_tests.sh                  # roda os testes headless
  sim/
    sim_types.gd                # constantes e enums (TICK_RATE, DamageType, GameState)
    sim_path.gd                 # caminho como polilinha
    enemy_state.gd              # estado de um inimigo
    unit_state.gd               # estado de uma unidade
    corpse_state.gd             # estado de um corpo
    placement_grid.gd           # grade, áreas, footprints e espaçamento
    damage.gd                   # multiplicadores de dano
    targeting.gd                # escolha de alvo
    courage_system.gd           # terror, pânico e aura de suporte
    corpse_system.gd            # destruição de corpos e necromancia
    wave_runner.gd              # spawns das ondas
    commands.gd                 # classes de comando e CommandResult
    simulation.gd               # dono do estado; step() e apply()
  data/
    defs/                       # scripts dos Resources
      enemy_def.gd
      unit_class_def.gd
      upgrade_def.gd
      wave_def.gd
      map_def.gd
    enemies/  units/  waves/  maps/   # .tres de conteúdo (Task 10)
  app/
    sim_runner.gd               # Node: acumula delta e chama step()
    main.tscn / main.gd         # boot do jogo
  modes/window/
    window_mode.tscn / .gd      # câmera, pan/zoom, clique → comando
    sim_view.gd                 # desenha o estado com placeholders e interpola
    hud.tscn / hud.gd           # dinheiro, vidas, onda, loja, upgrades, vender, velocidade
  tests/sim/test_*.gd
docs/specs/ docs/plans/          # spec e este plano
```

---

### Task 0: Teste descartável de hybrid app no Quest

Projeto separado em `spike/`. Sem testes automáticos e não é reaproveitado. O resultado volta para o dono do projeto.

**Arquivos:** `spike/` (projeto Godot mínimo)

- [x] **Passo 1:** Instalar a Godot 4 stable mais recente que seja compatível com o plugin OpenXR Vendors v5.x. Anotar as duas versões.
- [x] **Passo 2:** Criar o projeto com uma cena 3D: um cubo girando e um `Label` com um contador que sobe 1 por segundo. Adicionar um botão "Entrar em VR".
- [x] **Passo 3:** Configurar como hybrid app seguindo o manual do plugin (`manual/hybrid_apps.html`): iniciar em modo painel, com o botão chamando `switch_mode` para imersivo e passando o valor do contador. No imersivo, um botão ou o gatilho do controle volta para o painel.
- [x] **Passo 4:** Ativar as opções de rodar sem foco que a Godot/plugin oferecem (investigar `application/run/...` e as opções de export Android/Meta).
- [x] **Passo 5:** Exportar para o Quest 3 e verificar os 4 critérios:
  1. Abre como painel.
  2. Com o YouTube tocando em outra janela e o foco nela, o cubo continua girando e o contador continua subindo.
  3. A troca painel → imersivo → painel funciona.
  4. O contador mantém o valor depois das trocas.
- [x] **Passo 6:** Anotar o resultado e as configurações que funcionaram em `docs/spike-resultado.md`. **Se o critério 2 falhar e não houver configuração que resolva, parar e levar ao dono do projeto.**

### Task 1: Projeto base e testes headless

**Arquivos:**
- Criar: `game/project.godot`, `game/run_tests.sh`, `game/sim/sim_types.gd`
- Testar: `game/tests/sim/test_smoke.gd`

**Interfaces:**
- Produz `SimTypes` (`class_name`):
  - `const TICK_RATE := 30`
  - `enum DamageType { PHYSICAL, HOLY, FIRE }`
  - `enum GameState { BUILDING, WAVE_RUNNING, VICTORY, DEFEAT }`

- [x] **Passo 1:** Fazer `git init` na raiz. Copiar a spec e este plano para `docs/`. Criar o projeto em `game/` com a versão de Godot anotada na Task 0. Instalar o GUT 9.x em `addons/gut` e o plugin XR.
- [x] **Passo 2:** Escrever `run_tests.sh`:
  ```bash
  godot --headless --path game -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit
  ```
- [x] **Passo 3:** Teste `test_smoke.gd`: `assert_eq(SimTypes.TICK_RATE, 30)`.
- [x] **Passo 4:** Rodar `./game/run_tests.sh`. Esperado: 1 teste passando e código de saída 0.
- [x] **Passo 5:** Commit: `"projeto base, GUT e tipos da simulação"`.

### Task 2: Caminho, inimigos andando e vidas

**Arquivos:**
- Criar: `sim/sim_path.gd`, `sim/enemy_state.gd`, `data/defs/enemy_def.gd`, `data/defs/map_def.gd` (mínimo), `sim/simulation.gd`
- Testar: `tests/sim/test_movement.gd`

**Interfaces:**
- `SimPath.new(points: PackedVector2Array)`:
  - `length() -> float`
  - `position_at(distance: float) -> Vector2`
- `EnemyDef` (`Resource`), com `@export`:
  - `id: StringName`, `display_name: String`
  - `max_hp: float`, `speed: float` (casas/s)
  - `leak_damage: int`, `reward: int`
  - `resistances: Dictionary` (DamageType → multiplicador, ausente = 1.0)
  - `terror_radius: float = 0`, `terror_drain: float = 0` (por segundo)
  - `raise_radius: float = 0`, `raise_interval: float = 0` (s), `raised_as: EnemyDef = null`
  - `leaves_corpse: bool = true`
- `EnemyState`:
  - `id: int`, `def: EnemyDef`, `hp: float`, `distance: float`
  - `alive: bool`, `is_raised: bool`
  - `position(path: SimPath) -> Vector2`
- `Simulation.new(map: MapDef, seed: int)` (`MapDef` mínimo nesta task: `path_points`, `starting_lives`, `starting_money`):
  - `step() -> void`
  - `spawn_enemy(def: EnemyDef, distance := 0.0) -> EnemyState` (usado por testes e pelas ondas)
  - Campos públicos: `lives: int`, `money: int`, `state: SimTypes.GameState`, `tick: int`, `enemies: Array[EnemyState]`

- [x] **Passo 1:** Testes que falham:
  - `test_path_length`: caminho `[(0,0),(10,0),(10,5)]` → `length() == 15`, e `position_at(12) == Vector2(10,2)`.
  - `test_enemy_moves_speed_per_tick`: speed 3 → depois de 30 `step()`, `distance` ≈ 3.0.
  - `test_leak_reduces_lives`: inimigo com `leak_damage = 2` chega ao fim → `lives` cai 2 e o inimigo sai de `enemies`.
  - `test_defeat_when_lives_zero`: com `lives = 1` e um vazamento → `state == DEFEAT`, e `step()` seguintes não mudam nada.
- [x] **Passo 2:** Rodar e confirmar que falham.
- [x] **Passo 3:** Implementar. `step()` segue a ordem do tick, com só os passos 2 e 9 por enquanto.
- [x] **Passo 4:** Rodar e confirmar que passam.
- [x] **Passo 5:** Commit: `"simulação: caminho, movimento e vidas"`.

### Task 3: Grade de posicionamento e comandos de colocar/vender

**Arquivos:**
- Criar: `sim/placement_grid.gd`, `sim/commands.gd`, `sim/unit_state.gd`, `data/defs/unit_class_def.gd`, `data/defs/map_def.gd` (completo)
- Modificar: `sim/simulation.gd`
- Testar: `tests/sim/test_placement.gd`

**Interfaces:**
- `MapDef` (`Resource`):
  - `path_points: PackedVector2Array`, `starting_lives: int`, `starting_money: int`
  - `grid_size: Vector2i`, `build_areas: Array[Rect2i]` (em casas)
  - `min_spacing: int` (casas livres entre footprints)
  - `waves: Array` (tipado como `Array[WaveDef]` na Task 10, quando `WaveDef` passa a existir)
- `UnitClassDef` (`Resource`):
  - `id: StringName`, `display_name: String`, `cost: int`, `footprint: Vector2i`
  - `range: float`, `damage: float`, `damage_type: SimTypes.DamageType`
  - `cooldown: float` (s), `splash_radius: float = 0`
  - `max_courage: float = 100`, `courage_regen: float` (por s), `panic_duration: float` (s)
  - `support_radius: float = 0`, `support_courage: float = 0` (por s)
  - `upgrade_paths: Array[Array]` (Task 6)
  - `portrait: Texture2D`, `sell_ratio: float = 0.7`
- `UnitState`:
  - `id: int`, `def: UnitClassDef`, `cell: Vector2i` (canto do footprint)
  - `center() -> Vector2`
  - `courage: float`, `panic_ticks: int`, `cooldown_ticks: int`
  - `upgrades: PackedInt32Array` (nível por caminho)
  - `spent: int` (custo total pago)
- `Commands`:
  - `PlaceUnit.new(class_def: UnitClassDef, cell: Vector2i)`
  - `SellUnit.new(unit_id: int)`
  - `BuyUpgrade.new(unit_id: int, path: int)`
  - `StartWave.new()`
- `CommandResult`: `ok: bool`, `reason: StringName`, com os valores `&"no_money"`, `&"outside_area"`, `&"overlap"`, `&"too_close"`, `&"no_unit"`, `&"maxed"`, `&"wave_running"` e `&"game_over"`.
- `PlacementGrid.new(map: MapDef)`: `can_place(cell: Vector2i, footprint: Vector2i, units: Array[UnitState]) -> StringName` (`&""` se ok).
- `Simulation.apply(cmd) -> CommandResult` e `units: Array[UnitState]`.

- [x] **Passo 1:** Testes que falham:
  - Colocação válida desconta `cost` e adiciona a unidade.
  - Footprint 2×2 com uma casa fora de `build_areas` → `outside_area`.
  - Footprint sobreposto a outra unidade → `overlap`.
  - Com `min_spacing = 1`, unidades encostadas → `too_close`; com 1 casa entre elas → ok.
  - Dinheiro insuficiente → `no_money`, e nada muda.
  - Vender → devolve `floor(spent * sell_ratio)` e remove a unidade. Vender id inexistente → `no_unit`.
  - Qualquer comando com `state` VICTORY ou DEFEAT → `game_over`.
- [x] **Passo 2:** Rodar e confirmar que falham.
- [x] **Passo 3:** Implementar. Os comandos são aplicados imediatamente e todo o estado muda dentro de `Simulation.apply`.
- [x] **Passo 4:** Rodar e confirmar que passam.
- [x] **Passo 5:** Commit: `"simulação: grade de posicionamento e comandos"`.

### Task 4: Dano com tipos e fraquezas

**Arquivos:**
- Criar: `sim/damage.gd`
- Testar: `tests/sim/test_damage.gd`

**Interfaces:**
- `Damage.compute(amount: float, type: SimTypes.DamageType, target: EnemyDef) -> float` (estático), que retorna `amount * target.resistances.get(type, 1.0)`.

- [x] **Passo 1:** Testes:
  - Sem resistência → valor cheio.
  - Demônio com `PHYSICAL: 0.5` e `HOLY: 2.0` → 10 físico vira 5, e 10 sagrado vira 20.
  - Imunidade `0.0` → 0.
- [x] **Passo 2:** Rodar e confirmar que falham.
- [x] **Passo 3:** Implementar.
- [x] **Passo 4:** Rodar e confirmar que passam.
- [x] **Passo 5:** Commit: `"simulação: tipos de dano"`.

### Task 5: Unidades atacam, mortes e recompensa

**Arquivos:**
- Criar: `sim/targeting.gd`, `sim/corpse_state.gd`
- Modificar: `sim/simulation.gd`
- Testar: `tests/sim/test_combat.gd`

**Interfaces:**
- Unidades com `stat_damage() == 0` não atacam.
- `Targeting.first_in_range(center: Vector2, range: float, enemies: Array[EnemyState], path: SimPath) -> EnemyState`: retorna o vivo com maior `distance` dentro do alcance, ou `null`.
- Os ataques são **instantâneos** (sem projétil viajando na simulação; a apresentação desenha o efeito). Decisão do Claude.
- Com `splash_radius > 0`, o dano atinge todos os inimigos vivos no raio em volta do alvo.
- Cada ataque registra um `Impact`: `{type: DamageType, pos: Vector2, radius: float}`. O raio é `max(splash_radius, 0.5)`. Esses impactos ficam em `Simulation.impacts_this_tick: Array[Dictionary]`, limpos a cada tick e usados na Task 9.
- `CorpseState`: `id: int`, `pos: Vector2`, `distance: float` (no caminho), `ticks_left: int`, `source: EnemyDef`.
- Constante: `CORPSE_LIFETIME_S := 8.0`. Campo `Simulation.corpses: Array[CorpseState]`.
- Sinais de apresentação: `Simulation.events: Array[Dictionary]`, limpo a cada tick, com eventos `{kind: &"attack", unit_id, target_pos}` e `{kind: &"death", enemy_id, pos}`.

- [x] **Passo 1:** Testes:
  - Unidade com cooldown 1s ataca a cada 30 ticks.
  - Escolhe o inimigo mais avançado no alcance e ignora os que estão fora.
  - Splash atinge os dois inimigos próximos e não atinge um terceiro longe.
  - Morte → `money += reward`, e surge um corpo na posição se `leaves_corpse`.
  - **Foco de revisão 1:** duas unidades matam o mesmo inimigo no mesmo tick → a recompensa é paga uma vez e há 1 corpo.
- [x] **Passo 2:** Rodar e confirmar que falham.
- [x] **Passo 3:** Implementar os passos 4 e 5 da ordem do tick. Os mortos saem de `enemies` só no passo 5.
- [x] **Passo 4:** Rodar e confirmar que passam.
- [x] **Passo 5:** Commit: `"simulação: ataques, mortes e recompensa"`.

### Task 6: Upgrades (2 caminhos × 3 níveis)

**Arquivos:**
- Criar: `data/defs/upgrade_def.gd`
- Modificar: `sim/simulation.gd`, `sim/unit_state.gd`
- Testar: `tests/sim/test_upgrades.gd`

**Interfaces:**
- `UpgradeDef` (`Resource`):
  - `display_name: String`, `cost: int`, `icon: Texture2D`
  - `damage_add: float`, `range_add: float`, `cooldown_mult: float = 1.0`, `splash_add: float`
  - `damage_type_override: int = -1` (-1 = mantém)
  - `support_courage_add: float`, `support_radius_add: float`, `max_courage_add: float`
- `UnitClassDef.upgrade_paths`: 2 arrays de 3 `UpgradeDef`.
- `UnitState`: `stat_damage() -> float`, `stat_range()`, `stat_cooldown()`, `stat_splash()`, `stat_damage_type()`, `stat_support_courage()`, `stat_support_radius()` e `stat_max_courage()`. Calculam a base mais os upgrades comprados.
- Regra: os níveis de um caminho são comprados em ordem, e os dois caminhos podem subir até 3 sem restrição cruzada. Decisão do Claude, revisável no balanceamento.

- [x] **Passo 1:** Testes:
  - Comprar o nível 1 do caminho 0 desconta o custo, aumenta `spent` e muda `stat_damage()`.
  - Comprar além do nível 3 → `maxed`.
  - Sem dinheiro → `no_money`.
  - Upgrade com `damage_type_override = HOLY` muda o tipo do ataque.
  - Vender depois de upgrades devolve `floor(spent * sell_ratio)`.
- [x] **Passo 2:** Rodar e confirmar que falham.
- [x] **Passo 3:** Implementar. Todo ataque passa a usar os `stat_*()`.
- [x] **Passo 4:** Rodar e confirmar que passam.
- [x] **Passo 5:** Commit: `"simulação: upgrades"`.

### Task 7: Coragem, terror e pânico

**Arquivos:**
- Criar: `sim/courage_system.gd`
- Modificar: `sim/simulation.gd`
- Testar: `tests/sim/test_courage.gd`

**Interfaces:**
- `CourageSystem.step(units: Array[UnitState], enemies: Array[EnemyState], path: SimPath) -> void`, chamado no passo 3 da ordem do tick. Para cada unidade:
  - **Drenagem**: soma o `terror_drain` de cada inimigo vivo cujo `terror_radius` alcança `center()`.
  - **Suporte**: soma o `stat_support_courage()` de cada **outra** unidade cujo `stat_support_radius()` alcança `center()`.
  - **Recuperação**: `courage_regen` só vale quando não há drenagem.
  - Os valores por segundo são divididos por `TICK_RATE`.
  - A coragem fica limitada entre 0 e `stat_max_courage()`.
  - Ao chegar a 0 sem estar em pânico → `panic_ticks = panic_duration * TICK_RATE` e evento `{kind: &"panic", unit_id}`.
  - Durante o pânico: `panic_ticks` diminui, e a unidade **não ataca** e não dá aura de suporte.
  - Quando o pânico acaba → coragem volta a 50% do máximo.

- [x] **Passo 1:** Testes:
  - Aparição com drain 20/s no raio → coragem 100 chega a 0 em ~5s e a unidade entra em pânico.
  - Em pânico a unidade não ataca. Depois de `panic_duration` volta a atacar com 50% de coragem.
  - Fora do raio, a coragem se recupera até o máximo.
  - Bispo com suporte 25/s ao lado anula drain 20/s.
- [x] **Passo 2:** Rodar e confirmar que falham.
- [x] **Passo 3:** Implementar.
- [x] **Passo 4:** Rodar e confirmar que passam.
- [x] **Passo 5:** Commit: `"simulação: coragem e pânico"`.

### Task 8: Vender durante pânico e aura (foco de revisão 5)

Separada por ser um cruzamento das Tasks 3, 6 e 7.

**Arquivos:** testar em `tests/sim/test_sell_edge_cases.gd`. Modificar `sim/simulation.gd` só se algum teste falhar.

- [x] **Passo 1:** Testes:
  - Vender uma unidade em pânico → ok, sem erro, e o dinheiro é devolvido.
  - Vender o Bispo que segurava a coragem de um vizinho sob terror → no tick seguinte o vizinho volta a perder coragem.
- [x] **Passo 2:** Rodar. Se algum falhar, corrigir na `Simulation` e rodar de novo até passar.
- [x] **Passo 3:** Commit: `"testes: vender durante pânico e aura"`.

### Task 9: Corpos e Necromante

**Arquivos:**
- Criar: `sim/corpse_system.gd`
- Modificar: `sim/simulation.gd`
- Testar: `tests/sim/test_corpses.gd`

**Interfaces:**
- `CorpseSystem.destroy_by_impacts(corpses, impacts) -> void` (passo 6): remove corpos dentro do raio de impactos `FIRE` ou `HOLY`.
- `CorpseSystem.raise(sim: Simulation) -> void` (passo 7):
  - Cada inimigo com `raise_interval > 0` tem um contador. Ao zerar, transforma todos os corpos dentro de `raise_radius` em inimigos `raised_as`, na `distance` do corpo.
  - Os inimigos criados assim têm `is_raised = true` e **não deixam corpo** (decisão do Claude).
  - Gera o evento `{kind: &"raise", pos}`.
- `CorpseSystem.decay(corpses) -> void` (passo 8): `ticks_left -= 1` e remove os que chegam a 0.

- [x] **Passo 1:** Testes:
  - Corpo some depois de `CORPSE_LIFETIME_S`.
  - Ataque de fogo em área destrói o corpo no raio; ataque físico não destrói.
  - Necromante levanta os corpos no raio a cada `raise_interval`.
  - **Foco de revisão 2:** matar um inimigo levantado não gera corpo.
  - **Foco de revisão 3:** corpo atingido por fogo no mesmo tick em que o Necromante levantaria → não é levantado.
- [x] **Passo 2:** Rodar e confirmar que falham.
- [x] **Passo 3:** Implementar.
- [x] **Passo 4:** Rodar e confirmar que passam.
- [x] **Passo 5:** Commit: `"simulação: corpos e necromancia"`.

### Task 10: Ondas, fluxo da partida e conteúdo da Cidade 1

**Arquivos:**
- Criar: `data/defs/wave_def.gd`, `sim/wave_runner.gd`, `data/enemies/*.tres`, `data/units/*.tres`, `data/waves/city01_*.tres`, `data/maps/city01.tres`
- Modificar: `sim/simulation.gd`
- Testar: `tests/sim/test_waves.gd`, `tests/sim/test_city01.gd`

**Interfaces:**
- `WaveDef` (`Resource`):
  - `groups: Array[Dictionary]`, cada um `{enemy: EnemyDef, count: int, interval: float, delay: float}`
  - `bonus: int` (pago ao terminar a onda)
- Fluxo:
  - `StartWave` só é aceito em `BUILDING` (senão `wave_running`) e passa para `WAVE_RUNNING`.
  - A onda termina quando todos os spawns saíram e não há inimigos vivos → `money += bonus` e volta para `BUILDING`.
  - Depois da última onda → `VICTORY`.
- `Simulation.wave_index: int` e `Simulation.state_hash() -> int` (hash de vidas, dinheiro, tick e posição/hp de inimigos e unidades), usado no teste de determinismo.

**Conteúdo inicial** (decisão do Claude, valores de partida para balancear jogando):

| Classe | Custo | Footprint | Alcance | Dano | Tipo | Cooldown | Outros |
|---|---|---|---|---|---|---|---|
| Padre das estacas | 200 | 2×2 | 4.5 | 12 | PHYSICAL | 0.8s | caminho 0: dano/alcance; caminho 1: estacas consagradas (HOLY no nível 1) |
| Bispo do sino | 200 | 2×2 | 3.0 | 0 | PHYSICAL (não usado) | — | não ataca (dano 0 = sem ataque); 200 de coragem; suporte 60/s no raio 4.5; caminho 0: mais suporte; caminho 1: mais raio de suporte |
| Incendiária | 250 | 2×2 | 3.5 | 7 | FIRE | 0.5s | splash 1.2 |

| Inimigo | HP | Vel. | Vaza | Recompensa | Especial |
|---|---|---|---|---|---|
| Carniçal | 30 | 2.5 | 1 | 5 | FIRE ×2 |
| Demônio encouraçado | 260 | 0.8 | 5 | 25 | PHYSICAL ×0.25, HOLY ×2, FIRE ×0.5 |
| Necromante | 110 | 1.0 | 3 | 20 | levanta corpos (raio 4, a cada 3s) como Carniçal |
| Aparição | 90 | 1.5 | 2 | 15 | terror raio 4.5, drena 30/s; PHYSICAL ×0.5, FIRE ×0.5 |

- Mapa da Cidade 1: grade 40×24, caminho em S, 4 a 6 áreas de construção, `min_spacing = 1`, 20 vidas e 650 de dinheiro inicial.
- 10 ondas, introduzindo um inimigo novo a cada 2 ondas.
- Pânico dura 8 s. O desenho do balanceamento está em `tests/sim/test_balance.gd`: uma classe só perde, o time completo vence com folga, e um time completo descuidado vence quase sempre.

- [x] **Passo 1:** Testes de onda:
  - `StartWave` gera os inimigos nos intervalos certos.
  - O bônus é pago ao final da onda.
  - `StartWave` durante uma onda → `wave_running`.
  - Terminar a última onda → `VICTORY`.
- [x] **Passo 2:** Rodar e confirmar que falham.
- [x] **Passo 3:** Implementar o `WaveRunner` (passo 1 da ordem do tick).
- [x] **Passo 4:** Rodar e confirmar que passam.
- [x] **Passo 5:** Criar os `.tres` com o conteúdo da tabela.
- [x] **Passo 6:** Testes da Cidade 1:
  - Sem nenhuma unidade, rodando as 10 ondas → `DEFEAT`.
  - Uma lista fixa de comandos (posições escolhidas no mapa) → `VICTORY`.
  - **Determinismo:** a mesma lista de comandos com a mesma seed, rodada duas vezes → mesmo `state_hash()`.
- [x] **Passo 7:** Rodar todos os testes. Esperado: todos passam.
- [x] **Passo 8:** Commit: `"ondas, fluxo da partida e conteúdo da Cidade 1"`.

### Task 11: SimRunner (tempo, velocidade e pausa)

**Arquivos:**
- Criar: `app/sim_runner.gd`
- Testar: `tests/sim/test_runner.gd`

**Interfaces:**
- `SimRunner extends Node`:
  - `sim: Simulation`, `speed: int = 1` (1 ou 2), `paused: bool`
  - `advance(delta: float) -> int`: acumula `delta * speed` e executa os ticks inteiros. Retorna quantos ticks executou.
  - `alpha() -> float`: fração do próximo tick, para interpolação.
  - `const MAX_TICKS_PER_FRAME := 8`: o excesso é descartado.
  - `_process` chama `advance(delta)`.
  - A velocidade é estado do runner, não da simulação.

- [x] **Passo 1:** Testes:
  - 72 chamadas de `advance(1.0/72)` com speed 1 → 30 ticks no total.
  - As mesmas 72 chamadas com speed 2 → 60 ticks.
  - **Foco de revisão 4:** `advance(30.0)` → no máximo 8 ticks, e o acumulador é zerado.
  - Pausado → 0 ticks.
- [x] **Passo 2:** Rodar e confirmar que falham.
- [x] **Passo 3:** Implementar.
- [x] **Passo 4:** Rodar e confirmar que passam.
- [x] **Passo 5:** Commit: `"runner da simulação"`.

### Task 12: Modo janela — visualização do mapa

**Arquivos:**
- Criar: `modes/window/window_mode.tscn`, `modes/window/window_mode.gd`, `modes/window/sim_view.gd`, `app/main.tscn`, `app/main.gd`
- Testar: `tests/sim/test_view_mapping.gd`

**Interfaces:**
- `WindowMode`:
  - `cell_at_screen(screen_pos: Vector2) -> Vector2i`: raycast no plano y=0 → casa. Retorna `Vector2i(-1,-1)` fora da grade.
  - Câmera isométrica com pan (arrastar) e zoom (scroll ou botões + e −). No painel do Quest só existe clique, então os botões de zoom são obrigatórios.
- `SimView`, com placeholders:
  - Caminho como faixa no chão e áreas de construção destacadas.
  - Unidades como cilindros coloridos por classe, inimigos como cápsulas coloridas por tipo e corpos como discos escuros.
  - Inimigos com `MultiMeshInstance3D` por tipo (já testa o caminho de desempenho).
  - Posições interpoladas com `runner.alpha()`.
  - Barra de coragem sobre as unidades e indicador de pânico.
  - Efeito simples para os eventos `attack`, `death` e `raise`.
- `main.gd`: carrega `city01.tres`, cria `Simulation` e `SimRunner`, e instancia o `WindowMode`.

- [x] **Passo 1:** Teste de `cell_at_screen` com uma câmera fixa conhecida: centro da tela → casa esperada; fora do plano → `(-1,-1)`.
- [x] **Passo 2:** Rodar e confirmar que falha.
- [x] **Passo 3:** Implementar.
- [x] **Passo 4:** Rodar e confirmar que passa.
- [x] **Passo 5:** Verificação manual no editor: rodar `main.tscn` e iniciar uma onda via console ou atalho de debug. Os inimigos andam suave a 60+ fps e os corpos aparecem e somem.
- [x] **Passo 6:** Commit: `"modo janela: visualização"`.

### Task 13: Modo janela — HUD e controles

**Arquivos:**
- Criar: `modes/window/hud.tscn`, `modes/window/hud.gd`
- Modificar: `modes/window/window_mode.gd`

**Interfaces:**
- **HUD**:
  - Dinheiro, vidas, onda atual de total e botões "Iniciar onda" e 1x/2x.
  - Loja com as 3 classes: retrato, nome e custo, desabilitada sem dinheiro.
  - Painel da unidade selecionada: 2 caminhos de upgrade com nível, custo e botão, mais "Vender (valor)".
  - Telas de vitória e derrota com "Reiniciar".
  - Alvos de clique com no mínimo 64 px de altura em 1080p.
- **Fluxo de colocar**:
  1. Clicar numa classe da loja.
  2. Um "fantasma" com o footprint segue o ponteiro, verde se `PlacementGrid.can_place` retornar ok e vermelho com o motivo caso contrário.
  3. Clicar coloca via `Simulation.apply(PlaceUnit)`. Clicar na loja de novo cancela.
- **Fluxo de selecionar**: clicar numa unidade abre o painel. Clicar no vazio fecha.
- **Toda ação passa por `Simulation.apply`**. A interface nunca altera o estado direto.

- [x] **Passo 1:** Implementar o HUD e os fluxos.
- [x] **Passo 2:** Verificação manual no editor, só com o mouse e só com o botão esquerdo:
  1. Colocar as 3 classes.
  2. Ver os motivos de recusa (fora da área, encostado, sem dinheiro).
  3. Comprar upgrades nos 2 caminhos.
  4. Vender.
  5. Jogar as 10 ondas em 1x e 2x.
  6. Perder uma partida e reiniciar.
- [x] **Passo 3:** Rodar `./game/run_tests.sh`. Esperado: todos passam.
- [x] **Passo 4:** Commit: `"modo janela: HUD e controles"`.

### Task 14: Build do jogo como hybrid app no Quest (painel)

**Arquivos:**
- Modificar: `game/project.godot` e `export_presets.cfg`, com as configurações anotadas em `docs/spike-resultado.md`

- [x] **Passo 1:** Configurar o export do Quest como hybrid app iniciando em painel, com as opções de rodar sem foco que funcionaram na Task 0. O botão "Entrar em VR" fica oculto nesta fatia, porque o modo mesa é a próxima fatia.
- [x] **Passo 2:** Verificação no Quest 3:
  1. O jogo abre como painel.
  2. Dá pra jogar uma partida inteira com o ponteiro do controle e com a pinça da mão.
  3. Com o YouTube aberto ao lado e o foco nele, a onda continua andando.
  4. A taxa de quadros fica estável.
- [x] **Passo 3:** Commit: `"build Quest: hybrid app em modo painel"`.
