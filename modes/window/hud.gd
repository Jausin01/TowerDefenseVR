class_name Hud
extends CanvasLayer
## Interface da partida na janela. Mostra o estado e avisa dos cliques; não altera nada.

signal shop_pressed(def: UnitClassDef)
signal start_wave_pressed
signal speed_pressed
signal pause_pressed
signal zoom_pressed(closer: bool)
signal upgrade_pressed(path: int)
signal sell_pressed
signal restart_pressed
signal table_pressed
signal menu_pressed
signal missions_pressed
signal next_pressed
## O jogo deve parar enquanto o menu da engrenagem está aberto.
signal options_toggled(opened: bool)

const BAR_HEIGHT := 330.0
const START_WIDTH := 400.0
const CARD_WIDTH := 190.0
const MESSAGE_SECONDS := 2.5
const MAX_ENEMY_KINDS := 4

var _root := Control.new()
var _bar: Control
var _money: Label
var _lives: Label
var _wave: Label
var _speed: Button
var _pause: Button
var _start: Button
var _shop: Dictionary[UnitClassDef, Button] = {}
var _message: Label
var _message_left := 0.0
# O centro da barra mostra uma destas três coisas.
var _wave_panel: Control
var _enemies: Array[Array] = []
var _hire_panel: Control
var _hire_name: Label
var _hire_role: Label
var _hire_stats: Label
var _unit_panel: Control
var _unit_name: Label
var _unit_stats: Label
var _unit_courage: Label
var _courage_bar: ProgressBar
var _upgrades: Array[UpgradeCard] = []
var _sell: Button
# Telas por cima.
var _options: Control
var _options_title: Label
var _table: Button
var _languages: Control
var _end: Control
var _end_title: Label
var _end_text: Label
var _medal_row: Control
var _medal: Label
var _next: Button


func build(roster: Array[UnitClassDef]) -> void:
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = Ui.theme()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_stats()
	_build_corner()
	_build_bar(roster)
	_build_message()
	_build_options()
	_build_end_screen()
	_build_languages()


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


func bar_rect() -> Rect2:
	return _bar.get_global_rect()


func show_table_button(shown: bool) -> void:
	_table.visible = shown


## Nome da cidade e da dificuldade, no menu da engrenagem.
func show_place(text: String) -> void:
	_options_title.text = text


## O que a vitória rendeu: medalha nova (texto vazio se nenhuma) e se há próxima cidade.
func show_rewards(medal: String, has_next: bool) -> void:
	_medal_row.visible = medal != ""
	_medal.text = medal
	_next.visible = has_next


func show_options(shown: bool) -> void:
	if _options.visible != shown:
		_options.visible = shown
		options_toggled.emit(shown)


func refresh(sim: Simulation, runner: SimRunner, selected: UnitState, placing: UnitClassDef) -> void:
	var total := sim.map.waves.size()
	_money.text = str(sim.money)
	_lives.text = str(sim.lives)
	_wave.text = Texts.t("UI_WAVE_OF") % [mini(sim.wave_index + 1, total), total]
	_speed.text = "%dx" % runner.speed
	_pause.icon = Ui.icon_texture("play" if runner.paused else "pause")
	for def in _shop:
		_shop[def].disabled = sim.money < def.cost and placing != def
		_shop[def].set_pressed_no_signal(placing == def)
		_shop[def].get_child(0).modulate.a = 0.45 if _shop[def].disabled else 1.0
	_start.disabled = sim.state != SimTypes.GameState.BUILDING
	_start.text = Texts.start_button(sim)
	_unit_panel.visible = selected != null
	_hire_panel.visible = selected == null and placing != null
	_wave_panel.visible = selected == null and placing == null and sim.wave_index < total
	if _unit_panel.visible:
		_refresh_unit(sim, selected)
	elif _hire_panel.visible:
		_hire_name.text = Texts.t(placing.display_name)
		_hire_role.text = Texts.t(Texts.ROLES.get(placing.id, ""))
		_hire_stats.text = Texts.describe_class(placing)
	elif _wave_panel.visible:
		_refresh_wave(sim.map.waves[sim.wave_index])
	_end.visible = sim.is_over()
	if _end.visible:
		show_options(false)
		_end_title.text = Texts.end_title(sim)
		_end_title.modulate = Look.BRASS if sim.state == SimTypes.GameState.VICTORY else Look.BLOOD
		_end_text.text = Texts.end_text(sim)


func _refresh_wave(wave: WaveDef) -> void:
	var entries := Texts.wave_entries(wave)
	for i in _enemies.size():
		var labels: Array = _enemies[i]
		labels[0].get_parent().visible = i < entries.size()
		if i < entries.size():
			labels[0].text = entries[i][0]
			labels[1].text = entries[i][1]


func _refresh_unit(sim: Simulation, unit: UnitState) -> void:
	_unit_name.text = Texts.t(unit.def.display_name)
	_unit_stats.text = Texts.describe_unit(unit)
	_unit_courage.text = Texts.describe_courage(unit)
	_unit_courage.modulate = Look.BLOOD if unit.is_panicking() else Look.COURAGE
	_courage_bar.max_value = unit.stat_max_courage()
	_courage_bar.value = unit.courage
	for path in _upgrades.size():
		_upgrades[path].visible = path < unit.upgrades.size()
		if _upgrades[path].visible:
			_upgrades[path].show_upgrade(unit, path, sim.money)
	_sell.text = Texts.t("UI_SELL") % unit.sell_value()


func _build_stats() -> void:
	var plate := Ui.panel(_root, &"PlatePanel")
	plate.position = Vector2(28, 20)
	var row := Ui.row(plate, 14)
	for item in [["coin", Look.BRASS], ["heart", Look.BLOOD]]:
		Ui.icon(row, item[0], 42, item[1])
		var value := Ui.label(row, "", 46, item[1])
		value.custom_minimum_size.x = 92 if item[0] == "coin" else 64
		if item[0] == "coin":
			_money = value
		else:
			_lives = value
	_wave = Ui.label(row, "", 38)


func _build_corner() -> void:
	var row := Ui.row(_root)
	_pause = Ui.icon_button(row, "pause", Vector2(92, 80), pause_pressed.emit)
	_speed = Ui.icon_button(row, "fast", Vector2(140, 80), speed_pressed.emit, "1x")
	Ui.icon_button(row, "gear", Vector2(92, 80), show_options.bind(true))
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN


func _build_bar(roster: Array[UnitClassDef]) -> void:
	var bar := PanelContainer.new()
	var style := Ui.box(Color("0e0b0d"), Color("5b4a41"), 24)
	style.set_border_width_all(0)
	style.border_width_top = 5
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	bar.add_theme_stylebox_override("panel", style)
	_root.add_child(bar)
	_bar = bar
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -BAR_HEIGHT
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var row := Ui.row(bar, 16)
	for def in roster:
		_shop[def] = _shop_card(row, def)
	var middle := MarginContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("margin_left", 20)
	middle.add_theme_constant_override("margin_right", 20)
	row.add_child(middle)
	_build_wave_panel(middle)
	_build_hire_panel(middle)
	_build_unit_panel(middle)
	var actions := Ui.column(row)
	actions.custom_minimum_size.x = START_WIDTH
	_start = Ui.button(actions, "", Vector2(0, 180), start_wave_pressed.emit, &"PrimaryButton")
	_start.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_start.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var zoom := Ui.row(actions)
	for closer in [false, true]:
		var button := Ui.icon_button(zoom, "plus" if closer else "minus", Vector2(0, Ui.TOUCH), zoom_pressed.emit.bind(closer))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _shop_card(parent: Control, def: UnitClassDef) -> Button:
	var card := Ui.button(parent, "", Vector2(CARD_WIDTH, 0), shop_pressed.emit.bind(def), &"CardButton")
	card.toggle_mode = true
	card.clip_contents = true
	card.custom_minimum_size.y = 280
	var column := Ui.column(card, 0)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	var portrait := Ui.picture(column, def.portrait, Vector2.ZERO)
	portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var name_label := Ui.paragraph(column, def.display_name, 23)
	name_label.custom_minimum_size.y = 62
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_constant_override("line_spacing", -6)
	var price := PanelContainer.new()
	var plate := Ui.box(Color("0e0b0d"), Color("0e0b0d"), 2)
	plate.content_margin_left = 10
	plate.content_margin_right = 8
	price.add_theme_stylebox_override("panel", plate)
	card.add_child(price)
	Ui.label(price, str(def.cost), 32, Look.BRASS)
	price.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 4)
	price.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	Ui.let_clicks_through(card)
	return card


func _build_wave_panel(parent: Control) -> void:
	var column := Ui.column(parent, 10)
	_wave_panel = column
	Ui.title(column, "UI_THIS_WAVE", 40, Look.BRASS)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 12)
	column.add_child(grid)
	for i in MAX_ENEMY_KINDS:
		var entry := Ui.column(grid, -2)
		entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_enemies.append([Ui.paragraph(entry, "", 29), Ui.paragraph(entry, "", 23, Look.DIM)])


func _build_hire_panel(parent: Control) -> void:
	var column := Ui.column(parent, 8)
	_hire_panel = column
	_hire_name = Ui.title(column, "", 42, Look.BRASS)
	_hire_role = Ui.paragraph(column, "", 30)
	_hire_stats = Ui.paragraph(column, "", 27, Look.DIM)
	Ui.paragraph(column, "UI_PLACE_HINT", 27, Look.DIM)


func _build_unit_panel(parent: Control) -> void:
	var column := Ui.column(parent, 8)
	_unit_panel = column
	var head := Ui.row(column, 20)
	_unit_name = Ui.title(head, "", 38, Look.BRASS)
	Ui.spacer(head)
	_unit_stats = Ui.label(head, "", 25, Look.DIM)
	var courage := Ui.row(column, 16)
	_unit_courage = Ui.label(courage, "", 25)
	_unit_courage.custom_minimum_size.x = 210
	_courage_bar = ProgressBar.new()
	_courage_bar.show_percentage = false
	_courage_bar.custom_minimum_size.y = 20
	_courage_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_courage_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_courage_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	courage.add_child(_courage_bar)
	_sell = Ui.button(courage, "", Vector2(220, Ui.TOUCH), sell_pressed.emit)
	_sell.add_theme_font_size_override("font_size", 28)
	var cards := Ui.row(column, 14)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for path in 2:
		var card := UpgradeCard.new(upgrade_pressed.emit.bind(path))
		cards.add_child(card)
		_upgrades.append(card)


func _build_message() -> void:
	_message = Ui.label(_root, "", 34)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_constant_override("outline_size", 14)
	_message.add_theme_color_override("font_outline_color", Color("0d0b10"))
	_message.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_message.offset_top = -BAR_HEIGHT - 70
	_message.offset_bottom = -BAR_HEIGHT - 16


func _build_options() -> void:
	var column := Ui.overlay(_root, 640)
	_options = column.get_meta(&"overlay")
	_options_title = _centered(Ui.title(column, "", 46, Look.BRASS))
	Ui.button(column, "UI_RESUME", Vector2(0, 92), show_options.bind(false), &"PrimaryButton").add_theme_font_size_override("font_size", 40)
	_table = Ui.button(column, "UI_PLAY_TABLE", Vector2(0, 76), table_pressed.emit)
	_table.visible = false
	Ui.button(column, "UI_RESTART", Vector2(0, 76), restart_pressed.emit)
	Ui.button(column, "UI_LANGUAGE", Vector2(0, 76), _show_languages.bind(true))
	Ui.button(column, "UI_SAVE_AND_LEAVE", Vector2(0, 76), menu_pressed.emit)


func _build_end_screen() -> void:
	var column := Ui.overlay(_root, 760)
	_end = column.get_meta(&"overlay")
	_end_title = _centered(Ui.title(column, "", 76))
	_end_text = _centered(Ui.paragraph(column, "", 32))
	_medal_row = Ui.row(column, 14)
	_medal_row.alignment = BoxContainer.ALIGNMENT_CENTER
	Ui.icon(_medal_row, "medal", 64, Look.BRASS)
	_medal = Ui.label(_medal_row, "", 32, Look.BRASS)
	_next = Ui.button(column, "UI_NEXT_CITY", Vector2(0, 96), next_pressed.emit, &"PrimaryButton")
	Ui.button(column, "UI_PLAY_AGAIN", Vector2(0, 80), restart_pressed.emit)
	Ui.button(column, "UI_MISSIONS", Vector2(0, 80), missions_pressed.emit)
	show_rewards("", false)


func _build_languages() -> void:
	_languages = LanguageOverlay.new()
	_root.add_child(_languages)


func _show_languages(shown: bool) -> void:
	_languages.visible = shown


static func _centered(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
