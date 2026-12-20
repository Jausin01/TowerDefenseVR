extends GutTest

const PHYSICAL := SimTypes.DamageType.PHYSICAL
const HOLY := SimTypes.DamageType.HOLY
const FIRE := SimTypes.DamageType.FIRE


func test_no_resistance_takes_full_damage() -> void:
	assert_eq(Damage.compute(10.0, PHYSICAL, TestFactory.enemy()), 10.0)


func test_resistance_weakness_and_immunity() -> void:
	var demon := TestFactory.enemy()
	demon.resistances = {PHYSICAL: 0.5, HOLY: 2.0, FIRE: 0.0}
	assert_eq(Damage.compute(10.0, PHYSICAL, demon), 5.0)
	assert_eq(Damage.compute(10.0, HOLY, demon), 20.0)
	assert_eq(Damage.compute(10.0, FIRE, demon), 0.0)


func test_sell_value_has_no_float_rounding_error() -> void:
	var def := TestFactory.unit()
	for cost in range(0, 3000, 5):
		def.cost = cost
		var value := UnitState.new(1, def, Vector2i.ZERO).sell_value()
		if value != cost * 7 / 10:
			fail_test("custo %d devolveu %d" % [cost, value])
			return
	pass_test("todos exatos")
