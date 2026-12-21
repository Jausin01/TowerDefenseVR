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
	main.forced_mode = Main.Mode.WINDOW
	main.save_path = "user://test_match.save"
	main.progress_path = "user://test_progress.cfg"
	add_child_autofree(main)
	TranslationServer.set_locale("pt_BR")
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


func after_each() -> void:
	MatchSave.delete("user://test_match.save")
	MatchSave.delete("user://test_progress.cfg")
	TranslationServer.set_locale("pt_BR")


func test_buttons_are_big_enough() -> void:
	for button in window.hud.find_children("*", "Button", true, false):
		assert_gte(button.custom_minimum_size.y, Ui.TOUCH, button.text)


## A barra tem altura fixa: se um texto não couber, ela cresce e cobre a cidade.
func _assert_bar_fits(context: String) -> void:
	await wait_process_frames(3)
	var screen := window.get_viewport().get_visible_rect().size
	var rect := window.hud.bar_rect()
	assert_almost_eq(rect.position, Vector2(0, screen.y - Hud.BAR_HEIGHT), Vector2.ONE, context)
	assert_almost_eq(rect.size, Vector2(screen.x, Hud.BAR_HEIGHT), Vector2.ONE, context)
	for button in window.hud.find_children("*", "Button", true, false):
		if button.is_visible_in_tree():
			for label in button.find_children("*", "Label", true, false):
				assert_true(button.get_global_rect().grow(1).encloses(label.get_global_rect()), "%s: %s" % [context, label.text])


func test_bar_keeps_its_size_in_every_language() -> void:
	for locale in Language.LOCALES:
		TranslationServer.set_locale(locale)
		sim.wave_index = 9
		await _assert_bar_fits(locale + " onda 10")
		for def in WindowMode.ROSTER:
			sim.money = 9000
			window.hud.shop_pressed.emit(def)
			await _assert_bar_fits("%s colocando %s" % [locale, def.id])
			_click(_screen(FREE_CELL))
			for level in 4:
				await _assert_bar_fits("%s %s nível %d" % [locale, def.id, level])
				for path in 2:
					window.hud.upgrade_pressed.emit(path)
			window.hud.sell_pressed.emit()


func test_bar_keeps_its_size_in_the_last_wave_of_every_city() -> void:
	sim.wave_index = 9
	for mission in Campaign.MISSIONS:
		if mission.map == null:
			continue
		sim.map = mission.map
		for locale in Language.LOCALES:
			TranslationServer.set_locale(locale)
			await _assert_bar_fits("%s %s" % [mission.id, locale])


func test_bar_has_room_for_every_enemy_kind() -> void:
	# A barra mostra os inimigos de uma onda, não os da cidade inteira.
	for mission in Campaign.MISSIONS:
		if mission.map == null:
			continue
		for i in mission.map.waves.size():
			var kinds := {}
			for group in mission.map.waves[i].groups:
				kinds[group.enemy.id] = true
			assert_lte(kinds.size(), Hud.MAX_ENEMY_KINDS, "%s onda %d" % [mission.id, i + 1])


func test_language_can_be_chosen_in_game() -> void:
	for button in window.hud.find_children("*", "Button", true, false):
		if button.text == "Français":
			button.pressed.emit()
	assert_eq(TranslationServer.get_locale(), "fr")


func test_whole_village_is_visible_above_the_bar() -> void:
	var screen := window.get_viewport().get_visible_rect().size
	var free := Rect2(0, 0, screen.x, screen.y - Hud.BAR_HEIGHT)
	for corner in [Vector3(-2, 0, 0), Vector3(45, 0, 20), Vector3(0, 0, 24), Vector3(40, 0, 0)]:
		assert_true(free.has_point(window.camera.unproject_position(corner)), str(corner))


func test_weaknesses_stay_visible_before_the_wave() -> void:
	sim.wave_index = 2
	await wait_process_frames(2)
	var shown := []
	for label in window.hud.find_children("*", "Label", true, false):
		if label.is_visible_in_tree():
			shown.append(label.text)
	assert_has(shown, Texts.describe_enemy(load("res://data/enemies/armored_demon.tres")))


func test_options_pause_and_give_back_the_rhythm() -> void:
	for paused in [false, true]:
		main.runner.paused = paused
		window.hud.show_options(true)
		assert_true(main.runner.paused)
		window.hud.show_options(false)
		assert_eq(main.runner.paused, paused)
