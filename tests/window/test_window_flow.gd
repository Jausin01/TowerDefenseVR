extends GutTest
## Joga pela interface: cliques na tela e botões do HUD.

const PRIEST := preload("res://data/units/priest.tres")
const FREE_CELL := Vector2i(14, 6)

var main: Main
var window: WindowMode
var sim: Simulation


func before_each() -> void:
	Language.settings_path = "user://test_settings.cfg"
	main = load("res://app/main.tscn").instantiate()
	add_child_autofree(main)
	main.runner.set_process(false) # o teste controla o tempo
	window = main.window_mode
	sim = main.sim
	await wait_process_frames(2)


## Posição na tela do centro de um footprint 2x2 na casa.
func _screen(cell: Vector2i) -> Vector2:
	return window.camera.unproject_position(Vector3(cell.x + 1.0, 0, cell.y + 1.0))


func _mouse(pos: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = pos
	window._unhandled_input(event)


func _click(pos: Vector2) -> void:
	_mouse(pos, true)
	_mouse(pos, false)


func _place_priest() -> UnitState:
	window.hud.shop_pressed.emit(PRIEST)
	_click(_screen(FREE_CELL))
	return sim.units[0]


func test_shop_then_click_places_hero_and_selects_it() -> void:
	var unit := _place_priest()
	assert_eq(unit.cell, FREE_CELL)
	assert_eq(sim.money, 500)
	assert_null(window.placing)
	assert_eq(window.selected, unit)


func test_refused_place_keeps_placing_and_explains() -> void:
	window.hud.shop_pressed.emit(PRIEST)
	_click(_screen(Vector2i(14, 3))) # em cima do caminho
	assert_eq(sim.units.size(), 0)
	assert_eq(window.placing, PRIEST)
	assert_eq(window.hud.message_text(), Texts.refusal(&"outside_area"))


func test_shop_again_cancels() -> void:
	window.hud.shop_pressed.emit(PRIEST)
	window.hud.shop_pressed.emit(PRIEST)
	assert_null(window.placing)


func test_select_and_deselect() -> void:
	var unit := _place_priest()
	_click(_screen(Vector2i(24, 6)))
	assert_null(window.selected)
	_click(_screen(FREE_CELL))
	assert_eq(window.selected, unit)


func test_upgrade_and_sell_buttons() -> void:
	var unit := _place_priest()
	window.hud.upgrade_pressed.emit(0)
	assert_eq(unit.upgrades[0], 1)
	window.hud.sell_pressed.emit()
	assert_eq(sim.units.size(), 0)
	assert_null(window.selected)


func test_drag_pans_without_clicking() -> void:
	_place_priest()
	window.zoom_by(0.5)
	await wait_process_frames(2)
	var before := window.camera.position
	var start := _screen(Vector2i(24, 6))
	_mouse(start, true)
	var motion := InputEventMouseMotion.new()
	motion.position = start + Vector2(80, 40)
	motion.relative = Vector2(80, 40)
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	window._unhandled_input(motion)
	_mouse(motion.position, false)
	await wait_process_frames(2)
	assert_ne(window.camera.position, before)
	assert_not_null(window.selected, "arrastar não é clicar")


func test_start_wave_and_speed() -> void:
	window.hud.start_wave_pressed.emit()
	assert_eq(sim.state, SimTypes.GameState.WAVE_RUNNING)
	window.hud.speed_pressed.emit()
	assert_eq(main.runner.speed, 2)
	window.hud.speed_pressed.emit()
	assert_eq(main.runner.speed, 1)


func test_wave_is_drawn_and_defeat_can_restart() -> void:
	_place_priest()
	window.hud.start_wave_pressed.emit()
	for i in 90:
		main.runner.advance(1.0 / 30.0)
	await wait_process_frames(2)
	sim.lives = 1
	sim.enemies[0].distance = 1000.0
	main.runner.advance(1.0 / 30.0)
	await wait_process_frames(2)
	assert_true(window.hud.is_end_screen_visible())
	window.hud.restart_pressed.emit()
	await wait_process_frames(2)
	assert_ne(main.sim, sim)
	assert_eq(main.sim.lives, 20)
	assert_false(window.hud.is_end_screen_visible())
	assert_null(window.selected)


func test_buttons_are_big_enough() -> void:
	for button in window.hud.find_children("*", "Button", true, false):
		assert_gte(button.custom_minimum_size.y, 64.0, button.name)


func test_side_panel_fills_the_right_edge() -> void:
	var screen := window.get_viewport().get_visible_rect().size
	for selected in [false, true]:
		if selected:
			_place_priest()
			await wait_process_frames(2)
		var rect := window.hud.side_panel_rect()
		assert_almost_eq(rect.size.x, Hud.SIDE_WIDTH, 1.0)
		assert_almost_eq(rect.end.x, screen.x, 1.0)
		assert_almost_eq(rect.end.y, screen.y, 1.0)


func test_texts_fit_in_every_language() -> void:
	for def in WindowMode.ROSTER:
		sim.money = 5000
		window.hud.shop_pressed.emit(def)
		_click(_screen(FREE_CELL))
		for locale in Language.LOCALES:
			TranslationServer.set_locale(locale)
			await wait_process_frames(3)
			assert_almost_eq(window.hud.side_panel_rect().size.x, Hud.SIDE_WIDTH, 1.0, locale)
			assert_lte(window.hud.side_panel_rect().end.y, window.get_viewport().get_visible_rect().size.y + 1.0, locale)
			for button in window.hud.find_children("*", "Button", true, false):
				for label in button.find_children("*", "Label", true, false):
					assert_true(button.get_global_rect().encloses(label.get_global_rect()), "%s: %s" % [locale, label.text])
		window.hud.sell_pressed.emit()
	TranslationServer.set_locale("pt_BR")


func test_language_can_be_chosen_in_game() -> void:
	var before := TranslationServer.get_locale()
	for button in window.hud.find_children("*", "Button", true, false):
		if button.text == "Français":
			button.pressed.emit()
	assert_eq(TranslationServer.get_locale(), "fr")
	Language.choose(before)


func test_whole_village_is_visible_beside_the_panel() -> void:
	var screen := window.get_viewport().get_visible_rect().size
	var free := Rect2(0, Hud.TOP_HEIGHT, screen.x - Hud.SIDE_WIDTH, screen.y - Hud.TOP_HEIGHT)
	for corner in [Vector3(-2, 0, 0), Vector3(45, 0, 20), Vector3(0, 0, 24), Vector3(40, 0, 0)]:
		assert_true(free.has_point(window.camera.unproject_position(corner)), str(corner))
