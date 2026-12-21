class_name TitleScreen
extends Control
## A primeira tela.

signal continue_pressed
signal screen_pressed(screen: StringName)
signal language_pressed
signal quit_pressed

var _continue: Button
var _city: Label
var _choose: Button
var _language: Button
var _saved: Simulation


func _init() -> void:
	Ui.picture(self, preload("res://assets/ui/menu.png"), Vector2.ZERO).set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.set_color(0, Color(0.04, 0.03, 0.04, 0.92))
	gradient.gradient.set_color(1, Color(0.04, 0.03, 0.04, 0.0))
	gradient.gradient.set_offset(1, 0.62)
	var shade := Ui.picture(self, gradient, Vector2.ZERO)
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	# O retrato encosta embaixo, à direita, e cresce com a altura da tela.
	var hero := Ui.picture(self, preload("res://assets/ui/hero.png"), Vector2.ZERO)
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero.set_anchors_preset(PRESET_FULL_RECT)
	hero.anchor_left = 0.44
	hero.anchor_right = 1.02
	hero.anchor_top = 0.08

	var title := Ui.title(self, "MENU_TITLE", 210, Color("eadfc6"))
	title.add_theme_font_override("font", Ui.weight(Ui.TITLE_FONT, 800))
	title.position = Vector2(92, 20)
	var column := Ui.column(self, 4)
	column.position = Vector2(76, 340)
	_continue = Ui.button(column, "", Vector2(690, 150), continue_pressed.emit, &"PrimaryButton")
	var texts := Ui.column(_continue, -14)
	texts.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
	texts.offset_left = 30
	texts.offset_bottom = -20
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	Ui.title(texts, "MENU_CONTINUE", 60, Color("fff3dc"))
	_city = Ui.label(texts, "", 32, Color("ffe1cf"))
	Ui.let_clicks_through(_continue)
	_choose = _item(column, "MENU_CHOOSE", screen_pressed.emit.bind(MenuMode.MISSIONS))
	_item(column, "UI_HEROES", screen_pressed.emit.bind(MenuMode.HEROES))
	_item(column, "MENU_OPTIONS", screen_pressed.emit.bind(MenuMode.OPTIONS))
	_item(column, "MENU_QUIT", quit_pressed.emit)
	var motto := Ui.label(self, "MENU_MOTTO", 32, Look.DIM)
	motto.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	motto.offset_left = 108
	motto.offset_top = -86
	_language = Ui.icon_button(self, "globe", Vector2(0, 76), language_pressed.emit, " ")
	_language.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT, PRESET_MODE_MINSIZE, 32)
	_language.grow_horizontal = GROW_DIRECTION_BEGIN


func _process(_delta: float) -> void:
	_language.text = Language.current_name()
	if _saved != null:
		_city.text = "%s · %s" % [Texts.t(_saved.map.display_name), Texts.t("UI_WAVE_OF") % [_saved.wave_index + 1, _saved.map.waves.size()]]


## Sem partida guardada, o destaque passa para "Escolher missão".
func show_saved(saved: Simulation) -> void:
	_continue.visible = saved != null
	_choose.theme_type_variation = &"ListButton" if saved != null else &"PrimaryButton"
	_choose.add_theme_font_size_override("font_size", 62)
	_choose.custom_minimum_size = Vector2(690, 90 if saved != null else 130)
	_saved = saved


func _item(parent: Control, text: String, action: Callable) -> Button:
	var result := Ui.button(parent, text, Vector2(690, 90), action, &"ListButton")
	result.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return result
