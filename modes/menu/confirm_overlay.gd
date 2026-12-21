class_name ConfirmOverlay
extends Control
## Pergunta antes de algo que não tem volta.

var _title: Label
var _text: Label
var _yes: Button
var _action: Callable


func _init() -> void:
	visible = false
	var column := Ui.overlay(self, 760)
	column.get_meta(&"overlay").visible = true
	_title = Ui.title(column, "", 50, Look.BRASS)
	_text = Ui.paragraph(column, "", 32)
	var row := Ui.row(column)
	Ui.button(row, "MENU_CANCEL", Vector2(0, 88), hide).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_yes = Ui.button(row, "", Vector2(0, 88), accept, &"PrimaryButton")
	_yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_yes.add_theme_font_size_override("font_size", 36)


func ask(title: String, text: String, yes: String, action: Callable) -> void:
	_title.text = title
	_text.text = text
	_yes.text = yes
	_action = action
	show()


func accept() -> void:
	hide()
	_action.call()
