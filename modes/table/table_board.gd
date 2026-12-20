class_name TableBoard
extends Node3D
## A maquete no mundo: onde está, para onde olha e de que tamanho é. Sempre nivelada.
## O conteúdo vai em `world`, que usa as mesmas medidas da simulação (1 = 1 casa).

## Parte do mapa que cabe na base, em casas, com o portão, a catedral e as casas em volta.
const AREA := Rect2(-4, -4, 50, 32)
const BASE_WIDTH := 1.2
const MIN_WIDTH := 0.6
const MAX_WIDTH := 2.0
const CELL := BASE_WIDTH / 50.0
const HALF_DEPTH := 16.0 * CELL
const HANDLE_Z := HALF_DEPTH + 0.17
const HANDLE_HALF_LENGTH := 0.1

var world := Node3D.new()

## Pose de cada mão que segura a maquete, agora e quando a pegada começou.
var _hands: Dictionary[int, Transform3D] = {}
var _start_hands: Dictionary[int, Transform3D] = {}
var _start: Transform3D


func _init() -> void:
	var center := AREA.get_center()
	world.scale = Vector3.ONE * CELL
	world.position = Vector3(-center.x, 0, -center.y) * CELL
	add_child(world)
	var bar := Look.add(self, Look.cylinder(0.012, 0.012, HANDLE_HALF_LENGTH * 2.0), Look.BRASS, Vector3(0, 0, HANDLE_Z))
	bar.rotation.z = PI / 2


func width() -> float:
	return BASE_WIDTH * scale.x


func to_cells(point: Vector3) -> Vector3:
	return _world_transform().affine_inverse() * point


func from_cells(point: Vector3) -> Vector3:
	return _world_transform() * point


func handle_position() -> Vector3:
	return transform * Vector3(0, 0, HANDLE_Z)


func distance_to_handle(point: Vector3) -> float:
	var local := transform.affine_inverse() * point
	var nearest := Vector3(clampf(local.x, -HANDLE_HALF_LENGTH, HANDLE_HALF_LENGTH), 0, HANDLE_Z)
	return (transform * nearest).distance_to(point)


## À frente de quem joga, um pouco abaixo dos olhos, com a bandeja do lado da pessoa.
func place_in_front(head: Transform3D) -> void:
	var forward := -head.basis.z
	forward.y = 0.0
	if forward.length() < 0.1: # olhando reto para baixo ou para cima
		forward = head.basis.y
		forward.y = 0.0
	forward = forward.normalized()
	var size := scale.x
	var distance := 0.35 + HANDLE_Z * size
	transform = Transform3D(Basis(Vector3.UP, atan2(-forward.x, -forward.z)).scaled(Vector3.ONE * size),
		head.origin + forward * distance + Vector3.DOWN * 0.45)
	_restart_grab()


func is_grabbed() -> bool:
	return not _hands.is_empty()


func grab(hand: int, pose: Transform3D) -> void:
	_hands[hand] = pose
	_restart_grab()


func drag(hand: int, pose: Transform3D) -> void:
	if not _hands.has(hand):
		return
	_hands[hand] = pose
	var ids := _hands.keys()
	var turn := 0.0
	var ratio := 1.0
	if ids.size() == 1:
		turn = _angle(_start_hands[hand].basis.x, pose.basis.x)
	else:
		var before := _start_hands[ids[1]].origin - _start_hands[ids[0]].origin
		var now := _hands[ids[1]].origin - _hands[ids[0]].origin
		turn = _angle(before, now)
		var size := _start.basis.get_scale().x
		ratio = now.length() / maxf(before.length(), 0.01)
		ratio = clampf(ratio, MIN_WIDTH / BASE_WIDTH / size, MAX_WIDTH / BASE_WIDTH / size)
	var turned := Basis(Vector3.UP, turn)
	transform = Transform3D((turned * _start.basis).scaled(Vector3.ONE * ratio),
		_middle(_hands) + turned * (_start.origin - _middle(_start_hands)) * ratio)


func release(hand: int) -> void:
	_hands.erase(hand)
	_restart_grab()


func _restart_grab() -> void:
	_start = transform
	_start_hands = _hands.duplicate()


func _middle(poses: Dictionary[int, Transform3D]) -> Vector3:
	var sum := Vector3.ZERO
	for pose: Transform3D in poses.values():
		sum += pose.origin
	return sum / poses.size()


## Giro em torno da vertical entre duas direções. 0 se uma delas está quase em pé.
func _angle(from: Vector3, to: Vector3) -> float:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	if a.length() < 0.3 * from.length() or b.length() < 0.3 * to.length():
		return 0.0
	return -a.angle_to(b)


func _world_transform() -> Transform3D:
	return transform * world.transform
