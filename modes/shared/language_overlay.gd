class_name LanguageOverlay
extends Control
## Escolha de idioma, por cima de qualquer tela.


func _init() -> void:
	theme = Ui.theme()
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := Ui.overlay(self)
	column.get_meta(&"overlay").visible = true
	var title := Ui.title(column, "UI_LANGUAGE", 50, Look.BRASS)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for locale in Language.LOCALES:
		Ui.button(column, Language.LOCALES[locale], Vector2(0, 80), func() -> void:
			Language.choose(locale)
			visible = false)
	Ui.button(column, "UI_CLOSE", Vector2(0, 76), func() -> void: visible = false)
