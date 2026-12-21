class_name WorldPanel
extends Node3D
## Uma tela 2D dentro do mundo. Aceita o raio de quem aponta e o toque do dedo.

const POKE_IN := 0.01
const POKE_OUT := 0.025
## Um dedo que já está bem atrás da tela não conta como toque.
const POKE_DEPTH := -0.04

var buttons: Dictionary[String, Button] = {}
var root := PanelContainer.new()

var _viewport := SubViewport.new()
var _pixels: Vector2
var _size: Vector2
## Distância de cada dedo à tela no quadro anterior, e o ponto tocado.
var _finger_distance: Dictionary[int, float] = {}
var _touching: Dictionary[int, Vector2] = {}


func _init(pixels: Vector2i, width_m: float) -> void:
	_pixels = Vector2(pixels)
	_size = Vector2(width_m, width_m * _pixels.y / _pixels.x)
	_viewport.size = pixels
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_viewport)
	root.theme = Ui.theme()
	# Reto até a borda: a irregular deixaria cantos transparentes, caros em VR.
	root.add_theme_stylebox_override("panel", Ui.box(Color("100d0f"), Color("6d5c4b"), 18))
	_viewport.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var quad := QuadMesh.new()
	quad.size = _size
	var screen := Look.add(self, quad, Color.WHITE, Vector3.ZERO, true)
	var material := screen.material_override as StandardMaterial3D
	material.albedo_texture = _viewport.get_texture()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED


func button_position(button_name: String) -> Vector3:
	var pixel := buttons[button_name].get_global_rect().get_center()
	var local := (pixel / _pixels - Vector2(0.5, 0.5)) * _size
	return global_transform * Vector3(local.x, -local.y, 0)


## Ponto da tela atingido, em pixels, ou Vector2.INF.
func hit(from: Vector3, direction: Vector3) -> Vector2:
	if not is_visible_in_tree():
		return Vector2.INF
	var inverse := global_transform.affine_inverse()
	var origin := inverse * from
	var local := inverse.basis * direction
	if local.z >= -0.0001 or origin.z <= 0.0:
		return Vector2.INF
	return _to_pixel(origin - local * (origin.z / local.z))


func point_at(pixel: Vector2, is_pressed: bool) -> void:
	hover(pixel)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = is_pressed
	click.position = pixel
	click.global_position = pixel
	_viewport.push_input(click, true)


func hover(pixel: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pixel
	motion.global_position = pixel
	_viewport.push_input(motion, true)


## Acompanha um dedo. Retorna true no momento em que ele aperta a tela.
func touch(finger_id: int, finger: Vector3) -> bool:
	var local := global_transform.affine_inverse() * finger
	var distance := local.z * global_basis.get_scale().z
	var pixel := _to_pixel(local)
	var before: float = _finger_distance.get(finger_id, INF)
	_finger_distance[finger_id] = distance
	var reachable := is_visible_in_tree() and pixel.is_finite() and distance >= POKE_DEPTH
	if _touching.has(finger_id):
		if not reachable or distance > POKE_OUT:
			var last := _touching[finger_id]
			_touching.erase(finger_id)
			point_at(last, false)
		return false
	# Só conta quem veio da frente e atravessou a distância do toque agora.
	if not reachable or distance > POKE_IN or before <= POKE_IN or not is_finite(before):
		return false
	_touching[finger_id] = pixel
	point_at(pixel, true)
	return true


func _to_pixel(local: Vector3) -> Vector2:
	var unit := Vector2(local.x, -local.y) / _size + Vector2(0.5, 0.5)
	return unit * _pixels if Rect2(0, 0, 1, 1).has_point(unit) else Vector2.INF
