extends GutTest
## Chefe que se desfaz em inimigos menores ao morrer.

var sim: Simulation
var boss: EnemyDef
var bat: EnemyDef


func before_each() -> void:
	sim = Simulation.new(TestFactory.map(), 1)
	bat = TestFactory.enemy(2.0, 10.0)
	bat.id = &"bat"
	boss = TestFactory.enemy(1.0, 100.0)
	boss.id = &"boss"
	boss.leaves_corpse = false
	boss.splits_into = bat
	boss.split_count = 3
	boss.split_gap = 0.5


func _kinds() -> Array:
	return sim.enemies.map(func(enemy: EnemyState) -> StringName: return enemy.def.id)


func test_bursts_where_it_fell_and_never_ahead() -> void:
	var enemy := sim.spawn_enemy(boss, 4.0)
	enemy.alive = false
	sim.step()
	assert_eq(_kinds(), [&"bat", &"bat", &"bat"])
	var fell := 4.0 + 1.0 / SimTypes.TICK_RATE
	for i in 3:
		assert_almost_eq(sim.enemies[i].distance, fell - i * 0.5, 0.001)
	var split := sim.events.filter(func(event: Dictionary) -> bool: return event.kind == &"split")
	assert_eq(split.size(), 1)
	assert_eq(split[0].enemy_id, enemy.id)


func test_burst_at_the_gate_stays_on_the_path() -> void:
	sim.spawn_enemy(boss, 0.1).alive = false
	sim.step()
	for enemy in sim.enemies:
		assert_gte(enemy.distance, 0.0)


func test_reaching_the_cathedral_does_not_burst() -> void:
	sim.spawn_enemy(boss, sim.path.length() - 0.001)
	sim.step()
	assert_eq(sim.enemies.size(), 0)


func test_others_survive_the_burst_and_common_enemies_do_not_burst() -> void:
	var walker := sim.spawn_enemy(bat, 1.0)
	sim.spawn_enemy(bat, 2.0).alive = false
	sim.spawn_enemy(boss, 4.0).alive = false
	sim.step()
	assert_eq(sim.enemies.size(), 4)
	assert_true(walker in sim.enemies)


func test_wave_only_ends_after_the_small_ones() -> void:
	var wave := WaveDef.new()
	wave.groups = [{count = 1, delay = 0.0, enemy = boss, interval = 1.0}]
	sim.map.waves = [wave]
	sim.apply(Commands.StartWave.new())
	TestFactory.steps(sim, 2)
	assert_eq(sim.enemies.size(), 1)
	sim.enemies[0].alive = false
	sim.step()
	assert_eq(sim.state, SimTypes.GameState.WAVE_RUNNING)
	for enemy in sim.enemies:
		enemy.alive = false
	sim.step()
	assert_eq(sim.state, SimTypes.GameState.VICTORY)


func test_vampire_is_a_boss_and_bats_are_weak() -> void:
	var vampire: EnemyDef = load("res://data/enemies/vampire.tres")
	var werewolf: EnemyDef = load("res://data/enemies/werewolf.tres")
	assert_eq(vampire.max_hp, werewolf.max_hp * 4.0)
	assert_eq(vampire.split_count, 5)
	assert_gt(vampire.terror_radius, 0.0)
	assert_eq(vampire.splits_into.id, &"vampire_bat")
	assert_false(vampire.leaves_corpse or vampire.splits_into.leaves_corpse, "nada para o Necromante levantar")
	assert_eq(vampire.splits_into.terror_radius, 0.0)
