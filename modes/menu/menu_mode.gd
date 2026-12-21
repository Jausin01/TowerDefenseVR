class_name MenuMode
extends CanvasLayer
## O menu: título, missões, heróis e opções. Só avisa do que foi escolhido; quem age é Main.

signal continue_pressed
signal mission_started(index: int, difficulty: int, on_table: bool)
signal progress_reset
signal quit_pressed

const TITLE := &"title"
const MISSIONS := &"missions"
const HEROES := &"heroes"
const OPTIONS := &"options"

var missions := MissionsScreen.new()
var confirm := ConfirmOverlay.new()

var _root := Control.new()
var _title := TitleScreen.new()
var _screens: Dictionary[StringName, Control] = {}
var _languages := LanguageOverlay.new()
var _saved: Simulation


func _init() -> void:
	_root.theme = Ui.theme()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var options := OptionsScreen.new()
	_screens = {TITLE: _title, MISSIONS: missions, HEROES: HeroesScreen.new(WindowMode.ROSTER), OPTIONS: options}
	for screen: Control in _screens.values() + [confirm, _languages]:
		_root.add_child(screen)
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for screen: StringName in [MISSIONS, HEROES, OPTIONS]:
		_screens[screen].back_pressed.connect(show_screen.bind(TITLE))
	_title.continue_pressed.connect(continue_pressed.emit)
	_title.screen_pressed.connect(show_screen)
	_title.quit_pressed.connect(quit_pressed.emit)
	missions.start_pressed.connect(_start)
	options.erase_pressed.connect(_ask_to_erase)
	_title.language_pressed.connect(_languages.show)
	options.language_pressed.connect(_languages.show)


## saved é a partida guardada, ou null.
func setup(progress: Progress, saved: Simulation, has_table: bool) -> void:
	_saved = saved
	_title.show_saved(saved)
	missions.setup(progress, has_table)


func show_screen(screen: StringName) -> void:
	for id in _screens:
		_screens[id].visible = id == screen


func current_screen() -> StringName:
	for id in _screens:
		if _screens[id].visible:
			return id
	return &""


func _start(index: int, difficulty: int, on_table: bool) -> void:
	if _saved == null:
		mission_started.emit(index, difficulty, on_table)
		return
	var text := Texts.t("MENU_REPLACE_TEXT") % [Texts.t(_saved.map.display_name), _saved.wave_index + 1]
	confirm.ask("MENU_REPLACE", text, "MENU_START_ANYWAY", mission_started.emit.bind(index, difficulty, on_table))


func _ask_to_erase() -> void:
	confirm.ask("MENU_ERASE", "MENU_ERASE_TEXT", "MENU_ERASE", progress_reset.emit)
