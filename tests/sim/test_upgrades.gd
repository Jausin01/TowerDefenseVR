extends GutTest

var sim: Simulation
var def: UnitClassDef


func _upgrade(cost: int) -> UpgradeDef:
	var upgrade := UpgradeDef.new()
	upgrade.cost = cost
	return upgrade


func before_each() -> void:
	sim = Simulation.new(TestFactory.map(), 1)
	def = TestFactory.unit(10.0)
	def.upgrade_paths = [
		[_upgrade(50), _upgrade(60), _upgrade(70)],
		[_upgrade(55), _upgrade(65), _upgrade(75)],
	]


func _buy(unit: UnitState, path: int) -> Commands.CommandResult:
	return sim.apply(Commands.BuyUpgrade.new(unit.id, path))


func test_buy_charges_and_changes_stat() -> void:
	def.upgrade_paths[0][0].damage_add = 5.0
	var unit := TestFactory.place(sim, def, Vector2i(0, 2))
	assert_true(_buy(unit, 0).ok)
	assert_eq(sim.money, 1000 - 100 - 50)
	assert_eq(unit.spent, 150)
	assert_eq(unit.upgrades, PackedInt32Array([1, 0]))
	assert_eq(unit.stat_damage(), 15.0)
	assert_eq(unit.next_upgrade(0), def.upgrade_paths[0][1])


func test_paths_go_to_three_independently() -> void:
	var unit := TestFactory.place(sim, def, Vector2i(0, 2))
	for path in 2:
		for level in 3:
			assert_true(_buy(unit, path).ok)
		assert_eq(_buy(unit, path).reason, &"maxed")
	assert_eq(unit.next_upgrade(0), null)
	assert_eq(sim.money, 1000 - 100 - 180 - 195)


func test_refusals_change_nothing() -> void:
	var unit := TestFactory.place(sim, def, Vector2i(0, 2))
	sim.money = 49
	assert_eq(_buy(unit, 0).reason, &"no_money")
	assert_eq(sim.money, 49)
	assert_eq(unit.upgrades, PackedInt32Array([0, 0]))
	assert_eq(_buy(unit, 7).reason, &"maxed", "caminho inexistente")
	assert_eq(sim.apply(Commands.BuyUpgrade.new(999, 0)).reason, &"no_unit")


func test_all_stats_combine() -> void:
	var first: UpgradeDef = def.upgrade_paths[0][0]
	first.range_add = 1.0
	first.cooldown_mult = 0.5
	first.splash_add = 0.75
	first.support_courage_add = 3.0
	first.support_radius_add = 2.0
	first.max_courage_add = 50.0
	def.upgrade_paths[1][0].cooldown_mult = 0.5
	var unit := TestFactory.place(sim, def, Vector2i(0, 2))
	_buy(unit, 0)
	_buy(unit, 1)
	assert_eq(unit.stat_range(), 5.0)
	assert_eq(unit.stat_cooldown(), 0.25)
	assert_eq(unit.stat_splash(), 0.75)
	assert_eq(unit.stat_support_courage(), 3.0)
	assert_eq(unit.stat_support_radius(), 2.0)
	assert_eq(unit.stat_max_courage(), 150.0)


func test_damage_type_override_changes_attacks() -> void:
	def.upgrade_paths[1][0].damage_type_override = SimTypes.DamageType.HOLY
	var unit := TestFactory.place(sim, def, Vector2i(0, 2))
	_buy(unit, 1)
	_buy(unit, 1) # o nível 2 não tem override e mantém o sagrado
	var demon := TestFactory.enemy()
	demon.resistances = {SimTypes.DamageType.HOLY: 2.0}
	var enemy := sim.spawn_enemy(demon, 1.0)
	sim.step()
	assert_eq(enemy.hp, 80.0)
	assert_eq(sim.impacts_this_tick[0].type, SimTypes.DamageType.HOLY)


func test_range_and_cooldown_upgrades_affect_combat() -> void:
	def.upgrade_paths[0][0].range_add = 5.0
	def.upgrade_paths[0][0].cooldown_mult = 0.5
	var unit := TestFactory.place(sim, def, Vector2i(0, 2))
	var enemy := sim.spawn_enemy(TestFactory.enemy(), 8.0)
	sim.step()
	assert_eq(enemy.hp, 100.0)
	_buy(unit, 0)
	TestFactory.steps(sim, 16)
	assert_eq(enemy.hp, 80.0)


func test_sell_refunds_upgrades() -> void:
	var unit := TestFactory.place(sim, def, Vector2i(0, 2))
	_buy(unit, 0)
	unit.can_undo = false
	sim.money = 0
	sim.apply(Commands.SellUnit.new(unit.id))
	assert_eq(sim.money, 105)


func test_selling_before_the_wave_starts_returns_everything() -> void:
	var sim := Simulation.new(load("res://data/maps/city01.tres"), 1)
	var before := sim.money
	sim.apply(Commands.PlaceUnit.new(load("res://data/units/priest.tres"), Vector2i(14, 6)))
	sim.apply(Commands.SellUnit.new(sim.units[0].id))
	assert_eq(sim.money, before)


func test_selling_after_a_wave_costs_part_of_the_price() -> void:
	var sim := Simulation.new(load("res://data/maps/city01.tres"), 1)
	var priest: UnitClassDef = load("res://data/units/priest.tres")
	sim.apply(Commands.PlaceUnit.new(priest, Vector2i(14, 6)))
	sim.apply(Commands.StartWave.new())
	assert_eq(sim.units[0].sell_value(), 140)
	sim.apply(Commands.PlaceUnit.new(priest, Vector2i(17, 6)))
	assert_eq(sim.units[1].sell_value(), 140, "no meio da onda não há arrependimento de graça")
