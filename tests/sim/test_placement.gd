extends GutTest

var sim: Simulation
var unit: UnitClassDef


func before_each() -> void:
	sim = Simulation.new(TestFactory.map(), 1)
	unit = TestFactory.unit()


func _place(cell: Vector2i) -> Commands.CommandResult:
	return sim.apply(Commands.PlaceUnit.new(unit, cell))


func _assert_refused(result: Commands.CommandResult, reason: StringName) -> void:
	assert_false(result.ok)
	assert_eq(result.reason, reason)


func test_place_charges_cost_and_adds_unit() -> void:
	assert_true(_place(Vector2i(0, 2)).ok)
	assert_eq(sim.money, 900)
	assert_eq(sim.units.size(), 1)
	assert_eq(sim.units[0].center(), Vector2(1, 3))
	assert_eq(sim.units[0].courage, 100.0)


func test_footprint_partly_outside_area() -> void:
	_assert_refused(_place(Vector2i(11, 2)), &"outside_area")
	_assert_refused(_place(Vector2i(0, 1)), &"outside_area")
	assert_eq(sim.money, 1000)


func test_area_outside_grid_is_refused() -> void:
	sim.map.build_areas = [Rect2i(38, 0, 10, 10)]
	_assert_refused(_place(Vector2i(39, 0)), &"outside_area")


func test_overlap() -> void:
	_place(Vector2i(0, 2))
	_assert_refused(_place(Vector2i(1, 3)), &"overlap")


func test_spacing() -> void:
	_place(Vector2i(0, 2))
	_assert_refused(_place(Vector2i(2, 2)), &"too_close")
	_assert_refused(_place(Vector2i(2, 4)), &"too_close")
	assert_true(_place(Vector2i(3, 2)).ok)


func test_no_money_changes_nothing() -> void:
	sim.money = 99
	_assert_refused(_place(Vector2i(0, 2)), &"no_money")
	assert_eq(sim.money, 99)
	assert_eq(sim.units.size(), 0)


func test_sell_refunds_and_removes() -> void:
	unit.cost = 125
	_place(Vector2i(0, 2))
	sim.units[0].can_undo = false # já passou uma onda
	assert_true(sim.apply(Commands.SellUnit.new(sim.units[0].id)).ok)
	assert_eq(sim.money, 1000 - 125 + 87)
	assert_eq(sim.units.size(), 0)
	assert_true(_place(Vector2i(0, 2)).ok, "o espaço fica livre")


func test_sell_unknown_unit() -> void:
	_assert_refused(sim.apply(Commands.SellUnit.new(999)), &"no_unit")


func test_commands_refused_after_game_over() -> void:
	for state in [SimTypes.GameState.VICTORY, SimTypes.GameState.DEFEAT]:
		sim.state = state
		_assert_refused(_place(Vector2i(0, 2)), &"game_over")
		_assert_refused(sim.apply(Commands.SellUnit.new(1)), &"game_over")
