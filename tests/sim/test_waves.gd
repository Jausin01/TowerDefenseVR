extends GutTest

var map: MapDef
var sim: Simulation


func _wave(groups: Array[Dictionary], bonus := 0) -> WaveDef:
	var wave := WaveDef.new()
	wave.groups = groups
	wave.bonus = bonus
	return wave


func _group(count: int, interval := 1.0, delay := 0.0, speed := 0.0) -> Dictionary:
	return {enemy = TestFactory.enemy(speed), count = count, interval = interval, delay = delay}


func _start(waves: Array[WaveDef]) -> Commands.CommandResult:
	map = TestFactory.map()
	map.waves = waves
	sim = Simulation.new(map, 1)
	return sim.apply(Commands.StartWave.new())


func _kill_all() -> void:
	for enemy in sim.enemies:
		enemy.alive = false


func test_spawns_at_intervals() -> void:
	assert_true(_start([_wave([_group(3)])]).ok)
	assert_eq(sim.state, SimTypes.GameState.WAVE_RUNNING)
	sim.step()
	assert_eq(sim.enemies.size(), 1)
	TestFactory.steps(sim, 29)
	assert_eq(sim.enemies.size(), 1)
	sim.step()
	assert_eq(sim.enemies.size(), 2)
	TestFactory.steps(sim, 300)
	assert_eq(sim.enemies.size(), 3)


func test_groups_run_in_parallel_with_delay() -> void:
	_start([_wave([_group(1), _group(1, 1.0, 2.0)])])
	TestFactory.steps(sim, 60)
	assert_eq(sim.enemies.size(), 1)
	sim.step()
	assert_eq(sim.enemies.size(), 2)


func test_wave_ends_with_bonus_only_after_all_spawned_and_dead() -> void:
	_start([_wave([_group(2)], 50), _wave([_group(1)])])
	sim.step()
	_kill_all()
	sim.step()
	assert_eq(sim.state, SimTypes.GameState.WAVE_RUNNING, "ainda falta um inimigo")
	TestFactory.steps(sim, 29)
	sim.money = 0
	_kill_all()
	sim.step()
	assert_eq(sim.state, SimTypes.GameState.BUILDING)
	assert_eq(sim.money, 10 + 50)
	assert_eq(sim.wave_index, 1)


func test_start_wave_refused_while_running() -> void:
	_start([_wave([_group(1)])])
	assert_eq(sim.apply(Commands.StartWave.new()).reason, &"wave_running")


func test_victory_after_last_wave() -> void:
	_start([_wave([_group(1)]), _wave([_group(1)])])
	for i in 2:
		sim.apply(Commands.StartWave.new())
		sim.step()
		_kill_all()
		sim.step()
	assert_eq(sim.state, SimTypes.GameState.VICTORY)
	assert_eq(sim.wave_index, 2)


func test_last_enemy_leaking_the_last_life_is_defeat() -> void:
	_start([_wave([_group(1)], 50)])
	sim.step()
	sim.lives = 1
	sim.enemies[0].distance = 100.0
	sim.step()
	assert_eq(sim.state, SimTypes.GameState.DEFEAT)


func test_wave_can_end_by_leaking() -> void:
	_start([_wave([_group(1)]), _wave([_group(1)])])
	sim.step()
	sim.enemies[0].distance = 100.0
	sim.step()
	assert_eq(sim.state, SimTypes.GameState.BUILDING)
	assert_eq(sim.lives, 19)
