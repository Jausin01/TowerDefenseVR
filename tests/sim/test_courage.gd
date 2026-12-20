extends GutTest
## Unidade em (0,2), centro (1,3). Inimigos parados no caminho, em y=0.

var sim: Simulation


func before_each() -> void:
	sim = Simulation.new(TestFactory.map(), 1)


func _terror(radius := 5.0, drain := 20.0) -> EnemyDef:
	var def := TestFactory.enemy(0.0, 100000.0)
	def.terror_radius = radius
	def.terror_drain = drain
	return def


func _bell() -> UnitClassDef:
	var def := TestFactory.unit()
	def.support_radius = 4.0
	def.support_courage = 25.0
	return def


func test_terror_drains_to_panic() -> void:
	var unit := TestFactory.place(sim, TestFactory.unit(), Vector2i(0, 2))
	sim.spawn_enemy(_terror(), 1.0)
	TestFactory.steps(sim, 60)
	assert_almost_eq(unit.courage, 60.0, 0.01)
	assert_false(unit.is_panicking())
	TestFactory.steps(sim, 91)
	assert_true(unit.is_panicking())
	assert_eq(unit.courage, 0.0)


func test_panic_event_fires_once() -> void:
	var unit := TestFactory.place(sim, TestFactory.unit(), Vector2i(0, 2))
	unit.courage = 0.1
	sim.spawn_enemy(_terror(), 1.0)
	sim.step()
	assert_eq(sim.events, [{kind = &"panic", unit_id = unit.id}] as Array[Dictionary])
	sim.step()
	assert_eq(sim.events.size(), 0)


func test_two_terrors_add_up() -> void:
	var unit := TestFactory.place(sim, TestFactory.unit(), Vector2i(0, 2))
	sim.spawn_enemy(_terror(), 1.0)
	sim.spawn_enemy(_terror(), 2.0)
	TestFactory.steps(sim, 30)
	assert_almost_eq(unit.courage, 60.0, 0.01)


func test_panicking_unit_stops_attacking_then_returns_with_half_courage() -> void:
	var unit := TestFactory.place(sim, TestFactory.unit(10.0), Vector2i(0, 2))
	unit.courage = 0.1
	var ghost := sim.spawn_enemy(_terror(), 1.0)
	sim.step()
	ghost.def.terror_radius = 0.0
	TestFactory.steps(sim, 59)
	assert_eq(ghost.hp, 100000.0, "2 s de pânico sem atacar")
	sim.step()
	assert_false(unit.is_panicking())
	assert_eq(unit.courage, 50.0)
	assert_eq(ghost.hp, 99990.0)


func test_recovers_to_max_outside_terror() -> void:
	var unit := TestFactory.place(sim, TestFactory.unit(), Vector2i(0, 2))
	unit.courage = 85.0
	sim.spawn_enemy(_terror(2.0), 9.0)
	TestFactory.steps(sim, 30)
	assert_almost_eq(unit.courage, 95.0, 0.01)
	TestFactory.steps(sim, 30)
	assert_eq(unit.courage, 100.0)


func test_support_cancels_terror() -> void:
	var unit := TestFactory.place(sim, TestFactory.unit(), Vector2i(0, 2))
	TestFactory.place(sim, _bell(), Vector2i(3, 2))
	unit.courage = 50.0
	sim.spawn_enemy(_terror(), 1.0)
	TestFactory.steps(sim, 30)
	assert_almost_eq(unit.courage, 55.0, 0.01)


func test_support_does_not_affect_itself() -> void:
	var bell := TestFactory.place(sim, _bell(), Vector2i(0, 2))
	sim.spawn_enemy(_terror(), 1.0)
	TestFactory.steps(sim, 30)
	assert_almost_eq(bell.courage, 80.0, 0.01)


func test_panicking_support_gives_nothing() -> void:
	var unit := TestFactory.place(sim, TestFactory.unit(), Vector2i(0, 2))
	var bell := TestFactory.place(sim, _bell(), Vector2i(3, 2))
	bell.panic_ticks = 100
	sim.spawn_enemy(_terror(), 1.0)
	TestFactory.steps(sim, 30)
	assert_almost_eq(unit.courage, 80.0, 0.01)


func test_max_courage_upgrade_gives_the_extra_courage() -> void:
	var def := TestFactory.unit()
	var upgrade := UpgradeDef.new()
	upgrade.max_courage_add = 50.0
	def.upgrade_paths = [[upgrade]]
	var unit := TestFactory.place(sim, def, Vector2i(0, 2))
	unit.courage = 60.0
	sim.apply(Commands.BuyUpgrade.new(unit.id, 0))
	assert_eq(unit.courage, 110.0)
