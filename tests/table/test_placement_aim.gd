extends GutTest
## A mira da peça na mesa: firme com a mão tremendo, rápida quando a mão anda de verdade.

const SPOT := Vector2(15, 8)

var sim: Simulation
var def: UnitClassDef = load("res://data/units/priest.tres")
var aim: PlacementAim


func before_each() -> void:
	sim = Simulation.new(load("res://data/maps/city01.tres"), 1)
	aim = PlacementAim.new(sim, def)


## Segura a mão em torno de um ponto por alguns quadros e devolve as casas por onde a peça passou.
func _hold(center: Vector2, tremor: float, frames := 144, start_ms := 0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var cells := {}
	for i in frames:
		aim.update(center + Vector2(rng.randf_range(-tremor, tremor), rng.randf_range(-tremor, tremor)), start_ms + i * 14)
		if i > 30: # depois de a mão parar
			cells[aim.cell] = true
	return cells


func test_a_trembling_hand_keeps_the_same_cell() -> void:
	for offset in [Vector2.ZERO, Vector2(0.5, 0), Vector2(0.5, 0.5)]: # inclusive na divisa entre casas
		aim = PlacementAim.new(sim, def)
		assert_eq(_hold(SPOT + offset, 0.8).size(), 1)


func test_follows_a_real_move() -> void:
	_hold(SPOT, 0.1)
	_hold(SPOT + Vector2(9, 0), 0.1, 30, 3000)
	assert_eq(aim.cell, Vector2i(23, 7))


func test_can_still_choose_the_neighbour_cell() -> void:
	_hold(SPOT, 0.0)
	_hold(SPOT + Vector2(1, 0), 0.0, 72, 3000)
	assert_eq(aim.cell, Vector2i(15, 7))


func test_near_a_free_spot_it_snaps_there() -> void:
	# No meio da beirada entre a estrada e a área: a peça encosta na área.
	aim.update(Vector2(15, 5.9), 0)
	assert_eq(aim.cell, Vector2i(14, 6))
	assert_true(aim.is_allowed())


func test_never_snaps_over_another_hero() -> void:
	sim.apply(Commands.PlaceUnit.new(def, Vector2i(14, 7)))
	aim.update(SPOT + Vector2(0.9, 0), 0)
	assert_true(aim.is_allowed())
	assert_false(Rect2i(aim.cell, def.footprint).intersects(sim.units[0].rect()))


func test_far_from_any_free_spot_stays_where_the_hand_is() -> void:
	aim.update(Vector2(3, 22), 0)
	assert_eq(aim.cell, Vector2i(2, 21))
	assert_false(aim.is_allowed())


func test_opening_the_fingers_does_not_move_the_piece() -> void:
	_hold(SPOT, 0.0, 72)
	for i in 5: # a mão escorrega enquanto a pinça abre
		aim.update(SPOT + Vector2(0.5 * (i + 1), 0), 72 * 14 + i * 14)
	assert_eq(aim.released_cell(72 * 14 + 70), Vector2i(14, 7))


func test_a_quick_throw_lands_where_the_hand_ended() -> void:
	_hold(SPOT, 0.0, 72)
	for i in 5:
		aim.update(SPOT + Vector2(9, 0), 72 * 14 + i * 14)
	assert_eq(aim.released_cell(72 * 14 + 70), Vector2i(23, 7))
