class_name MissionsScreen
extends MenuPage
## O mapa do condado e, à direita, a ficha da cidade escolhida.

signal start_pressed(index: int, difficulty: int, on_table: bool)

const MAP_SIZE := Vector2(1280, 800)
const SHEET_WIDTH := 600.0

var index := 0
var difficulty := Difficulty.Level.PENANCE

var _progress: Progress
var _has_table := false
var _places: Array[MissionPlace] = []
var _art: TextureRect
var _name: Label
var _story: Label
var _enemies: Label
var _playable: Control
var _locked: Label
var _levels: Array[Button] = []
var _medals: Array[TextureRect] = []
var _level_hint: Label
var _window_button: Button
var _table_button: Button


func _init() -> void:
	super("", preload("res://assets/ui/map.png"))
	background.set_anchors_preset(PRESET_TOP_LEFT)
	resized.connect(_place_cities)
	for i in Campaign.MISSIONS.size():
		var place := MissionPlace.new(Campaign.MISSIONS[i], select.bind(i))
		add_child(place)
		_places.append(place)
	_build_sheet()


func setup(progress: Progress, has_table: bool) -> void:
	_progress = progress
	_has_table = has_table
	select(Campaign.frontier(progress))


func select(new_index: int) -> void:
	index = new_index
	_refresh()


func select_difficulty(level: int) -> void:
	difficulty = level as Difficulty.Level
	_refresh()


func start(on_table: bool) -> void:
	if Campaign.is_open(index, _progress):
		start_pressed.emit(index, difficulty, on_table)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _progress != null:
		_refresh()


func _refresh() -> void:
	var mission := Campaign.MISSIONS[index]
	var open := Campaign.is_open(index, _progress)
	for i in _places.size():
		_places[i].refresh(Campaign.is_open(i, _progress), i == index, _progress)
	_art.texture = mission.art
	# Sem a ficha completa, o desenho não precisa ocupar a sobra.
	_art.custom_minimum_size.y = 170 if open else 330
	_art.size_flags_vertical = SIZE_EXPAND_FILL if open else SIZE_FILL
	_art.modulate = Color.WHITE if open else Color(0.5, 0.5, 0.5)
	_name.text = Texts.t(mission.title)
	_story.text = Texts.t(mission.story)
	_playable.visible = open
	_locked.visible = not open
	_window_button.visible = open
	_table_button.visible = open and _has_table
	if not open:
		_locked.text = Texts.t("MISSION_SOON") if mission.map == null \
			else Texts.t("MISSION_LOCKED") % Texts.t(Campaign.MISSIONS[index - 1].title)
		return
	_enemies.text = ", ".join(mission.enemies().map(func(enemy: EnemyDef) -> String: return Texts.t(enemy.display_name)))
	for level in _levels.size():
		_levels[level].set_pressed_no_signal(level == difficulty)
		_medals[level].modulate = Color("8f5a12") if _progress.has_medal(mission.id, level) else Color(Look.INK, 0.22)
	_level_hint.text = Texts.t("DIFFICULTY_HINT") % [
		Difficulty.lives(mission.map, difficulty), roundi((Difficulty.HEALTH[difficulty] - 1.0) * 100.0)]


## O mapa cobre a tela inteira. O que sobra é cortado em cima, onde só há montanhas.
func _place_cities() -> void:
	var scale_factor := maxf(size.x / MAP_SIZE.x, size.y / MAP_SIZE.y)
	var corner := Vector2((size.x - MAP_SIZE.x * scale_factor) / 2.0, size.y - MAP_SIZE.y * scale_factor)
	background.position = corner
	background.size = MAP_SIZE * scale_factor
	for i in _places.size():
		var point := corner + Campaign.MISSIONS[i].spot * scale_factor
		_places[i].position = point - Vector2(MissionPlace.SIZE.x / 2.0, MissionPlace.CIRCLE / 2.0)


func _build_sheet() -> void:
	var sheet := Ui.panel(self, &"PaperPanel")
	sheet.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	sheet.offset_left = -SHEET_WIDTH - 30
	sheet.offset_right = -30
	sheet.offset_top = 24
	sheet.offset_bottom = -24
	var column := Ui.column(sheet, 10)
	_art = Ui.picture(column, null, Vector2(0, 170))
	_art.size_flags_vertical = SIZE_EXPAND_FILL
	_name = Ui.title(column, "", 56, Look.INK)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.add_theme_constant_override("line_spacing", -14)
	_story = Ui.paragraph(column, "", 28, Look.INK)
	_locked = Ui.paragraph(column, "", 34, Color("7a1712"))
	_playable = Ui.column(column, 8)
	Ui.title(_playable, "MISSION_ENEMIES", 36, Look.INK)
	_enemies = Ui.paragraph(_playable, "", 27, Look.INK)
	var levels := Ui.row(_playable, 8)
	for level in Difficulty.NAMES:
		var box := Ui.column(levels, 2)
		box.size_flags_horizontal = SIZE_EXPAND_FILL
		_medals.append(Ui.icon(box, "medal", 46))
		var button := Ui.button(box, Difficulty.NAMES[level], Vector2(0, Ui.TOUCH), select_difficulty.bind(level), &"ChoiceButton")
		button.toggle_mode = true
		_levels.append(button)
	_level_hint = Ui.paragraph(_playable, "", 24, Color("3a2a22"))
	_window_button = Ui.button(column, "MISSION_WINDOW", Vector2(0, 100), start.bind(false), &"PrimaryButton")
	_window_button.add_theme_font_size_override("font_size", 42)
	_table_button = Ui.button(column, "MISSION_TABLE", Vector2(0, 80), start.bind(true))
	_table_button.add_theme_font_size_override("font_size", 36)
