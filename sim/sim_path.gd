class_name SimPath
extends RefCounted
## Caminho dos inimigos como polilinha, percorrido por distância.

var points: PackedVector2Array
var _cumulative := PackedFloat32Array([0.0])


func _init(p_points: PackedVector2Array) -> void:
	points = p_points
	for i in range(1, points.size()):
		_cumulative.append(_cumulative[i - 1] + points[i - 1].distance_to(points[i]))


func length() -> float:
	return _cumulative[-1]


func position_at(distance: float) -> Vector2:
	var d := clampf(distance, 0.0, length())
	for i in range(1, points.size()):
		if d <= _cumulative[i]:
			var start := _cumulative[i - 1]
			return points[i - 1].lerp(points[i], (d - start) / (_cumulative[i] - start))
	return points[-1]
