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

const SIDE_WIDTH := 440.0
const TOP_HEIGHT := 88.0
const MESSAGE_SECONDS := 2.5

var _root := Control.new()
var _side: Control
var _money: Label
var _lives: Label
var _wave: Label
var _speed: Button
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
	_root.theme = _create_theme()
	add_child(_root)
	_build_top_bar()
	_build_side_panel(roster)
	_build_map_controls()
	_build_end_screen()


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


func refresh(sim: Simulation, runner: SimRunner, selected: UnitState, placing: UnitClassDef) -> void:
	var total := sim.map.waves.size()
	_money.text = str(sim.money)
	_lives.text = str(sim.lives)
	_wave.text = "%d / %d" % [mini(sim.wave_index + 1, total), total]
	_speed.text = "%dx" % runner.speed
	_pause.text = "Continuar" if runner.paused else "Pausar"
	for def in _shop:
		_shop[def].disabled = sim.money < def.cost and placing != def
		_shop[def].set_pressed_no_signal(placing == def)
	var building := sim.state == SimTypes.GameState.BUILDING
	_start.disabled = not building
	_start.text = "Iniciar onda %d" % (sim.wave_index + 1) if building else "Onda em andamento"
	_refresh_unit(sim, selected)
	_wave_panel.visible = selected == null and sim.wave_index < total
	if _wave_panel.visible:
		_wave_info.text = Texts.describe_wave(sim.map.waves[sim.wave_index])
	_refresh_end(sim)


func _refresh_unit(sim: Simulation, unit: UnitState) -> void:
	_unit_panel.visible = unit != null
	if unit == null:
		return
	_unit_name.text = unit.def.display_name
	_unit_stats.text = Texts.describe_unit(unit)
	_unit_courage.text = "EM PÂNICO" if unit.is_panicking() else "Coragem %d / %d" % [
		ceili(unit.courage), roundi(unit.stat_max_courage())]
	_unit_courage.modulate = Look.BLOOD if unit.is_panicking() else Color("8cc8ee")
	for path in _upgrades.size():
		var button := _upgrades[path]
		var upgrade := unit.next_upgrade(path)
		button.visible = path < unit.upgrades.size()
		if not button.visible:
			continue
		button.disabled = upgrade == null or sim.money < upgrade.cost
		if upgrade == null:
			button.text = "%s\nNível máximo" % unit.def.upgrade_paths[path][-1].display_name
		else:
			button.text = "%s · %d\n%s" % [upgrade.display_name, upgrade.cost, Texts.describe_upgrade(upgrade)]
	_sell.text = "Vender por %d" % unit.sell_value()


func _refresh_end(sim: Simulation) -> void:
	_end.visible = sim.is_over()
	if sim.state == SimTypes.GameState.VICTORY:
		_end_title.text = "A cidade resistiu"
		_end_title.modulate = Look.BRASS
		_end_text.text = "As %d ondas foram vencidas, com %d vidas restantes." % [sim.map.waves.size(), sim.lives]
	elif sim.state == SimTypes.GameState.DEFEAT:
		_end_title.text = "A cidade caiu"
		_end_title.modulate = Look.BLOOD
		_end_text.text = "Os monstros chegaram à catedral na onda %d." % (sim.wave_index + 1)


func _build_top_bar() -> void:
	var bar := _panel(_root)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_right = -SIDE_WIDTH
	bar.offset_bottom = TOP_HEIGHT
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	bar.add_child(row)
	_money = _stat(row, "Ouro", Look.BRASS)
	_lives = _stat(row, "Vidas", Look.BLOOD)
	_wave = _stat(row, "Onda", Look.BONE)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	_pause = _button(row, "Pausar", Vector2(170, 64), pause_pressed.emit)
	_speed = _button(row, "1x", Vector2(90, 64), speed_pressed.emit)


func _build_side_panel(roster: Array[UnitClassDef]) -> void:
	var panel := _panel(_root)
	_side = panel
	panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -SIDE_WIDTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	_label(column, "Heróis", 28, Look.BRASS)
	for def in roster:
		_shop[def] = _shop_button(column, def)
	column.add_child(HSeparator.new())
	_build_unit_panel(column)
	_wave_panel = VBoxContainer.new()
	column.add_child(_wave_panel)
	_label(_wave_panel, "Nesta onda", 28, Look.BRASS)
	_wave_info = _label(_wave_panel, "", 22)
	_wave_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)
	_start = _button(column, "", Vector2(0, 92), start_wave_pressed.emit)
	_start.add_theme_font_size_override("font_size", 32)


func _shop_button(parent: Control, def: UnitClassDef) -> Button:
	var button := _button(parent, "", Vector2(0, 116), shop_pressed.emit.bind(def))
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
	_label(texts, def.display_name, 25)
	_label(texts, Texts.ROLES.get(def.id, ""), 19, Look.DIM)
	_label(texts, str(def.cost), 25, Look.BRASS)
	# O botão recebe o clique, não o conteúdo dele.
	for child in button.find_children("*", "Control", true, false):
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return button


func _build_unit_panel(parent: Control) -> void:
	_unit_panel = VBoxContainer.new()
	_unit_panel.add_theme_constant_override("separation", 8)
	parent.add_child(_unit_panel)
	_unit_name = _label(_unit_panel, "", 28, Look.BRASS)
	_unit_stats = _label(_unit_panel, "", 21)
	_unit_courage = _label(_unit_panel, "", 21)
	for path in 2:
		var button := _button(_unit_panel, "", Vector2(0, 92), upgrade_pressed.emit.bind(path))
		button.add_theme_font_size_override("font_size", 20)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_upgrades.append(button)
	_sell = _button(_unit_panel, "", Vector2(0, 64), sell_pressed.emit)


func _build_map_controls() -> void:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	box.offset_left = 20
	box.offset_top = -92
	box.offset_bottom = -20
	_root.add_child(box)
	_button(box, "−", Vector2(72, 72), zoom_pressed.emit.bind(false))
	_button(box, "+", Vector2(72, 72), zoom_pressed.emit.bind(true))

	_message = _label(_root, "", 30)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_constant_override("outline_size", 12)
	_message.add_theme_color_override("font_outline_color", Color("0d0b10"))
	_message.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_message.offset_right = -SIDE_WIDTH
	_message.offset_top = -80
	_message.offset_bottom = -30


func _build_end_screen() -> void:
	_end = ColorRect.new()
	(_end as ColorRect).color = Color(0.04, 0.03, 0.05, 0.78)
	_end.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end.visible = false
	_root.add_child(_end)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_end.add_child(center)
	var panel := _panel(center)
	panel.custom_minimum_size = Vector2(720, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 24)
	panel.add_child(column)
	_end_title = _label(column, "", 56)
	_end_text = _label(column, "", 26)
	for label in [_end_title, _end_text]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(column, "Reiniciar", Vector2(0, 88), restart_pressed.emit)


func _panel(parent: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	return panel


func _stat(parent: Control, title: String, color: Color) -> Label:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size.x = 190
	parent.add_child(box)
	_label(box, title, 22, Look.DIM)
	return _label(box, "", 36, color)


func _label(parent: Control, text: String, size: int, color := Look.BONE) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(label)
	return label


func _button(parent: Control, text: String, min_size: Vector2, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _create_theme() -> Theme:
	var theme := Theme.new()
	theme.set_stylebox("panel", "PanelContainer", _box(Look.PANEL, Color("3d3540"), 12))
	theme.set_stylebox("normal", "Button", _box(Look.PANEL_LIGHT, Color("54495a"), 10))
	theme.set_stylebox("hover", "Button", _box(Color("3a3240"), Look.BRASS, 10))
	theme.set_stylebox("pressed", "Button", _box(Color("4a3c24"), Look.BRASS, 10))
	theme.set_stylebox("hover_pressed", "Button", _box(Color("4a3c24"), Look.BRASS, 10))
	theme.set_stylebox("disabled", "Button", _box(Color("1f1b22"), Color("2f2933"), 10))
	theme.set_color("font_color", "Button", Look.BONE)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", Color.WHITE)
	theme.set_color("font_disabled_color", "Button", Color("6f6672"))
	theme.set_font_size("font_size", "Button", 26)
	return theme


func _box(color: Color, border: Color, margin: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	box.set_content_margin_all(margin)
	return box
