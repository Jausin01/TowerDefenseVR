class_name Simulation
extends RefCounted
## Dona de todo o estado da partida. Só muda por apply() e step().

var map: MapDef
var path: SimPath
var rng := RandomNumberGenerator.new()
var state := SimTypes.GameState.BUILDING
var tick := 0
var lives: int
var money: int
var enemies: Array[EnemyState] = []
var units: Array[UnitState] = []
var grid: PlacementGrid

var _next_id := 1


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
	_move_enemies()
	_check_end()


func apply(command: Commands.Command) -> Commands.CommandResult:
	return Commands.CommandResult.new(_execute(command))


func find_unit(unit_id: int) -> UnitState:
	for unit in units:
		if unit.id == unit_id:
			return unit
	return null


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


func _take_id() -> int:
	_next_id += 1
	return _next_id - 1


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


func _check_end() -> void:
	if lives <= 0:
		state = SimTypes.GameState.DEFEAT
