class_name Hud
extends CanvasLayer
## Interface do modo janela. Mostra o estado e avisa dos cliques; não altera nada.

signal shop_pressed(def: UnitClassDef)
signal start_wave_pressed
signal speed_pressed
signal pause_pressed
signal zoom_pressed(closer: bool)
signal upgrade_pressed(path: int)
signal sell_pressed
signal restart_pressed
signal table_pressed

const SIDE_WIDTH := 440.0
const TOP_HEIGHT := 88.0
const MESSAGE_SECONDS := 2.5

var _root := Control.new()
var _side: Control
var _money: Label
var _lives: Label
var _wave: Label
var _speed: Button
var _language: Button
var _table: Button
var _languages: Control
var _pause: Button
var _start: Button
var _shop: Dictionary[UnitClassDef, Button] = {}
var _unit_panel: VBoxContainer
var _unit_name: Label
var _unit_stats: Label
var _unit_courage: Label
var _upgrades: Array[Button] = []
var _sell: Button
var _wave_panel: VBoxContainer
var _wave_info: Label
var _message: Label
var _message_left := 0.0
var _end: Control
var _end_title: Label
var _end_text: Label


func build(roster: Array[UnitClassDef]) -> void:
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = Ui.theme()
	add_child(_root)
	_build_top_bar()
	_build_side_panel(roster)
	_build_map_controls()
	_build_end_screen()
	_build_language_screen()


func _process(delta: float) -> void:
	_message_left -= delta
	_message.visible = _message_left > 0.0


func show_message(text: String) -> void:
	_message.text = text
	_message_left = MESSAGE_SECONDS


func message_text() -> String:
	return _message.text


func is_end_screen_visible() -> bool:
	return _end.visible


func side_panel_rect() -> Rect2:
	return _side.get_global_rect()


func show_table_button(shown: bool) -> void:
	_table.visible = shown


func refresh(sim: Simulation, runner: SimRunner, selected: UnitState, placing: UnitClassDef) -> void:
	var total := sim.map.waves.size()
	_money.text = str(sim.money)
	_lives.text = str(sim.lives)
	_wave.text = "%d / %d" % [mini(sim.wave_index + 1, total), total]
	_language.text = Language.current_name()
	_speed.text = "%dx" % runner.speed
	_pause.text = Texts.t("UI_RESUME") if runner.paused else Texts.t("UI_PAUSE")
	for def in _shop:
		_shop[def].disabled = sim.money < def.cost and placing != def
		_shop[def].set_pressed_no_signal(placing == def)
	var building := sim.state == SimTypes.GameState.BUILDING
	_start.disabled = not building
	_start.text = Texts.start_button(sim)
	_refresh_unit(sim, selected)
	_wave_panel.visible = selected == null and sim.wave_index < total
	if _wave_panel.visible:
		_wave_info.text = Texts.describe_wave(sim.map.waves[sim.wave_index])
	_refresh_end(sim)


func _refresh_unit(sim: Simulation, unit: UnitState) -> void:
	_unit_panel.visible = unit != null
	if unit == null:
		return
	_unit_name.text = Texts.t(unit.def.display_name)
	_unit_stats.text = Texts.describe_unit(unit)
	_unit_courage.text = Texts.describe_courage(unit)
	_unit_courage.modulate = Look.BLOOD if unit.is_panicking() else Color("8cc8ee")
	for path in _upgrades.size():
		var button := _upgrades[path]
		var upgrade := unit.next_upgrade(path)
		button.visible = path < unit.upgrades.size()
		if not button.visible:
			continue
		button.disabled = upgrade == null or sim.money < upgrade.cost
		button.text = Texts.upgrade_button(unit, path)
	_sell.text = Texts.t("UI_SELL") % unit.sell_value()


func _refresh_end(sim: Simulation) -> void:
	_end.visible = sim.is_over()
	if _end.visible:
		_end_title.text = Texts.end_title(sim)
		_end_title.modulate = Look.BRASS if sim.state == SimTypes.GameState.VICTORY else Look.BLOOD
		_end_text.text = Texts.end_text(sim)


func _build_top_bar() -> void:
	var bar := Ui.panel(_root)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_right = -SIDE_WIDTH
	bar.offset_bottom = TOP_HEIGHT
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	bar.add_child(row)
	_money = _stat(row, "UI_GOLD", Look.BRASS)
	_lives = _stat(row, "UI_LIVES", Look.BLOOD)
	_wave = _stat(row, "UI_WAVE", Look.BONE)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	_language = Ui.button(row, "", Vector2(170, 64), _show_languages.bind(true))
	_pause = Ui.button(row, "", Vector2(170, 64), pause_pressed.emit)
	_speed = Ui.button(row, "1x", Vector2(90, 64), speed_pressed.emit)


func _build_side_panel(roster: Array[UnitClassDef]) -> void:
	var panel := Ui.panel(_root)
	_side = panel
	panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -SIDE_WIDTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	Ui.label(column, "UI_HEROES", 28, Look.BRASS)
	for def in roster:
		_shop[def] = _shop_button(column, def)
	column.add_child(HSeparator.new())
	_build_unit_panel(column)
	_wave_panel = VBoxContainer.new()
	column.add_child(_wave_panel)
	Ui.label(_wave_panel, "UI_THIS_WAVE", 28, Look.BRASS)
	_wave_info = Ui.label(_wave_panel, "", 22)
	_wave_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)
	_start = Ui.button(column, "", Vector2(0, 92), start_wave_pressed.emit)
	_start.add_theme_font_size_override("font_size", 32)


func _shop_button(parent: Control, def: UnitClassDef) -> Button:
	var button := Ui.button(parent, "", Vector2(0, 116), shop_pressed.emit.bind(def))
	button.toggle_mode = true
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	row.add_theme_constant_override("separation", 14)
	button.add_child(row)
	var portrait := TextureRect.new()
	portrait.texture = def.portrait
	portrait.custom_minimum_size = Vector2(100, 100)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	row.add_child(portrait)
	var stripe := ColorRect.new()
	stripe.color = Look.UNITS.get(def.id, Look.BONE)
	stripe.custom_minimum_size = Vector2(6, 0)
	row.add_child(stripe)
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	row.add_child(texts)
	Ui.label(texts, def.display_name, 25)
	Ui.label(texts, Texts.ROLES.get(def.id, ""), 19, Look.DIM)
	Ui.label(texts, str(def.cost), 25, Look.BRASS)
	# O botão recebe o clique, não o conteúdo dele.
	for child in button.find_children("*", "Control", true, false):
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return button


func _build_unit_panel(parent: Control) -> void:
	_unit_panel = VBoxContainer.new()
	_unit_panel.add_theme_constant_override("separation", 8)
	parent.add_child(_unit_panel)
	_unit_name = Ui.label(_unit_panel, "", 28, Look.BRASS)
	_unit_stats = Ui.label(_unit_panel, "", 21)
	_unit_courage = Ui.label(_unit_panel, "", 21)
	for path in 2:
		var button := Ui.button(_unit_panel, "", Vector2(0, 92), upgrade_pressed.emit.bind(path))
		button.add_theme_font_size_override("font_size", 20)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_upgrades.append(button)
	_sell = Ui.button(_unit_panel, "", Vector2(0, 64), sell_pressed.emit)


func _build_map_controls() -> void:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	box.offset_left = 20
	box.offset_top = -92
	box.offset_bottom = -20
	_root.add_child(box)
	Ui.button(box, "−", Vector2(72, 72), zoom_pressed.emit.bind(false))
	Ui.button(box, "+", Vector2(72, 72), zoom_pressed.emit.bind(true))
	_table = Ui.button(box, "UI_PLAY_TABLE", Vector2(0, 72), table_pressed.emit)
	_table.visible = false

	_message = Ui.label(_root, "", 30)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_constant_override("outline_size", 12)
	_message.add_theme_color_override("font_outline_color", Color("0d0b10"))
	_message.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_message.offset_right = -SIDE_WIDTH
	_message.offset_top = -80
	_message.offset_bottom = -30


func _build_end_screen() -> void:
	var column := _overlay()
	_end = column.get_meta(&"overlay")
	_end_title = Ui.label(column, "", 56)
	_end_text = Ui.label(column, "", 26)
	for label in [_end_title, _end_text]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Ui.button(column, "UI_RESTART", Vector2(0, 88), restart_pressed.emit)


func _build_language_screen() -> void:
	var column := _overlay()
	_languages = column.get_meta(&"overlay")
	var title := Ui.label(column, "UI_LANGUAGE", 40, Look.BRASS)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for locale in Language.LOCALES:
		Ui.button(column, Language.LOCALES[locale], Vector2(0, 80), func() -> void:
			Language.choose(locale)
			_show_languages(false))
	Ui.button(column, "UI_CLOSE", Vector2(0, 64), _show_languages.bind(false))


func _show_languages(shown: bool) -> void:
	_languages.visible = shown


## Painel central sobre a tela escurecida. Retorna a coluna para o conteúdo.
func _overlay() -> VBoxContainer:
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.03, 0.05, 0.78)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.visible = false
	_root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var panel := Ui.panel(center)
	panel.custom_minimum_size = Vector2(720, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 24)
	column.set_meta(&"overlay", shade)
	panel.add_child(column)
	return column


func _stat(parent: Control, title: String, color: Color) -> Label:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size.x = 190
	parent.add_child(box)
	Ui.label(box, title, 22, Look.DIM)
	return Ui.label(box, "", 36, color)
