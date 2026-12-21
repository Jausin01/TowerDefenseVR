class_name MenuPage
extends Control
## Base das telas internas do menu: fundo, botão de voltar e título.

signal back_pressed

var background: TextureRect

var _header: HBoxContainer


func _init(title: String, image: Texture2D, dim := 0.0) -> void:
	background = Ui.picture(self, image, Vector2.ZERO, Color.WHITE.darkened(dim))
	background.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_header = Ui.row(self, 28)
	_header.position = Vector2(40, 32)
	Ui.icon_button(_header, "back", Vector2(0, 80), back_pressed.emit, "MENU_BACK")
	if title != "":
		Ui.title(_header, title, 66)
