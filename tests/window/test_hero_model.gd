extends GutTest
## O modelo animado do Padre: qual animação toca em cada momento.

const PRIEST := preload("res://data/units/priest.tres")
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


func test_throw_fits_the_fastest_cooldown() -> void:
	unit.upgrades[0] = 3
	assert_lt(view.model.length(&"arremesso"), unit.stat_cooldown())


func test_paused_game_freezes_the_model() -> void:
	view.attack(Vector2(8, 5))
	view.update(unit, Basis.IDENTITY, 0.0)
	view.model.advance(5.0)
	assert_eq(view.model.current(), &"arremesso")


func test_hero_without_model_keeps_the_simple_piece() -> void:
	var other := UnitView.new()
	add_child_autofree(other)
	other.setup(UnitState.new(2, BISHOP, Vector2i(8, 8)))
	assert_null(other.model)
	other.attack(Vector2(1, 1))
	other.update(UnitState.new(2, BISHOP, Vector2i(8, 8)), Basis.IDENTITY, 1.0)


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
