class_name Ui
## Peças de interface com o mesmo visual no menu, na janela e na mesa: tinta, osso e pergaminho.

const TEXT_FONT := preload("res://assets/fonts/Grenze.ttf")
const TITLE_FONT := preload("res://assets/fonts/GrenzeGotisch.ttf")
## Menor altura de um botão na janela, para o ponteiro do Quest acertar.
const TOUCH := 72.0
## Canto das molduras, em pixels. O miolo se repete.
const FRAME_MARGIN := 24.0

static var _theme: Theme


static func panel(parent: Control, variation := &"") -> PanelContainer:
	var result := PanelContainer.new()
	result.theme_type_variation = variation
	parent.add_child(result)
	return result


static func label(parent: Control, text: String, size: int, color := Look.BONE) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", color)
	result.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(result)
	return result


## Como label(), com a letra dos títulos.
static func title(parent: Control, text: String, size: int, color := Look.BONE) -> Label:
	var result := label(parent, text, size, color)
	result.add_theme_font_override("font", weight(TITLE_FONT, 600))
	result.add_theme_constant_override("line_spacing", -4)
	return result


static func paragraph(parent: Control, text: String, size: int, color := Look.BONE) -> Label:
	var result := label(parent, text, size, color)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A letra tem entrelinha larga de nascença.
	result.add_theme_constant_override("line_spacing", -roundi(size * 0.25))
	return result


static func button(parent: Control, text: String, min_size: Vector2, action: Callable, variation := &"") -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size = min_size
	result.focus_mode = Control.FOCUS_NONE
	result.theme_type_variation = variation
	result.pressed.connect(action)
	parent.add_child(result)
	return result


static func icon_button(parent: Control, icon: String, min_size: Vector2, action: Callable, text := "") -> Button:
	var result := button(parent, text, min_size, action)
	result.icon = icon_texture(icon)
	result.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if text == "" else HORIZONTAL_ALIGNMENT_LEFT
	return result


static func icon_texture(icon: String) -> Texture2D:
	return load("res://assets/ui/icons/%s.svg" % icon)


static func picture(parent: Control, texture: Texture2D, min_size: Vector2, color := Color.WHITE) -> TextureRect:
	var result := TextureRect.new()
	result.texture = texture
	result.custom_minimum_size = min_size
	result.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	result.modulate = color
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(result)
	return result


## Ícone inteiro, quadrado.
static func icon(parent: Control, name: String, side: float, color := Color.WHITE) -> TextureRect:
	var result := picture(parent, icon_texture(name), Vector2(side, side), color)
	result.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return result


static func column(parent: Control, separation := 12) -> VBoxContainer:
	var result := VBoxContainer.new()
	result.add_theme_constant_override("separation", separation)
	parent.add_child(result)
	return result


static func row(parent: Control, separation := 12) -> HBoxContainer:
	var result := HBoxContainer.new()
	result.add_theme_constant_override("separation", separation)
	parent.add_child(result)
	return result


## Empurra o que vem depois para o fim da linha ou da coluna.
static func spacer(parent: Control) -> void:
	var result := Control.new()
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.size_flags_vertical = Control.SIZE_EXPAND_FILL
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(result)


## O botão recebe o clique, não o conteúdo dele.
static func let_clicks_through(button: Button) -> void:
	for child in button.find_children("*", "Control", true, false):
		child.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Painel central sobre a tela escurecida, escondido. Retorna a coluna para o conteúdo;
## a tela escurecida fica no meta "overlay" dela.
static func overlay(parent: Control, width := 720.0) -> VBoxContainer:
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.03, 0.82)
	shade.visible = false
	parent.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := panel(center)
	box.custom_minimum_size = Vector2(width, 0)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	box.add_child(margin)
	var result := column(margin, 18)
	result.set_meta(&"overlay", shade)
	return result


static func weight(font: Font, value: int) -> FontVariation:
	var result := FontVariation.new()
	result.base_font = font
	result.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): value}
	return result


static func theme() -> Theme:
	if _theme == null:
		_theme = _build_theme()
	return _theme


static func _build_theme() -> Theme:
	var result := Theme.new()
	result.default_font = weight(TEXT_FONT, 500)
	result.default_font_size = 28
	result.set_stylebox("panel", "PanelContainer", frame("panel", 30))
	_variation(result, &"PaperPanel", &"PanelContainer")
	# O pergaminho estica: repetida, a borda larga dele deixaria degraus.
	var paper := frame("paper", 44, 36)
	paper.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	paper.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	result.set_stylebox("panel", "PaperPanel", paper)
	_variation(result, &"PlatePanel", &"PanelContainer")
	result.set_stylebox("panel", "PlatePanel", frame("plate", 22, 32))
	var title_font := weight(TITLE_FONT, 600)
	result.set_font("font", "Button", title_font)
	result.set_font_size("font_size", "Button", 32)
	result.set_constant("h_separation", "Button", 12)
	result.set_constant("icon_max_width", "Button", 36)
	_button_styles(result, "Button", "button", "button_hover", "button_pressed", "button_off")
	_button_colors(result, "Button", Look.BONE, Color.WHITE, Color("8c8071"))
	_variation(result, &"PrimaryButton", &"Button")
	_button_styles(result, "PrimaryButton", "primary", "primary_hover", "primary_hover", "primary_off")
	_button_colors(result, "PrimaryButton", Color("fff3dc"), Color.WHITE, Color("a08a80"))
	result.set_font_size("font_size", "PrimaryButton", 46)
	_variation(result, &"ListButton", &"Button")
	result.set_font_size("font_size", "ListButton", 62)
	_button_colors(result, "ListButton", Color("d6c7ab"), Color.WHITE, Color("8c8071"))
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		result.set_stylebox(state, "ListButton", _margins(StyleBoxEmpty.new(), 30, 6))
	result.set_stylebox("hover", "ListButton", _margins(box(Color("2a1a1a", 0.9), Color("2a1a1a"), 0), 30, 6))
	# Escolhas sobre o pergaminho.
	_variation(result, &"ChoiceButton", &"Button")
	result.set_font("font", "ChoiceButton", weight(TEXT_FONT, 650))
	result.set_font_size("font_size", "ChoiceButton", 26)
	_button_colors(result, "ChoiceButton", Look.INK, Look.INK, Look.INK)
	for state in ["pressed", "hover_pressed"]:
		result.set_stylebox(state, "ChoiceButton", box(Look.INK, Look.INK, 4))
		result.set_color("font_%s_color" % state, "ChoiceButton", Look.BONE)
	result.set_stylebox("normal", "ChoiceButton", box(Color(0, 0, 0, 0), Color("5b4a41"), 4))
	result.set_stylebox("hover", "ChoiceButton", box(Color("b9a685"), Look.INK, 4))
	# Cartas de herói e de melhoria.
	_variation(result, &"CardButton", &"Button")
	result.set_stylebox("normal", "CardButton", box(Color("191416"), Color("6d5c4b"), 4))
	result.set_stylebox("hover", "CardButton", box(Color("2a2022"), Look.BRASS, 4))
	result.set_stylebox("pressed", "CardButton", box(Color("3a1a18"), Look.BLOOD, 4))
	result.set_stylebox("hover_pressed", "CardButton", box(Color("3a1a18"), Look.BLOOD, 4))
	result.set_stylebox("disabled", "CardButton", box(Color("131012"), Color("352c28"), 4))
	result.set_stylebox("background", "ProgressBar", box(Color("2b2022"), Color("6d5c4b"), 0))
	result.set_stylebox("fill", "ProgressBar", box(Color("8fb4c4"), Color("2b2022"), 0))
	return result


static func _variation(target: Theme, name: StringName, base: StringName) -> void:
	target.set_type_variation(name, base)


static func _button_styles(target: Theme, type: String, normal: String, hover: String, pressed: String, disabled: String) -> void:
	for item in [["normal", normal], ["hover", hover], ["pressed", pressed], ["hover_pressed", pressed], ["disabled", disabled]]:
		target.set_stylebox(item[0], type, _margins(frame(item[1], 14), 24, 14))


static func _button_colors(target: Theme, type: String, normal: Color, active: Color, disabled: Color) -> void:
	for prefix in ["font", "icon"]:
		target.set_color("%s%s_color" % [prefix, "_normal" if prefix == "icon" else ""], type, normal)
		target.set_color("%s_disabled_color" % prefix, type, disabled)
		for state in ["hover", "pressed", "hover_pressed"]:
			target.set_color("%s_%s_color" % [prefix, state], type, active)


## Moldura irregular de assets/ui/. O meio se repete em vez de esticar.
static func frame(name: String, margin: int, corner := FRAME_MARGIN) -> StyleBoxTexture:
	var result := StyleBoxTexture.new()
	result.texture = load("res://assets/ui/frame_%s.png" % name)
	result.set_texture_margin_all(corner)
	result.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	result.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	result.set_content_margin_all(margin)
	return result


static func box(color: Color, border: Color, margin: int) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = color
	result.border_color = border
	result.set_border_width_all(3)
	result.set_content_margin_all(margin)
	return result


static func _margins(style: StyleBox, horizontal: int, vertical: int) -> StyleBox:
	style.content_margin_left = horizontal
	style.content_margin_right = horizontal
	style.content_margin_top = vertical
	style.content_margin_bottom = vertical
	return style
