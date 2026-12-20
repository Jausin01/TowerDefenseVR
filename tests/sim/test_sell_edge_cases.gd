extends GutTest


func _terror() -> EnemyDef:
	var def := TestFactory.enemy(0.0, 100000.0)
	def.terror_radius = 5.0
	def.terror_drain = 20.0
	return def


func test_sell_panicking_unit() -> void:
	var sim := Simulation.new(TestFactory.map(), 1)
	var unit := TestFactory.place(sim, TestFactory.unit(10.0), Vector2i(0, 2))
	unit.courage = 0.1
	sim.spawn_enemy(_terror(), 1.0)
	sim.step()
	assert_true(unit.is_panicking())
	unit.can_undo = false
	sim.money = 0
	assert_true(sim.apply(Commands.SellUnit.new(unit.id)).ok)
	assert_eq(sim.money, 70)
	sim.step()
	assert_eq(sim.units.size(), 0)


func test_selling_support_ends_its_aura() -> void:
	var sim := Simulation.new(TestFactory.map(), 1)
	var unit := TestFactory.place(sim, TestFactory.unit(), Vector2i(0, 2))
	var bell_def := TestFactory.unit()
	bell_def.support_radius = 4.0
	bell_def.support_courage = 25.0
	var bell := TestFactory.place(sim, bell_def, Vector2i(3, 2))
	sim.spawn_enemy(_terror(), 1.0)
	sim.step()
	assert_eq(unit.courage, 100.0)
	sim.apply(Commands.SellUnit.new(bell.id))
	sim.step()
	assert_lt(unit.courage, 100.0)
