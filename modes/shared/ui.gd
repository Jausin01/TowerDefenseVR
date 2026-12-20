class_name Ui
## Peças de interface com o mesmo visual na janela e na mesa.


static func panel(parent: Control) -> PanelContainer:
	var result := PanelContainer.new()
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


static func button(parent: Control, text: String, min_size: Vector2, action: Callable) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size = min_size
	result.focus_mode = Control.FOCUS_NONE
	result.pressed.connect(action)
	parent.add_child(result)
	return result


static func theme() -> Theme:
	var result := Theme.new()
	result.set_stylebox("panel", "PanelContainer", box(Look.PANEL, Color("3d3540"), 12))
	result.set_stylebox("normal", "Button", box(Look.PANEL_LIGHT, Color("54495a"), 10))
	result.set_stylebox("hover", "Button", box(Color("3a3240"), Look.BRASS, 10))
	result.set_stylebox("pressed", "Button", box(Color("4a3c24"), Look.BRASS, 10))
	result.set_stylebox("hover_pressed", "Button", box(Color("4a3c24"), Look.BRASS, 10))
	result.set_stylebox("disabled", "Button", box(Color("1f1b22"), Color("2f2933"), 10))
	result.set_color("font_color", "Button", Look.BONE)
	result.set_color("font_hover_color", "Button", Color.WHITE)
	result.set_color("font_pressed_color", "Button", Color.WHITE)
	result.set_color("font_disabled_color", "Button", Color("6f6672"))
	result.set_font_size("font_size", "Button", 26)
	return result


static func box(color: Color, border: Color, margin: int) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = color
	result.border_color = border
	result.set_border_width_all(2)
	result.set_corner_radius_all(4)
	result.set_content_margin_all(margin)
	return result
