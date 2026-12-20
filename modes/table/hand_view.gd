class_name HandView
extends Node3D
## Mostra onde a mão pega e, quando ela aponta de longe, o raio.

var _cursor: MeshInstance3D
var _ray: MeshInstance3D


func _init() -> void:
	_cursor = Look.add(self, Look.sphere(0.006), Look.BRASS, Vector3.ZERO, true)
	var mesh := Look.cylinder(0.0008, 0.0008, 1.0)
	mesh.radial_segments = 6
	_ray = Look.add(self, mesh, Color(Look.BONE, 0.6), Vector3.ZERO, true)


## target é o fim do raio, ou Vector3.INF quando a mão não aponta para nada.
func refresh(hand: TableHand, target: Vector3) -> void:
	visible = hand.is_active
	_cursor.position = target if target.is_finite() else hand.point.origin
	_cursor.scale = Vector3.ONE * (0.7 if hand.is_pressed else 1.0)
	var along := target - hand.aim.origin
	_ray.visible = target.is_finite() and along.length() > 0.01
	if _ray.visible:
		_ray.position = hand.aim.origin + along / 2.0
		_ray.basis = Basis(Quaternion(Vector3.UP, along.normalized())) * Basis.from_scale(Vector3(1, along.length(), 1))
