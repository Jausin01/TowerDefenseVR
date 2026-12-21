class_name MapView
extends Node3D
## Parte fixa do cenário: chão, caminho, áreas de construção e a vila em volta.

const PATH_WIDTH := 2.0

var _grid_lines: MeshInstance3D


## Com on_table, o chão é uma base do tamanho da maquete em vez de ir até o horizonte.
func setup(map: MapDef, on_table := false) -> void:
	var size := Vector2(map.grid_size)
	if on_table:
		var base := TableBoard.AREA
		var center := base.get_center()
		Look.add(self, Look.box(Vector3(base.size.x, 0.6, base.size.y)), Color("2a3036"), Vector3(center.x, -0.3, center.y))
		Look.add(self, Look.box(Vector3(base.size.x + 0.8, 0.5, base.size.y + 0.8)), Color("4a3826"), Vector3(center.x, -0.45, center.y))
	else:
		Look.add(self, Look.box(Vector3(size.x + 60, 0.2, size.y + 60)), Color("20262b"), Vector3(size.x / 2, -0.1, size.y / 2))
	_build_path(map.path_points)
	for area in map.build_areas:
		_build_area(area)
	_grid_lines = _build_grid_lines(map.build_areas)
	_build_village(map)
	show_grid(false)


## A grade só aparece enquanto o jogador escolhe onde colocar, para não poluir.
func show_grid(shown: bool) -> void:
	_grid_lines.visible = shown


func _build_path(points: PackedVector2Array) -> void:
	var edge := Color("3a322c")
	var fill := Color("6b5c4b")
	for layer in [[PATH_WIDTH + 0.35, edge, 0.01], [PATH_WIDTH, fill, 0.03]]:
		var width: float = layer[0]
		for i in points.size():
			Look.add(self, Look.cylinder(width / 2, width / 2, 0.02), layer[1], Vector3(points[i].x, layer[2], points[i].y))
			if i == 0:
				continue
			var delta := points[i] - points[i - 1]
			var middle := (points[i] + points[i - 1]) / 2
			var part := Look.add(self, Look.box(Vector3(delta.length(), 0.02, width)), layer[1], Vector3(middle.x, layer[2], middle.y))
			part.rotation.y = -delta.angle()


func _build_area(area: Rect2i) -> void:
	var center := Vector2(area.position) + Vector2(area.size) / 2.0
	Look.add(self, Look.box(Vector3(area.size.x + 0.2, 0.06, area.size.y + 0.2)), Color("5a5147"), Vector3(center.x, 0.0, center.y))
	Look.add(self, Look.box(Vector3(area.size.x, 0.08, area.size.y)), Color("3d4248"), Vector3(center.x, 0.0, center.y))


func _build_grid_lines(areas: Array[Rect2i]) -> MeshInstance3D:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for area in areas:
		for x in range(area.position.x, area.end.x + 1):
			mesh.surface_add_vertex(Vector3(x, 0.06, area.position.y))
			mesh.surface_add_vertex(Vector3(x, 0.06, area.end.y))
		for y in range(area.position.y, area.end.y + 1):
			mesh.surface_add_vertex(Vector3(area.position.x, 0.06, y))
			mesh.surface_add_vertex(Vector3(area.end.x, 0.06, y))
	mesh.surface_end()
	return Look.add(self, mesh, Color(Look.BRASS, 0.35), Vector3.ZERO, true)


func _build_village(map: MapDef) -> void:
	var path := SimPath.new(map.path_points)
	var rng := RandomNumberGenerator.new()
	rng.seed = map.scenery_seed # só enfeite: cada cidade tem sempre as mesmas casas
	var free := func(rect: Rect2) -> bool:
		for area in map.build_areas:
			if rect.grow(0.4).intersects(Rect2(area)):
				return false
		var distance := 0.0
		while distance <= path.length():
			if rect.grow(PATH_WIDTH / 2 + 0.4).has_point(path.position_at(distance)):
				return false
			distance += 0.5
		return true
	var houses: Array[Rect2] = []
	for attempt in 260:
		var size := Vector2(rng.randf_range(1.8, 3.2), rng.randf_range(1.6, 2.6))
		var rect := Rect2(Vector2(rng.randf_range(-3, map.grid_size.x + 1), rng.randf_range(-2.5, map.grid_size.y + 1)), size)
		# A catedral fica no fim do caminho, à direita.
		if rect.end.x > map.grid_size.x - 1 and absf(rect.get_center().y - map.path_points[-1].y) < 5.0:
			continue
		if free.call(rect) and not houses.any(func(other: Rect2) -> bool: return other.grow(0.5).intersects(rect)):
			houses.append(rect)
			_build_house(rect, rng)
	_build_gate(map.path_points[0])
	_build_cathedral(map.path_points[-1])


func _build_house(rect: Rect2, rng: RandomNumberGenerator) -> void:
	var center := rect.get_center()
	var height := rng.randf_range(0.8, 1.3)
	Look.add(self, Look.box(Vector3(rect.size.x, height, rect.size.y)), Color("4a4248").darkened(rng.randf() * 0.25), Vector3(center.x, height / 2, center.y))
	var roof := PrismMesh.new()
	roof.size = Vector3(rect.size.y + 0.3, 0.9, rect.size.x + 0.3)
	var node := Look.add(self, roof, Color("2c2a38").lightened(rng.randf() * 0.08), Vector3(center.x, height + 0.45, center.y))
	node.rotation.y = PI / 2
	if rng.randf() < 0.45:
		Look.add(self, Look.box(Vector3(0.35, 0.4, 0.05)), Color("f0b04a"), Vector3(center.x + rng.randf_range(-0.5, 0.5), height * 0.5, rect.end.y + 0.02), true)


func _build_gate(start: Vector2) -> void:
	for side in [-1.0, 1.0]:
		Look.add(self, Look.cylinder(0.8, 0.7, 2.8), Color("55505a"), Vector3(start.x - 0.6, 1.4, start.y + side * 1.9))
		Look.add(self, Look.cylinder(0.95, 0.0, 1.0), Color("2c2a38"), Vector3(start.x - 0.6, 3.3, start.y + side * 1.9))
	Look.add(self, Look.box(Vector3(0.6, 0.5, 3.0)), Color("55505a"), Vector3(start.x - 0.6, 2.4, start.y))


func _build_cathedral(end: Vector2) -> void:
	var stone := Color("7a7068")
	Look.add(self, Look.box(Vector3(4.0, 2.6, 3.4)), stone, Vector3(end.x + 2.6, 1.3, end.y))
	var roof := PrismMesh.new()
	roof.size = Vector3(3.8, 1.5, 4.3)
	Look.add(self, roof, Color("3a3446"), Vector3(end.x + 2.6, 3.3, end.y)).rotation.y = PI / 2
	for side in [-1.0, 1.0]:
		Look.add(self, Look.box(Vector3(1.1, 4.2, 1.1)), stone.lightened(0.08), Vector3(end.x + 0.8, 2.1, end.y + side * 1.8))
		Look.add(self, Look.cylinder(0.85, 0.0, 1.8), Color("3a3446"), Vector3(end.x + 0.8, 5.1, end.y + side * 1.8))
	Look.add(self, Look.box(Vector3(0.06, 1.4, 1.1)), Color("f0b04a"), Vector3(end.x + 0.58, 0.8, end.y), true)
