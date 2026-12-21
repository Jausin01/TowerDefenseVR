extends GutTest
## O modelo animado do Padre: qual animação toca em cada momento.

const PRIEST := preload("res://data/units/priest.tres")
const PYRO := preload("res://data/units/pyro.tres")
const BISHOP := preload("res://data/units/bishop.tres")

var unit: UnitState
var view: UnitView


func before_each() -> void:
	unit = UnitState.new(1, PRIEST, Vector2i(4, 4))
	view = UnitView.new()
	add_child_autofree(view)
	view.setup(unit)


func test_priest_starts_idle() -> void:
	assert_eq(view.model.current(), &"parado")


func test_attack_throws_and_goes_back_to_ready() -> void:
	view.attack(Vector2(8, 5))
	assert_eq(view.model.current(), &"arremesso")
	view.model.advance(0.6)
	assert_eq(view.model.current(), &"pronto")


func test_ready_relaxes_when_no_enemy_shows_up() -> void:
	view.attack(Vector2(8, 5))
	view.model.advance(0.6)
	view.model.advance(HeroModel.READY_SECONDS + 0.1)
	assert_eq(view.model.current(), &"parado")


func test_panic_interrupts_and_ends_idle() -> void:
	view.attack(Vector2(8, 5))
	unit.panic_ticks = 30
	view.update(unit, Basis.IDENTITY, 1.0)
	assert_eq(view.model.current(), &"panico")
	unit.panic_ticks = 0
	view.update(unit, Basis.IDENTITY, 1.0)
	assert_eq(view.model.current(), &"parado")


func test_attack_fits_the_fastest_cooldown() -> void:
	for def: UnitClassDef in [PRIEST, PYRO]:
		for path in 2:
			var hero := UnitState.new(3, def, Vector2i(4, 4))
			hero.upgrades[path] = 3
			var other := _view(hero)
			assert_lt(other.model.length(&"arremesso"), hero.stat_cooldown(), "%s, caminho %d" % [def.id, path])


func test_flame_leaves_from_the_nozzle_toward_the_target() -> void:
	var pyro := UnitState.new(3, PYRO, Vector2i(4, 4))
	var from := _view(pyro).attack_origin(pyro.center() + Vector2(3, 0))
	assert_gt(from.x, pyro.center().x + 1.0)
	assert_almost_eq(from.z, pyro.center().y, 0.001)


func test_nozzle_never_passes_a_target_that_is_too_close() -> void:
	var pyro := UnitState.new(3, PYRO, Vector2i(4, 4))
	var from := _view(pyro).attack_origin(pyro.center() + Vector2(0.4, 0))
	assert_lt(from.x, pyro.center().x + 0.4)


func test_each_model_brings_only_its_own_mesh() -> void:
	for def: UnitClassDef in [PRIEST, PYRO, BISHOP]:
		var scene := def.model.instantiate()
		assert_eq(scene.find_children("*", "MeshInstance3D", true, false).size(), 1, def.id)
		scene.free()


func test_paused_game_freezes_the_model() -> void:
	view.attack(Vector2(8, 5))
	view.update(unit, Basis.IDENTITY, 0.0)
	view.model.advance(5.0)
	assert_eq(view.model.current(), &"arremesso")


func test_hero_without_model_keeps_the_simple_piece() -> void:
	var def: UnitClassDef = PRIEST.duplicate()
	def.model = null
	var state := UnitState.new(2, def, Vector2i(8, 8))
	var other := _view(state)
	assert_null(other.model)
	other.attack(Vector2(1, 1))
	other.update(state, Basis.IDENTITY, 1.0)


func test_bishop_tolls_only_for_a_frightened_ally_in_reach() -> void:
	var bishop := UnitState.new(5, BISHOP, Vector2i(8, 4))
	var ally := UnitState.new(6, PRIEST, Vector2i(10, 4))
	var units: Array[UnitState] = [bishop, ally]
	assert_false(UnitView.should_toll(bishop, units), "todos calmos")
	ally.courage = 10.0
	assert_true(UnitView.should_toll(bishop, units), "aliado com medo")
	assert_false(UnitView.should_toll(ally, units), "o Padre não tem sino")
	bishop.panic_ticks = 10
	assert_false(UnitView.should_toll(bishop, units), "o Bispo em pânico")
	bishop.panic_ticks = 0
	ally.panic_ticks = 10
	assert_false(UnitView.should_toll(bishop, units), "quem está em pânico não recebe coragem")
	var far := UnitState.new(7, PRIEST, Vector2i(30, 4))
	far.courage = 10.0
	var apart: Array[UnitState] = [bishop, far]
	assert_false(UnitView.should_toll(bishop, apart), "aliado longe")


func test_bell_waits_for_the_swing_to_end() -> void:
	var bishop := _view(UnitState.new(5, BISHOP, Vector2i(8, 4)))
	assert_true(bishop.toll(100))
	assert_eq(bishop.model.current(), &"arremesso")
	assert_false(bishop.toll(101))
	assert_gt(UnitView.TOLL_SECONDS, bishop.model.length(&"arremesso"))
	assert_true(bishop.toll(100 + ceili(UnitView.TOLL_SECONDS * SimTypes.TICK_RATE)))


func test_tray_shades_the_model_when_too_expensive() -> void:
	var roster: Array[UnitClassDef] = [PRIEST]
	var tray := Tray.new(roster)
	add_child_autofree(tray)
	var nobody: Array[int] = []
	var body: MeshInstance3D = tray.find_children("*", "MeshInstance3D", true, false).filter(
		func(mesh: MeshInstance3D) -> bool: return mesh.skin != null)[0]
	tray.refresh(0, nobody)
	assert_not_null(body.material_overlay)
	tray.refresh(999, nobody)
	assert_null(body.material_overlay)


func _view(state: UnitState) -> UnitView:
	var other := UnitView.new()
	add_child_autofree(other)
	other.setup(state)
	return other
