extends GutTest
## Unidade em (0,2), centro (1,3). Caminho em y=0.

var sim: Simulation
var raised: EnemyDef


func before_each() -> void:
	sim = Simulation.new(TestFactory.map(), 1)
	raised = TestFactory.enemy(0.0, 5.0)
	raised.id = &"raised"


func _kill_at(distance: float) -> void:
	var enemy := sim.spawn_enemy(TestFactory.enemy(), distance)
	enemy.hp = 0.0
	enemy.alive = false


func _necromancer(interval := 1.0) -> EnemyDef:
	var def := TestFactory.enemy(0.0, 1000.0)
	def.raise_radius = 3.0
	def.raise_interval = interval
	def.raised_as = raised
	return def


func _raised() -> Array:
	return sim.enemies.filter(func(enemy: EnemyState) -> bool: return enemy.is_raised)


func _shooter(type: SimTypes.DamageType, splash := 0.0) -> void:
	var def := TestFactory.unit(10.0)
	def.damage_type = type
	def.splash_radius = splash
	TestFactory.place(sim, def, Vector2i(0, 2))


func test_corpse_disappears_after_lifetime() -> void:
	_kill_at(1.0)
	TestFactory.steps(sim, 239)
	assert_eq(sim.corpses.size(), 1)
	sim.step()
	assert_eq(sim.corpses.size(), 0)


func test_fire_and_holy_destroy_corpses_in_radius() -> void:
	for type in [SimTypes.DamageType.FIRE, SimTypes.DamageType.HOLY]:
		before_each()
		_kill_at(1.0)
		_kill_at(4.0)
		sim.step()
		_shooter(type, 1.2)
		sim.spawn_enemy(TestFactory.enemy(), 2.0)
		sim.step()
		assert_eq(sim.corpses.size(), 1)
		assert_eq(sim.corpses[0].distance, 4.0)


func test_physical_does_not_destroy_corpses() -> void:
	_kill_at(1.0)
	sim.step()
	_shooter(SimTypes.DamageType.PHYSICAL, 1.2)
	sim.spawn_enemy(TestFactory.enemy(), 1.0)
	sim.step()
	assert_eq(sim.corpses.size(), 1)


func test_necromancer_raises_every_interval() -> void:
	sim.spawn_enemy(_necromancer(), 2.0)
	_kill_at(1.0)
	_kill_at(9.0)
	TestFactory.steps(sim, 29)
	assert_eq(_raised().size(), 0)
	sim.step()
	assert_eq(_raised().size(), 1, "só o corpo no raio")
	assert_eq(_raised()[0].distance, 1.0)
	assert_eq(_raised()[0].def, raised)
	assert_eq(sim.corpses.size(), 1)
	assert_has(sim.events, {kind = &"raise", pos = Vector2(1, 0)})
	_kill_at(3.0)
	TestFactory.steps(sim, 29)
	assert_eq(_raised().size(), 1)
	sim.step()
	assert_eq(_raised().size(), 2)


func test_two_necromancers_raise_a_corpse_once() -> void:
	sim.spawn_enemy(_necromancer(), 2.0)
	sim.spawn_enemy(_necromancer(), 2.0)
	_kill_at(1.0)
	TestFactory.steps(sim, 30)
	assert_eq(_raised().size(), 1)


func test_raised_enemy_leaves_no_corpse() -> void:
	sim.spawn_enemy(_necromancer(), 2.0)
	_kill_at(1.0)
	TestFactory.steps(sim, 30)
	_raised()[0].alive = false
	sim.step()
	assert_eq(_raised().size(), 0)
	assert_eq(sim.corpses.size(), 0)


func test_corpse_burned_on_the_raise_tick_is_not_raised() -> void:
	sim.spawn_enemy(_necromancer(), 2.0)
	_kill_at(1.0)
	TestFactory.steps(sim, 29)
	assert_eq(sim.corpses.size(), 1)
	_shooter(SimTypes.DamageType.FIRE, 1.2)
	sim.step()
	assert_eq(sim.corpses.size(), 0)
	assert_eq(_raised().size(), 0)


func test_necromancer_killed_on_the_raise_tick_raises_nothing() -> void:
	var necromancer := sim.spawn_enemy(_necromancer(), 2.0)
	_kill_at(1.0)
	TestFactory.steps(sim, 29)
	necromancer.alive = false
	sim.step()
	assert_eq(_raised().size(), 0)


func test_enemy_killed_by_fire_leaves_no_corpse() -> void:
	_shooter(SimTypes.DamageType.FIRE)
	sim.spawn_enemy(TestFactory.enemy(0.0, 5.0), 1.0)
	sim.step()
	assert_eq(sim.enemies.size(), 0)
	assert_eq(sim.corpses.size(), 0)
