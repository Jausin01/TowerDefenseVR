extends GutTest
## Joga o modo mesa com mãos simuladas, sem óculos.

const FREE_CELL := Vector2i(14, 6)

var main: Main
var table: TableMode
var sim: Simulation


func before_each() -> void:
	Language.settings_path = "user://test_settings.cfg"
	main = load("res://app/main.tscn").instantiate()
	main.forced_mode = Main.Mode.TABLE
	main.save_path = "user://test_match.save"
	main.progress_path = "user://test_progress.cfg"
	add_child_autofree(main)
	main.runner.set_process(false)
	table = main.table_mode
	sim = main.sim
	TranslationServer.set_locale("pt_BR")
	table.board.position = Vector3(0, 1, 0)
	await wait_process_frames(2)


## Leva a mão a um ponto do mundo. O raio aponta para cima, para não acertar nada.
func _move(point: Vector3, pressed: bool, hand := 0) -> void:
	table.hands[hand].feed(Transform3D(Basis.IDENTITY, point), Transform3D(Basis(Vector3.RIGHT, PI / 2), point), pressed)


func _above(cell: Vector2i, height := 3.0) -> Vector3:
	return table.board.from_cells(Vector3(cell.x + 1.0, height, cell.y + 1.0))


func _take(index: int) -> void:
	var piece := table.tray.piece_position(index)
	_move(piece, false)
	_move(piece, true)


func test_take_from_tray_and_drop_on_the_map() -> void:
	_take(0)
	_move(_above(FREE_CELL), true)
	assert_true(table.ghost.visible)
	_move(_above(FREE_CELL), false)
	assert_eq(sim.units.size(), 1)
	assert_eq(sim.units[0].cell, FREE_CELL)
	assert_eq(sim.money, 500)
	assert_false(table.is_holding_piece())


func test_dropping_on_the_road_returns_the_piece_and_explains() -> void:
	_take(0)
	_move(_above(Vector2i(14, 3)), true)
	_move(_above(Vector2i(14, 3)), false)
	assert_eq(sim.units.size(), 0)
	assert_eq(sim.money, 700)
	assert_eq(table.message_text(), Texts.refusal(&"outside_area"))


func test_dropping_away_from_the_city_just_cancels() -> void:
	_take(0)
	_move(Vector3(3, 1, 3), true)
	assert_false(table.ghost.visible)
	_move(Vector3(3, 1, 3), false)
	assert_eq(sim.units.size(), 0)
	assert_eq(table.message_text(), "")


func test_cannot_take_what_you_cannot_pay() -> void:
	sim.money = 100
	_take(0)
	assert_false(table.is_holding_piece())
	assert_eq(table.message_text(), Texts.refusal(&"no_money"))


func test_pointing_from_afar_also_places() -> void:
	var far := Vector3(0, 2.2, 1.6)
	var aim_at := func(target: Vector3, pressed: bool) -> void:
		table.hands[0].feed(Transform3D(Basis.IDENTITY, far), Transform3D(Basis.looking_at(target - far), far), pressed)
	aim_at.call(table.tray.piece_position(2), false)
	aim_at.call(table.tray.piece_position(2), true)
	assert_true(table.is_holding_piece())
	aim_at.call(_above(FREE_CELL, 0.0), true)
	aim_at.call(_above(FREE_CELL, 0.0), false)
	assert_eq(sim.units.size(), 1)
	assert_eq(sim.units[0].cell, FREE_CELL)


func test_touching_a_hero_selects_and_touching_the_ground_deselects() -> void:
	_take(0)
	_move(_above(FREE_CELL), true)
	_move(_above(FREE_CELL), false)
	table.selected = null
	_move(_above(FREE_CELL, 1.0), true)
	assert_eq(table.selected, sim.units[0])
	_move(_above(FREE_CELL, 1.0), false)
	_move(_above(Vector2i(26, 6), 0.5), true)
	assert_null(table.selected)


func test_handle_moves_the_city() -> void:
	var before := table.board.position
	var handle := table.board.handle_position()
	_move(handle, true)
	_move(handle + Vector3(0.1, 0.2, 0), true)
	_move(handle + Vector3(0.1, 0.2, 0), false)
	assert_almost_eq(table.board.position, before + Vector3(0.1, 0.2, 0), Vector3.ONE * 0.001)
	_move(Vector3.ZERO, false)
	assert_almost_eq(table.board.position, before + Vector3(0.1, 0.2, 0), Vector3.ONE * 0.001)


func test_panel_button_works_by_pointing() -> void:
	var from := Vector3(0, 1.4, 1.2)
	var target := table.status.button_position("start")
	for pressed in [false, true, false]:
		table.hands[1].feed(Transform3D(Basis.IDENTITY, from), Transform3D(Basis.looking_at(target - from), from), pressed)
		await wait_process_frames(2)
	assert_eq(sim.state, SimTypes.GameState.WAVE_RUNNING)


func test_panel_button_works_by_touching_with_the_finger() -> void:
	var target := table.status.button_position("start")
	var front := table.status.global_basis.z.normalized()
	for distance in [0.06, 0.004, 0.004, 0.06]:
		_move(target + front * distance, false)
		await wait_process_frames(2)
	assert_eq(sim.state, SimTypes.GameState.WAVE_RUNNING)


func test_match_goes_to_the_window_and_back() -> void:
	_take(0)
	_move(_above(FREE_CELL), true)
	_move(_above(FREE_CELL), false)
	table.start_wave()
	for i in 100:
		main.runner.advance(1.0 / 30.0)
	var expected := sim.state_hash()
	assert_true(MatchSave.save(sim, main.save_path, MatchSave.TO_MATCH))
	assert_true(main.continue_match())
	assert_ne(main.sim, sim)
	assert_eq(main.sim.state_hash(), expected)
	assert_true(main.runner.paused, "volta pausada")
	assert_eq(MatchSave.target(main.save_path), &"", "o próximo começo é no menu")
	MatchSave.delete(main.save_path)
	await wait_process_frames(2)


func test_panels_fit_in_every_language() -> void:
	for id in WindowMode.ROSTER.size():
		sim.money = 5000
		sim.apply(Commands.PlaceUnit.new(WindowMode.ROSTER[id], Vector2i(9 + id * 3, 6)))
	for locale in Language.LOCALES:
		TranslationServer.set_locale(locale)
		for wave in sim.map.waves.size():
			sim.wave_index = wave
			table.selected = sim.units[wave % sim.units.size()]
			await wait_process_frames(2)
			for panel: WorldPanel in [table.status, table.unit_panel]:
				var screen := (panel.root.get_parent() as SubViewport).size
				var needed := panel.root.get_combined_minimum_size()
				assert_true(needed.x <= screen.x and needed.y <= screen.y, "%s onda %d: precisa %s, tem %s" % [locale, wave + 1, needed, screen])


func test_placing_does_not_open_the_hero_panel_over_the_start_button() -> void:
	_take(0)
	_move(_above(FREE_CELL), true)
	_move(_above(FREE_CELL), false)
	assert_null(table.selected)


func test_piece_in_the_hand_reaches_far_cells_by_pointing() -> void:
	_take(0)
	var from := Vector3(0, 1.6, 1.1)
	var target := _above(FREE_CELL, 0.0)
	for pressed in [true, false]:
		table.hands[0].feed(Transform3D(Basis.IDENTITY, from), Transform3D(Basis.looking_at(target - from), from), pressed)
	assert_eq(sim.units.size(), 1)
	assert_eq(sim.units[0].cell, FREE_CELL)


func test_putting_the_piece_back_on_the_tray_cancels() -> void:
	_take(0)
	var back := table.tray.piece_position(0) + Vector3(0, 0.05, 0)
	var target := _above(FREE_CELL, 0.0)
	for pressed in [true, false]:
		table.hands[0].feed(Transform3D(Basis.IDENTITY, back), Transform3D(Basis.looking_at(target - back), back), pressed)
	assert_eq(sim.units.size(), 0)
