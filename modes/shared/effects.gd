class_name Effects
extends Node3D
## Efeitos curtos para os eventos da simulação. Cada um se apaga sozinho.


func stake(from: Vector3, to: Vector3, holy: bool) -> void:
	var node := Look.add(self, Look.box(Vector3(0.14, 0.14, 0.9)), Color("ffe9a8") if holy else Color("c98f55"), from, true)
	if from.distance_squared_to(to) > 0.01:
		node.basis = Basis.looking_at(to - from)
	var tween := node.create_tween()
	tween.tween_property(node, "position", to, 0.09)
	tween.tween_callback(node.queue_free)


func flame(from: Vector3, to: Vector3, radius: float) -> void:
	for i in 3:
		var node := _blob(0.3, Color(1.0, 0.45 + 0.15 * i, 0.15, 0.75), from)
		var tween := node.create_tween().set_parallel()
		tween.tween_property(node, "position", to + Vector3(0, 0.1 * i, 0), 0.12 + 0.05 * i)
		tween.tween_property(node, "scale", Vector3.ONE * radius * 2.2, 0.28)
		tween.tween_property(node.material_override, "albedo_color:a", 0.0, 0.32)
		tween.chain().tween_callback(node.queue_free)


func puff(at: Vector3, color: Color) -> void:
	var node := _blob(0.35, Color(color, 0.8), at + Vector3(0, 0.4, 0))
	_grow_and_fade(node, 2.2, 0.3)


func raise(at: Vector3) -> void:
	var node := Look.add(self, Look.cylinder(0.45, 0.2, 3.0), Color(0.65, 0.35, 1.0, 0.75), at + Vector3(0, 1.5, 0), true)
	_grow_and_fade(node, 1.4, 0.6)


func panic(at: Vector3) -> void:
	var node := Look.add(self, Look.ring(1.0, 0.18), Color(Look.BLOOD, 0.9), at + Vector3(0, 0.3, 0), true)
	_grow_and_fade(node, 2.2, 0.5)


func _blob(radius: float, color: Color, at: Vector3) -> MeshInstance3D:
	return Look.add(self, Look.sphere(radius), color, at, true)


func _grow_and_fade(node: MeshInstance3D, size: float, seconds: float) -> void:
	var tween := node.create_tween().set_parallel()
	tween.tween_property(node, "scale", Vector3.ONE * size, seconds)
	tween.tween_property(node.material_override, "albedo_color:a", 0.0, seconds)
	tween.chain().tween_callback(node.queue_free)
