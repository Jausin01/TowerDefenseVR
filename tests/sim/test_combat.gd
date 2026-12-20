extends GutTest
## Unidade em (0,2), centro (1,3). Caminho passa em y=0, de x=0 a x=10.

var sim: Simulation


func before_each() -> void:
	sim = Simulation.new(TestFactory.map(), 1)


func test_attacks_once_per_cooldown() -> void:
	TestFactory.place(sim, TestFactory.unit(10.0), Vector2i(0, 2))
	var enemy := sim.spawn_enemy(TestFactory.enemy(), 1.0)
	TestFactory.steps(sim, 30)
	assert_eq(enemy.hp, 90.0)
	sim.step()
	assert_eq(enemy.hp, 80.0)


func test_targets_most_advanced_in_range() -> void:
	TestFactory.place(sim, TestFactory.unit(10.0), Vector2i(0, 2))
	var behind := sim.spawn_enemy(TestFactory.enemy(), 1.0)
	var ahead := sim.spawn_enemy(TestFactory.enemy(), 2.0)
	var out_of_range := sim.spawn_enemy(TestFactory.enemy(), 9.0)
	sim.step()
	assert_eq([behind.hp, ahead.hp, out_of_range.hp], [100.0, 90.0, 100.0])


func test_zero_damage_unit_does_not_attack() -> void:
	TestFactory.place(sim, TestFactory.unit(0.0), Vector2i(0, 2))
	sim.spawn_enemy(TestFactory.enemy(), 1.0)
	sim.step()
	assert_eq(sim.events, [] as Array[Dictionary])


func test_attack_uses_damage_type() -> void:
	var unit := TestFactory.unit(10.0)
	unit.damage_type = SimTypes.DamageType.FIRE
	TestFactory.place(sim, unit, Vector2i(0, 2))
	var def := TestFactory.enemy()
	def.resistances = {SimTypes.DamageType.FIRE: 2.0}
	var enemy := sim.spawn_enemy(def, 1.0)
	sim.step()
	assert_eq(enemy.hp, 80.0)


func test_splash_hits_only_nearby() -> void:
	var unit := TestFactory.unit(10.0)
	unit.splash_radius = 1.2
	TestFactory.place(sim, unit, Vector2i(0, 2))
	var target := sim.spawn_enemy(TestFactory.enemy(), 3.0)
	var near := sim.spawn_enemy(TestFactory.enemy(), 2.0)
	var far := sim.spawn_enemy(TestFactory.enemy(), 1.0)
	sim.step()
	assert_eq([target.hp, near.hp, far.hp], [90.0, 90.0, 100.0])


func test_death_pays_and_leaves_corpse() -> void:
	TestFactory.place(sim, TestFactory.unit(10.0), Vector2i(0, 2))
	sim.money = 0
	sim.spawn_enemy(TestFactory.enemy(0.0, 5.0), 1.0)
	sim.step()
	assert_eq(sim.money, 10)
	assert_eq(sim.enemies.size(), 0)
	assert_eq(sim.corpses.size(), 1)
	assert_eq(sim.corpses[0].pos, Vector2(1, 0))
	assert_eq(sim.corpses[0].distance, 1.0)


func test_no_corpse_when_def_says_so() -> void:
	TestFactory.place(sim, TestFactory.unit(10.0), Vector2i(0, 2))
	var def := TestFactory.enemy(0.0, 5.0)
	def.leaves_corpse = false
	sim.spawn_enemy(def, 1.0)
	sim.step()
	assert_eq(sim.enemies.size(), 0)
	assert_eq(sim.corpses.size(), 0)


func test_two_units_kill_same_enemy_once() -> void:
	TestFactory.place(sim, TestFactory.unit(10.0), Vector2i(0, 2))
	TestFactory.place(sim, TestFactory.unit(10.0), Vector2i(3, 2))
	sim.money = 0
	sim.spawn_enemy(TestFactory.enemy(0.0, 5.0), 2.5)
	sim.step()
	assert_eq(sim.money, 10)
	assert_eq(sim.corpses.size(), 1)


func test_second_unit_does_not_waste_shot_on_dead_enemy() -> void:
	TestFactory.place(sim, TestFactory.unit(10.0), Vector2i(0, 2))
	TestFactory.place(sim, TestFactory.unit(10.0), Vector2i(3, 2))
	sim.spawn_enemy(TestFactory.enemy(0.0, 5.0), 2.5)
	var next := sim.spawn_enemy(TestFactory.enemy(), 2.0)
	sim.step()
	assert_eq(next.hp, 90.0)


func test_events_and_impacts_last_one_tick() -> void:
	var unit := TestFactory.place(sim, TestFactory.unit(10.0), Vector2i(0, 2))
	var enemy := sim.spawn_enemy(TestFactory.enemy(0.0, 5.0), 1.0)
	sim.step()
	assert_eq(sim.events, [
		{kind = &"attack", unit_id = unit.id, target_pos = Vector2(1, 0)},
		{kind = &"death", enemy_id = enemy.id, pos = Vector2(1, 0)},
	] as Array[Dictionary])
	assert_eq(sim.impacts_this_tick, [
		{type = SimTypes.DamageType.PHYSICAL, pos = Vector2(1, 0), radius = 0.5},
	] as Array[Dictionary])
	sim.step()
	assert_eq(sim.events.size(), 0)
	assert_eq(sim.impacts_this_tick.size(), 0)
