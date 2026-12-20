class_name Simulation
extends RefCounted
## Dona de todo o estado da partida. Só muda por apply() e step().

const CORPSE_LIFETIME_S := 8.0
## Raio mínimo em que um ataque afeta corpos, mesmo sem splash.
const MIN_IMPACT_RADIUS := 0.5

var map: MapDef
var path: SimPath
var rng := RandomNumberGenerator.new()
var state := SimTypes.GameState.BUILDING
var tick := 0
var lives: int
var money: int
## Ondas já concluídas, ou seja, índice da onda atual ou da próxima.
var wave_index := 0
var enemies: Array[EnemyState] = []
var units: Array[UnitState] = []
var corpses: Array[CorpseState] = []
var grid: PlacementGrid
## O que aconteceu no último tick, para a apresentação desenhar.
var events: Array[Dictionary] = []
## Ataques do último tick: {type, pos, radius}.
var impacts_this_tick: Array[Dictionary] = []

var _next_id := 1
var _wave: WaveRunner


func _init(p_map: MapDef, rng_seed: int) -> void:
	map = p_map
	path = SimPath.new(map.path_points)
	grid = PlacementGrid.new(map)
	rng.seed = rng_seed
	lives = map.starting_lives
	money = map.starting_money


func is_over() -> bool:
	return state == SimTypes.GameState.VICTORY or state == SimTypes.GameState.DEFEAT


func step() -> void:
	if is_over():
		return
	tick += 1
	events.clear()
	impacts_this_tick.clear()
	_spawn_wave()
	_move_enemies()
	CourageSystem.step(units, enemies, path, events)
	_attack()
	_resolve_deaths()
	CorpseSystem.destroy_by_impacts(corpses, impacts_this_tick)
	CorpseSystem.raise(self)
	CorpseSystem.decay(corpses)
	_check_end()


func apply(command: Commands.Command) -> Commands.CommandResult:
	return Commands.CommandResult.new(_execute(command))


func find_unit(unit_id: int) -> UnitState:
	for unit in units:
		if unit.id == unit_id:
			return unit
	return null


## Resumo do estado, para conferir que duas partidas iguais dão o mesmo resultado.
func state_hash() -> int:
	var data := [tick, state, lives, money, wave_index]
	for enemy in enemies:
		data.append([enemy.id, enemy.def.id, enemy.distance, enemy.hp, enemy.raise_ticks])
	for unit in units:
		data.append([unit.id, unit.def.id, unit.cell, unit.courage, unit.panic_ticks, unit.cooldown_ticks, unit.upgrades])
	for corpse in corpses:
		data.append([corpse.id, corpse.pos, corpse.ticks_left])
	return data.hash()


func spawn_enemy(def: EnemyDef, distance := 0.0) -> EnemyState:
	var enemy := EnemyState.new(_take_id(), def, distance)
	enemies.append(enemy)
	return enemy


## Executa o comando e retorna o motivo da recusa, ou &"" se deu certo.
func _execute(command: Commands.Command) -> StringName:
	if is_over():
		return &"game_over"
	if command is Commands.PlaceUnit:
		return _place_unit(command.class_def, command.cell)
	if command is Commands.SellUnit:
		return _sell_unit(command.unit_id)
	if command is Commands.BuyUpgrade:
		return _buy_upgrade(command.unit_id, command.path)
	if command is Commands.StartWave:
		return _start_wave()
	return &"unknown_command"


func _place_unit(def: UnitClassDef, cell: Vector2i) -> StringName:
	if money < def.cost:
		return &"no_money"
	var reason := grid.can_place(cell, def.footprint, units)
	if reason != &"":
		return reason
	money -= def.cost
	units.append(UnitState.new(_take_id(), def, cell))
	return &""


func _sell_unit(unit_id: int) -> StringName:
	var unit := find_unit(unit_id)
	if unit == null:
		return &"no_unit"
	money += unit.sell_value()
	units.erase(unit)
	return &""


func _buy_upgrade(unit_id: int, upgrade_path: int) -> StringName:
	var unit := find_unit(unit_id)
	if unit == null:
		return &"no_unit"
	var upgrade := unit.next_upgrade(upgrade_path)
	if upgrade == null:
		return &"maxed"
	if money < upgrade.cost:
		return &"no_money"
	money -= upgrade.cost
	unit.spent += upgrade.cost
	unit.upgrades[upgrade_path] += 1
	if not unit.is_panicking():
		unit.courage += upgrade.max_courage_add
	return &""


func _start_wave() -> StringName:
	if state == SimTypes.GameState.WAVE_RUNNING:
		return &"wave_running"
	if wave_index >= map.waves.size():
		return &"no_wave"
	_wave = WaveRunner.new(map.waves[wave_index])
	state = SimTypes.GameState.WAVE_RUNNING
	return &""


func _take_id() -> int:
	_next_id += 1
	return _next_id - 1


func _spawn_wave() -> void:
	if state == SimTypes.GameState.WAVE_RUNNING:
		for def in _wave.step():
			spawn_enemy(def)


func _move_enemies() -> void:
	var remaining: Array[EnemyState] = []
	for enemy in enemies:
		enemy.distance += enemy.def.speed / SimTypes.TICK_RATE
		if enemy.distance >= path.length():
			enemy.alive = false
			lives = maxi(0, lives - enemy.def.leak_damage)
		else:
			remaining.append(enemy)
	enemies = remaining


func _attack() -> void:
	for unit in units:
		unit.cooldown_ticks = maxi(0, unit.cooldown_ticks - 1)
		if unit.is_panicking() or unit.cooldown_ticks > 0 or unit.stat_damage() <= 0.0:
			continue
		var target := Targeting.first_in_range(unit.center(), unit.stat_range(), enemies, path)
		if target == null:
			continue
		unit.cooldown_ticks = maxi(1, roundi(unit.stat_cooldown() * SimTypes.TICK_RATE))
		_hit(unit, target)


func _hit(unit: UnitState, target: EnemyState) -> void:
	var pos := target.position(path)
	var splash := unit.stat_splash()
	var damage := unit.stat_damage()
	var type := unit.stat_damage_type()
	for enemy in enemies:
		if not enemy.alive:
			continue
		if enemy == target or (splash > 0.0 and pos.distance_to(enemy.position(path)) <= splash):
			enemy.hp -= Damage.compute(damage, type, enemy.def)
			enemy.alive = enemy.hp > 0.0
	impacts_this_tick.append({type = type, pos = pos, radius = maxf(splash, MIN_IMPACT_RADIUS)})
	events.append({kind = &"attack", unit_id = unit.id, target_pos = pos})


func _resolve_deaths() -> void:
	var remaining: Array[EnemyState] = []
	for enemy in enemies:
		if enemy.alive:
			remaining.append(enemy)
			continue
		var pos := enemy.position(path)
		money += enemy.def.reward
		events.append({kind = &"death", enemy_id = enemy.id, pos = pos})
		if enemy.def.leaves_corpse and not enemy.is_raised:
			var lifetime := roundi(CORPSE_LIFETIME_S * SimTypes.TICK_RATE)
			corpses.append(CorpseState.new(_take_id(), pos, enemy.distance, lifetime, enemy.def))
	enemies = remaining


func _check_end() -> void:
	if lives <= 0:
		state = SimTypes.GameState.DEFEAT
	elif state == SimTypes.GameState.WAVE_RUNNING and _wave.is_finished() and enemies.is_empty():
		money += map.waves[wave_index].bonus
		wave_index += 1
		var cleared := wave_index >= map.waves.size()
		state = SimTypes.GameState.VICTORY if cleared else SimTypes.GameState.BUILDING
