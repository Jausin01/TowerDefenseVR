class_name StatusPanel
extends WorldPanel
## A placa atrás da cidade: ouro, vidas, onda, inimigos e os comandos da partida.

signal start_pressed
signal pause_pressed
signal speed_pressed
signal restart_pressed
signal closer_pressed
signal window_pressed

var _money: Label
var _lives: Label
var _wave: Label
var _title: Label
var _info: Label


func _init() -> void:
	super(Vector2i(920, 660), 0.78)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	root.add_child(column)
	var stats := _row(column)
	_money = _stat(stats, "UI_GOLD", Look.BRASS)
	_lives = _stat(stats, "UI_LIVES", Look.BLOOD)
	_wave = _stat(stats, "UI_WAVE", Look.BONE)
	_title = Ui.title(column, "", 40, Look.BRASS)
	_info = Ui.paragraph(column, "", 27)
	_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var play := _row(column)
	_add(play, "start", "", start_pressed.emit, 2.4)
	buttons["start"].theme_type_variation = &"PrimaryButton"
	buttons["start"].add_theme_font_size_override("font_size", 36)
	_add(play, "restart", "UI_PLAY_AGAIN", restart_pressed.emit, 2.4)
	_add(play, "pause", "", pause_pressed.emit, 1.4)
	_add(play, "speed", "", speed_pressed.emit, 0.7)
	var extra := _row(column)
	_add(extra, "closer", "UI_BRING_CLOSER", closer_pressed.emit)
	_add(extra, "language", "", _next_language)
	_add(extra, "window", "UI_BACK_WINDOW", window_pressed.emit)


func refresh(sim: Simulation, runner: SimRunner) -> void:
	var total := sim.map.waves.size()
	_money.text = str(sim.money)
	_lives.text = str(sim.lives)
	_wave.text = "%d / %d" % [mini(sim.wave_index + 1, total), total]
	var over := sim.is_over()
	_title.text = Texts.end_title(sim) if over else Texts.t("UI_THIS_WAVE")
	_info.text = Texts.end_text(sim) if over else Texts.describe_wave(sim.map.waves[sim.wave_index])
	buttons["start"].visible = not over
	buttons["restart"].visible = over
	buttons["start"].disabled = sim.state != SimTypes.GameState.BUILDING
	buttons["start"].text = Texts.start_button(sim)
	buttons["pause"].text = Texts.t("UI_RESUME") if runner.paused else Texts.t("UI_PAUSE")
	buttons["speed"].text = "%dx" % runner.speed
	buttons["language"].text = Language.current_name()
	buttons["window"].text = Texts.t("UI_MISSIONS") if over else Texts.t("UI_BACK_WINDOW")


func _next_language() -> void:
	var locales := Language.LOCALES.keys()
	Language.choose(locales[(locales.find(TranslationServer.get_locale()) + 1) % locales.size()])


func _stat(parent: Control, title: String, color: Color) -> Label:
	var box := _row(parent)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.label(box, title, 28, Look.DIM)
	return Ui.label(box, "", 46, color)


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	return row


func _add(parent: Control, button_name: String, text: String, action: Callable, stretch := 1.0) -> void:
	var button := Ui.button(parent, text, Vector2(0, 84), action)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_stretch_ratio = stretch
	buttons[button_name] = button
