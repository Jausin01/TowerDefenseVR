class_name OptionsScreen
extends MenuPage

signal language_pressed
signal erase_pressed

var _language: Button


func _init() -> void:
	super("MENU_OPTIONS", preload("res://assets/ui/menu.png"), 0.7)
	var column := Ui.column(self, 20)
	column.position = Vector2(108, 220)
	_language = Ui.icon_button(column, "globe", Vector2(620, 96), language_pressed.emit, " ")
	Ui.button(column, "MENU_ERASE", Vector2(620, 96), erase_pressed.emit)


func _process(_delta: float) -> void:
	_language.text = "%s: %s" % [Texts.t("UI_LANGUAGE"), Language.current_name()]
