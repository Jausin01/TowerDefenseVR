class_name UnitPanel
extends WorldPanel
## A plaquinha ao lado do herói escolhido: melhorias e venda.

signal upgrade_pressed(path: int)
signal sell_pressed
signal close_pressed

var _name: Label
var _stats: Label
var _courage: Label


func _init() -> void:
	super(Vector2i(560, 560), 0.3)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	root.add_child(column)
	_name = Ui.title(column, "", 38, Look.BRASS)
	_stats = Ui.label(column, "", 27)
	_courage = Ui.label(column, "", 27)
	for path in 2:
		var button := Ui.button(column, "", Vector2(0, 108), upgrade_pressed.emit.bind(path))
		button.add_theme_font_override("font", Ui.weight(Ui.TEXT_FONT, 600))
		button.add_theme_font_size_override("font_size", 27)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		buttons["upgrade%d" % path] = button
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	for item in [["sell", "", sell_pressed.emit], ["close", "UI_CLOSE", close_pressed.emit]]:
		var button := Ui.button(row, item[1], Vector2(0, 84), item[2])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons[item[0]] = button


func refresh(sim: Simulation, unit: UnitState) -> void:
	_name.text = Texts.t(unit.def.display_name)
	_stats.text = Texts.describe_unit(unit)
	_courage.text = Texts.describe_courage(unit)
	_courage.modulate = Look.BLOOD if unit.is_panicking() else Look.COURAGE
	for path in 2:
		var button := buttons["upgrade%d" % path]
		var upgrade := unit.next_upgrade(path)
		button.text = Texts.upgrade_button(unit, path)
		button.disabled = upgrade == null or sim.money < upgrade.cost
	buttons["sell"].text = Texts.t("UI_SELL") % unit.sell_value()
