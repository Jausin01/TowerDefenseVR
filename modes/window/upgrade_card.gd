class_name UpgradeCard
extends Button
## Uma melhoria à venda: nome, efeito e preço.

var _name: Label
var _effect: Label
var _cost: Label


func _init(action: Callable) -> void:
	theme_type_variation = &"CardButton"
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(0, 120)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pressed.connect(action)
	var row := Ui.row(self, 10)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	var texts := Ui.column(row, -4)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	_name = Ui.paragraph(texts, "", 27)
	_effect = Ui.paragraph(texts, "", 22, Look.DIM)
	for label in [_name, _effect]:
		label.add_theme_constant_override("line_spacing", -6)
	_cost = Ui.label(row, "", 34, Look.BRASS)
	Ui.let_clicks_through(self)


func show_upgrade(unit: UnitState, path: int, money: int) -> void:
	var upgrade := unit.next_upgrade(path)
	disabled = upgrade == null or money < upgrade.cost
	var shown: UpgradeDef = upgrade if upgrade != null else unit.def.upgrade_paths[path][-1]
	_name.text = Texts.t(shown.display_name)
	_effect.text = Texts.t("UI_MAX_LEVEL") if upgrade == null else Texts.describe_upgrade(upgrade)
	_cost.text = "" if upgrade == null else str(upgrade.cost)
	get_child(0).modulate.a = 0.6 if disabled else 1.0
