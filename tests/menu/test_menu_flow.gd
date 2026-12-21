extends GutTest
## Abre o jogo como o jogador abre: menu, missão, partida e de volta.

const SAVE := "user://test_match.save"
const PROGRESS := "user://test_progress.cfg"

var main: Main


func before_each() -> void:
	Language.settings_path = "user://test_settings.cfg"
	_clean()
	TranslationServer.set_locale("pt_BR")


func after_each() -> void:
	_clean()
	TranslationServer.set_locale("pt_BR")


func _clean() -> void:
	MatchSave.delete(SAVE)
	MatchSave.delete(PROGRESS)


func _launch() -> void:
	if main != null and is_instance_valid(main):
		main.free()
	main = load("res://app/main.tscn").instantiate()
	main.forced_mode = Main.Mode.MENU
	main.save_path = SAVE
	main.progress_path = PROGRESS
	add_child_autofree(main)
	TranslationServer.set_locale("pt_BR")
	main.runner.set_process(false)
	await wait_process_frames(2)


func _button(text: String) -> Button:
	for button in main.menu.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.text == text:
			return button
	return null


func _win() -> void:
	main.sim.state = SimTypes.GameState.VICTORY
	await wait_process_frames(2)


func test_opens_on_the_title_without_a_match() -> void:
	await _launch()
	assert_eq(main.menu.current_screen(), MenuMode.TITLE)
	assert_null(main.sim)
	assert_false(main.menu._title._continue.visible)


func test_choose_a_mission_and_play() -> void:
	await _launch()
	_button("MENU_CHOOSE").pressed.emit()
	assert_eq(main.menu.current_screen(), MenuMode.MISSIONS)
	main.menu.missions.select_difficulty(Difficulty.Level.TRIAL)
	_button("MISSION_WINDOW").pressed.emit()
	await wait_process_frames(2)
	assert_null(main.menu)
	assert_eq(main.sim.map, Campaign.MISSIONS[0].map)
	assert_eq(main.sim.difficulty, Difficulty.Level.TRIAL)
	assert_eq(main.sim.lives, 15)
	assert_false(main.runner.paused)


func test_closed_cities_do_not_start() -> void:
	await _launch()
	main.menu.show_screen(MenuMode.MISSIONS)
	watch_signals(main.menu)
	for index in [1, 5]:
		main.menu.missions.select(index)
		assert_null(_button("MISSION_WINDOW"))
		main.menu.missions.start(false)
	assert_signal_not_emitted(main.menu, "mission_started")


func test_leaving_keeps_the_match_for_later_even_after_closing_the_game() -> void:
	await _launch()
	main.menu.missions.start(false)
	main.sim.apply(Commands.StartWave.new())
	for i in 100:
		main.sim.step()
	var expected := main.sim.state_hash()
	main.window_mode.hud.menu_pressed.emit()
	await wait_process_frames(2)
	assert_eq(main.menu.current_screen(), MenuMode.TITLE)
	assert_null(main.window_mode)
	await _launch()
	main.menu.continue_pressed.emit()
	await wait_process_frames(2)
	assert_eq(main.sim.state_hash(), expected)
	assert_true(main.runner.paused)


func test_match_is_saved_when_a_wave_starts() -> void:
	await _launch()
	main.menu.missions.start(false)
	main.window_mode.hud.start_wave_pressed.emit()
	await wait_process_frames(2)
	assert_eq(MatchSave.load_match(SAVE).state, SimTypes.GameState.WAVE_RUNNING)


func test_warns_before_replacing_the_saved_match() -> void:
	MatchSave.save(Simulation.new(Campaign.MISSIONS[0].map, 5), SAVE)
	await _launch()
	main.menu.missions.start(false)
	assert_null(main.sim)
	assert_true(main.menu.confirm.visible)
	main.menu.confirm.accept()
	await wait_process_frames(2)
	assert_not_null(main.sim)


func test_victory_gives_a_medal_and_opens_the_next_city() -> void:
	await _launch()
	main.menu.missions.start(false)
	await _win()
	assert_true(main.progress.has_medal(&"vila", Difficulty.Level.PENANCE))
	assert_true(main.window_mode.hud._next.visible)
	assert_true(main.window_mode.hud._medal_row.visible)
	assert_false(FileAccess.file_exists(SAVE))
	main.window_mode.hud.next_pressed.emit()
	assert_eq(main.sim.map, Campaign.MISSIONS[1].map)
	main.window_mode.hud.missions_pressed.emit()
	await wait_process_frames(2)
	assert_eq(main.menu.current_screen(), MenuMode.MISSIONS)
	assert_eq(main.menu.missions.index, 1, "mostra a cidade que abriu")


func test_defeat_gives_nothing() -> void:
	await _launch()
	main.menu.missions.start(false)
	main.sim.state = SimTypes.GameState.DEFEAT
	await wait_process_frames(2)
	assert_false(main.progress.is_won(&"vila"))
	assert_false(main.window_mode.hud._next.visible)


func test_last_playable_city_has_no_next() -> void:
	await _launch()
	for mission in Campaign.MISSIONS.slice(0, 2):
		main.progress.award(mission.id, 0)
	main._start_mission(2, 0, false)
	await _win()
	assert_false(main.window_mode.hud._next.visible)


func test_erasing_progress_asks_first() -> void:
	await _launch()
	main.progress.award(&"vila", 0)
	main.menu._ask_to_erase()
	assert_true(main.progress.is_won(&"vila"))
	main.menu.confirm.accept()
	assert_false(main.progress.is_won(&"vila"))


func test_destinations_after_changing_mode() -> void:
	MatchSave.save(Simulation.new(Campaign.MISSIONS[0].map, 5), SAVE, MatchSave.TO_MATCH)
	await _launch()
	assert_not_null(main.window_mode, "volta direto para a partida")
	await _launch()
	assert_eq(main.menu.current_screen(), MenuMode.TITLE, "o destino vale uma vez só")
	MatchSave.save_target(MatchSave.TO_MISSIONS, SAVE)
	await _launch()
	assert_eq(main.menu.current_screen(), MenuMode.MISSIONS)


func test_damaged_files_open_the_menu() -> void:
	for path in [SAVE, PROGRESS]:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string("TDVR" if path == SAVE else "[medals]\n\nvila=\"lixo\"\n")
		file.close()
	await _launch()
	assert_eq(main.menu.current_screen(), MenuMode.TITLE)
	assert_false(main.progress.is_won(&"vila"))


## Nada sai da tela nem do botão, no PC (16:9) e no painel do Quest (16:10).
func test_screens_fit_in_every_language() -> void:
	MatchSave.save(Simulation.new(Campaign.MISSIONS[1].map, 5), SAVE)
	await _launch()
	main.progress.award(&"vila", 0)
	main.progress.award(&"porto", 0)
	main.menu.missions.setup(main.progress, true)
	var root: Control = main.menu._root
	for height in [1080, 1200]:
		root.set_anchors_preset(Control.PRESET_TOP_LEFT)
		root.size = Vector2(1920, height)
		for locale in Language.LOCALES:
			TranslationServer.set_locale(locale)
			for screen in [MenuMode.TITLE, MenuMode.MISSIONS, MenuMode.HEROES, MenuMode.OPTIONS]:
				main.menu.show_screen(screen)
				for index in (Campaign.MISSIONS.size() if screen == MenuMode.MISSIONS else 1):
					main.menu.missions.select(index)
					await wait_process_frames(2)
					_assert_fits(root, "%s %s %d %d" % [locale, screen, index, height])


func _assert_fits(root: Control, context: String) -> void:
	var screen := Rect2(Vector2.ZERO, root.size).grow(1)
	for node: Control in root.find_children("*", "Button", true, false) + root.find_children("*", "Label", true, false) + root.find_children("*", "PanelContainer", true, false):
		if not node.is_visible_in_tree() or node is MissionPlace or node.get_parent().get_parent() is MissionPlace:
			continue
		var rect := node.get_global_rect()
		if not screen.encloses(rect):
			fail_test("%s: fora da tela %s %s" % [context, node.get("text"), rect])
		if node is Button:
			assert_gte(node.custom_minimum_size.y, Ui.TOUCH)
			for label in node.find_children("*", "Label", true, false):
				if not rect.grow(1).encloses(label.get_global_rect()):
					fail_test("%s: texto fora do botão %s" % [context, label.text])


## O medidor só roda no Quest, mas precisa aguentar o menu e a partida.
func test_performance_log_works_with_and_without_a_match() -> void:
	await _launch()
	main.add_child(PerfLog.new(main))
	await wait_seconds(1.2)
	main.menu.missions.start(false)
	await wait_seconds(1.2)
	assert_not_null(main.sim)
