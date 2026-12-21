class_name MissionPlace
extends Button
## Uma cidade no mapa: medalhão, nome e medalhas ganhas.

const CIRCLE := 140.0
const SIZE := Vector2(280, 220)

## Recorta o desenho num círculo e põe o aro. É barato: só seis na tela.
const SHADER := "shader_type canvas_item;
uniform vec4 ring : source_color;
uniform float ring_width = 0.05;
uniform float light = 1.0;
void fragment() {
	vec2 p = UV - 0.5;
	float angle = atan(p.y, p.x);
	float edge = 0.47 + 0.008 * sin(angle * 7.0) + 0.006 * sin(angle * 12.0 + 1.0);
	float d = length(p);
	vec3 art = texture(TEXTURE, vec2((p.x * 0.62) + 0.5, UV.y)).rgb * light;
	COLOR = vec4(mix(art, ring.rgb, smoothstep(edge - ring_width - 0.01, edge - ring_width, d)), 1.0 - smoothstep(edge - 0.008, edge, d));
}"

static var _shader: Shader

var _mission: MissionDef
var _material := ShaderMaterial.new()
var _name: Label
var _lock: TextureRect
var _medals: Array[TextureRect] = []


func _init(mission: MissionDef, action: Callable) -> void:
	_mission = mission
	focus_mode = FOCUS_NONE
	custom_minimum_size = SIZE
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	pressed.connect(action)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	_material.shader = _shader
	var column := Ui.column(self, 2)
	column.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var art := Ui.picture(column, mission.art, Vector2(CIRCLE, CIRCLE))
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.size_flags_horizontal = SIZE_SHRINK_CENTER
	art.material = _material
	_lock = Ui.icon(art, "lock", 0, Look.DIM)
	_lock.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 42)
	_name = Ui.title(column, mission.title, 32)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_constant_override("outline_size", 12)
	_name.add_theme_color_override("font_outline_color", Color("0b090b"))
	var medals := Ui.row(column, 0)
	medals.alignment = BoxContainer.ALIGNMENT_CENTER
	for level in Difficulty.NAMES:
		_medals.append(Ui.icon(medals, "medal", 34, Look.BRASS))
	Ui.let_clicks_through(self)


func refresh(open: bool, selected: bool, progress: Progress) -> void:
	_lock.visible = not open
	_name.modulate = Color.WHITE if open else Color(0.8, 0.8, 0.8)
	_material.set_shader_parameter("ring", Look.BLOOD if selected else Color("0b090b"))
	_material.set_shader_parameter("ring_width", 0.06 if selected else 0.03)
	_material.set_shader_parameter("light", 1.0 if open else 0.35)
	for level in _medals.size():
		_medals[level].visible = progress.has_medal(_mission.id, level)
