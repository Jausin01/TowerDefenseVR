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

var _next_id := 1


func _init(p_map: MapDef, rng_seed: int) -> void:
	map = p_map
	path = SimPath.new(map.path_points)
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


func spawn_enemy(def: EnemyDef, distance := 0.0) -> EnemyState:
	var enemy := EnemyState.new(_take_id(), def, distance)
	enemies.append(enemy)
	return enemy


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
