class_name Scenery
## Onde fica cada peça do cenário e a malha única da cidade. Só enfeite: a simulação não sabe disso.

const PIECES := preload("res://assets/scenery/pecas.glb")
const HOUSES: Array[StringName] = [&"casa_alta", &"casa_comprida", &"casa_torre", &"casa_canto"]
const WALL: Array[StringName] = [&"muro", &"torre", &"portao"]
## Meia largura da rua, com folga.
const PATH_CLEAR := 1.25
const AREA_CLEAR := 0.3
## Quanto do chão atrás uma peça esconde na câmera da janela, por unidade de altura.
const HIDDEN := 0.6
const TORCH_STEP := 7.0
const TORCH_SIDE := 1.45


class Piece:
	var name: StringName
	var at: Transform3D
	## Lugar que ocupa no chão.
	var rect: Rect2
	var height: float


static var _meshes: Dictionary[StringName, Mesh] = {}


static func mesh_of(name: StringName) -> Mesh:
	if _meshes.is_empty():
		var scene := PIECES.instantiate()
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[node.name] = node.mesh
		scene.free()
	return _meshes[name]


static func plan(map: MapDef) -> Array[Piece]:
	var rng := RandomNumberGenerator.new()
	rng.seed = map.scenery_seed # cada cidade tem sempre as mesmas casas
	var streets := _streets(map)
	var start := map.path_points[0]
	var end := map.path_points[-1]
	var pieces: Array[Piece] = []
	pieces.append(_piece(&"portao", Vector2(start.x - 1.5, start.y)))
	pieces.append(_piece(&"catedral", Vector2(end.x + 0.6, end.y)))
	if map.walled:
		_add_walls(pieces, map, start)
	_add_torches(pieces, map, streets)

	var inside := Rect2(Vector2(-1.0, -1.8), Vector2(map.grid_size) + Vector2(5.2, 3.6)) if map.walled \
		else Rect2(Vector2(-3.6, -3.4), Vector2(map.grid_size) + Vector2(9.0, 6.8))
	var scatter := func(names: Array[StringName], count: int, tries: int, gap: float, turns: Array[float]) -> void:
		var placed := 0
		for i in tries:
			if placed == count:
				return
			var at := Vector2(rng.randf_range(inside.position.x, inside.end.x), rng.randf_range(inside.position.y, inside.end.y))
			var piece := _piece(names[rng.randi() % names.size()], at, turns[rng.randi() % turns.size()] + rng.randf_range(-0.06, 0.06))
			if inside.encloses(piece.rect) and _is_free(piece, pieces, map, streets, gap):
				pieces.append(piece)
				placed += 1
	var quarter := PI / 2
	scatter.call(HOUSES, 60, 1500, 0.25, [0.0, 0.0, 0.0, quarter, -quarter] as Array[float])
	scatter.call([&"tumulos", &"cerca", &"tumulos"] as Array[StringName], 9, 300, 0.1, [0.0, 0.0, 0.3] as Array[float])
	scatter.call([&"carroca", &"poco"] as Array[StringName], 4, 200, 0.2, [0.0, 0.5, 2.6] as Array[float])
	scatter.call([&"arvore_a", &"arvore_b"] as Array[StringName], 14, 400, 0.0, [0.0, 1.0, 2.0, 3.0, 4.0, 5.0] as Array[float])
	scatter.call([&"barris"] as Array[StringName], 12, 300, 0.05, [0.0, 1.5, 3.0] as Array[float])
	return pieces


## Todas as peças em uma malha só: o Quest desenha a cidade de uma vez.
static func build(pieces: Array[Piece]) -> ArrayMesh:
	var tool := SurfaceTool.new()
	for piece in pieces:
		tool.append_from(mesh_of(piece.name), 0, piece.at)
	return tool.commit()


static func _piece(name: StringName, at: Vector2, turn := 0.0, stretch := 1.0) -> Piece:
	var piece := Piece.new()
	piece.name = name
	piece.at = Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(stretch, 1, 1)), Vector3(at.x, 0, at.y))
	var box := piece.at * mesh_of(name).get_aabb()
	piece.rect = Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	piece.height = box.end.y
	return piece


static func _is_free(piece: Piece, others: Array[Piece], map: MapDef, streets: Array[Rect2], gap: float) -> bool:
	for other in others:
		if other.rect.grow(gap).intersects(piece.rect):
			return false
	var hidden := piece.height * HIDDEN
	var covered := Rect2(piece.rect.position - Vector2(0, hidden), piece.rect.size + Vector2(0, hidden))
	for area in map.build_areas:
		if Rect2(area).grow(AREA_CLEAR).intersects(covered):
			return false
	for street in streets:
		if street.intersects(covered) or street.grow(PATH_CLEAR).intersects(piece.rect):
			return false
	return true


## Cada trecho do caminho como um retângulo fino.
static func _streets(map: MapDef) -> Array[Rect2]:
	var streets: Array[Rect2] = []
	for i in range(1, map.path_points.size()):
		streets.append(Rect2(map.path_points[i - 1], Vector2.ZERO).expand(map.path_points[i]).grow(0.05))
	return streets


## Mata de árvores secas além da base, só para a janela, que mostra o que há em volta.
static func outskirts(map: MapDef) -> Array[Piece]:
	var rng := RandomNumberGenerator.new()
	rng.seed = map.scenery_seed + 1
	var pieces: Array[Piece] = []
	var around := TableBoard.AREA.grow(22)
	for i in 400:
		var at := Vector2(rng.randf_range(around.position.x, around.end.x), rng.randf_range(-7.0, map.grid_size.y + 5.0))
		var piece := _piece([&"arvore_a", &"arvore_b", &"arvore_a", &"tumulos"][rng.randi() % 4], at, rng.randf() * TAU)
		var road := piece.rect.grow(PATH_CLEAR).intersects(Rect2(-60, map.path_points[0].y, 60, 0.1))
		if road or piece.rect.intersects(TableBoard.AREA) or pieces.any(func(other: Piece) -> bool: return other.rect.grow(0.4).intersects(piece.rect)):
			continue
		pieces.append(piece)
		if pieces.size() == 70:
			break
	return pieces


static func _add_walls(pieces: Array[Piece], map: MapDef, start: Vector2) -> void:
	var gate := pieces[0].rect
	var left := start.x - 1.5
	var right := map.grid_size.x + 4.9
	var top := -2.6
	var bottom := map.grid_size.y + 2.6
	var added: Array[Piece] = []
	var run := func(from: Vector2, to: Vector2) -> void:
		var count := maxi(1, roundi(from.distance_to(to) / 3.0))
		var turn := -(to - from).angle()
		for i in count:
			added.append(_piece(&"muro", from.lerp(to, (i + 0.5) / count), turn, from.distance_to(to) / count / 3.0))
			if i > 0 and i % 4 == 0:
				added.append(_piece(&"torre", from.lerp(to, float(i) / count)))
	run.call(Vector2(left, top), Vector2(right, top))
	run.call(Vector2(left, bottom), Vector2(right, bottom))
	run.call(Vector2(left, top), Vector2(left, gate.position.y + 0.3))
	run.call(Vector2(left, gate.end.y - 0.3), Vector2(left, bottom))
	var church := pieces[1].rect
	run.call(Vector2(right, top), Vector2(right, church.position.y + 0.1))
	run.call(Vector2(right, church.end.y - 0.1), Vector2(right, bottom))
	for corner in [Vector2(left, top), Vector2(right, top), Vector2(left, bottom), Vector2(right, bottom)]:
		added.append(_piece(&"torre", corner))
	pieces.append_array(added)


static func _add_torches(pieces: Array[Piece], map: MapDef, streets: Array[Rect2]) -> void:
	var path := SimPath.new(map.path_points)
	var side := 1.0
	var distance := 3.0
	while distance < path.length() - 1.0:
		var at := path.position_at(distance)
		var along := (path.position_at(distance + 0.1) - at).normalized()
		for attempt in 2:
			var torch := _piece(&"tocha", at + along.orthogonal() * TORCH_SIDE * side)
			side = -side
			var free := not map.build_areas.any(func(area: Rect2i) -> bool: return Rect2(area).grow(0.05).intersects(torch.rect))
			for other in pieces:
				free = free and not other.rect.intersects(torch.rect)
			for street in streets:
				free = free and not street.grow(1.0).intersects(torch.rect)
			if free:
				pieces.append(torch)
				break
		distance += TORCH_STEP
