class_name HeroesScreen
extends MenuPage
## Consulta: quem são os heróis e o que cada melhoria faz.

var _refreshers: Array[Callable] = []


func _init(roster: Array[UnitClassDef]) -> void:
	super("UI_HEROES", preload("res://assets/ui/menu.png"), 0.7)
	var row := Ui.row(self, 30)
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 48)
	row.offset_top = 140
	for def in roster:
		_build_hero(row, def)


func _notification(what: int) -> void:
	# As descrições são montadas em código, e não só traduzidas pela tela.
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_TRANSLATION_CHANGED:
		for refresher in _refreshers:
			refresher.call()


func _build_hero(parent: Control, def: UnitClassDef) -> void:
	var panel := Ui.panel(parent)
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	var column := Ui.column(panel, 8)
	var portrait := Ui.picture(column, def.portrait, Vector2(0, 230))
	portrait.size_flags_vertical = SIZE_EXPAND_FILL
	Ui.title(column, def.display_name, 42, Look.BRASS)
	Ui.paragraph(column, Texts.ROLES.get(def.id, ""), 28)
	_described(column, Texts.describe_class.bind(def))
	var paths := Ui.row(column, 20)
	for path in def.upgrade_paths:
		var list := Ui.column(paths, 4)
		list.size_flags_horizontal = SIZE_EXPAND_FILL
		for upgrade in path:
			Ui.paragraph(list, upgrade.display_name, 26)
			var effect := _described(list, Texts.describe_upgrade.bind(upgrade))
			effect.custom_minimum_size.y = 58
			effect.vertical_alignment = VERTICAL_ALIGNMENT_TOP


func _described(parent: Control, describe: Callable) -> Label:
	var label := Ui.paragraph(parent, "", 23, Look.DIM)
	_refreshers.append(func() -> void: label.text = describe.call())
	return label
