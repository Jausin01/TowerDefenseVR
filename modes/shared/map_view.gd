class_name MapView
extends Node3D
## Parte fixa do cenário: chão, caminho, áreas de construção e a cidade em volta.

const PATH_WIDTH := 2.0
const CITY_SHADER := preload("res://modes/shared/scenery.gdshader")
const GROUND_SHADER := preload("res://modes/shared/ground.gdshader")
const OUTLINE_SHADER := preload("res://modes/shared/outline.gdshader")
const PAINT := preload("res://assets/scenery/atlas.png")
const EARTH := preload("res://assets/scenery/chao_terra.png")
const ROAD := preload("res://assets/scenery/chao_rua.png")
const SLAB := preload("res://assets/scenery/chao_laje.png")
## Pontos do mapa de distâncias por casa.
const FIELD_DETAIL := 2
const TORCH_REACH := 2.6

var _grid_lines: MeshInstance3D


## Com on_table, o chão é uma base do tamanho da maquete em vez de ir até o horizonte.
func setup(map: MapDef, on_table := false) -> void:
	var pieces := Scenery.plan(map)
	var area := TableBoard.AREA
	if on_table:
		var center := area.get_center()
		Look.add(self, Look.box(Vector3(area.size.x + 0.8, 0.7, area.size.y + 0.8)), Color("4a3826"), Vector3(center.x, -0.37, center.y))
	else:
		area = Rect2(Vector2.ZERO, map.grid_size).grow(30)
	_build_ground(map, pieces, area)
	if not on_table:
		pieces.append_array(Scenery.outskirts(map))
	_build_city(pieces)
	_grid_lines = _build_grid_lines(map.build_areas)
	show_grid(false)


## A grade só aparece enquanto o jogador escolhe onde colocar, para não poluir.
func show_grid(shown: bool) -> void:
	_grid_lines.visible = shown


func _build_city(pieces: Array[Scenery.Piece]) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = CITY_SHADER
	paint.set_shader_parameter(&"paint", PAINT)
	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE_SHADER
	outline.set_shader_parameter(&"width", 0.03)
	paint.next_pass = outline
	var node := MeshInstance3D.new()
	node.mesh = Scenery.build(pieces)
	node.material_override = paint
	add_child(node)


func _build_ground(map: MapDef, pieces: Array[Scenery.Piece], area: Rect2) -> void:
	var plane := PlaneMesh.new()
	plane.size = area.size
	plane.center_offset = Vector3(area.get_center().x, 0, area.get_center().y)
	var material := ShaderMaterial.new()
	material.shader = GROUND_SHADER
	material.set_shader_parameter(&"earth", EARTH)
	material.set_shader_parameter(&"road", ROAD)
	material.set_shader_parameter(&"slab", SLAB)
	var rect := TableBoard.AREA.grow(4)
	material.set_shader_parameter(&"field", ImageTexture.create_from_image(_field(map, pieces, rect)))
	material.set_shader_parameter(&"field_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Distância de cada ponto até a rua e até as lajes, e a luz das tochas. O shader do chão desenha a partir disso.
func _field(map: MapDef, pieces: Array[Scenery.Piece], rect: Rect2) -> Image:
	var points := map.path_points.duplicate()
	points[0].x = rect.position.x # a rua continua para fora do portão
	var size := Vector2i(rect.size) * FIELD_DETAIL
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBAH)
	for y in size.y:
		for x in size.x:
			var at := rect.position + (Vector2(x, y) + Vector2(0.5, 0.5)) / FIELD_DETAIL
			var street := INF
			for i in range(1, points.size()):
				street = minf(street, at.distance_to(Geometry2D.get_closest_point_to_segment(at, points[i - 1], points[i])))
			var build := INF
			for area in map.build_areas:
				var off := (at - Vector2(area.position) - Vector2(area.size) / 2.0).abs() - Vector2(area.size) / 2.0
				build = minf(build, off.max(Vector2.ZERO).length() + minf(maxf(off.x, off.y), 0.0))
			image.set_pixel(x, y, Color(street - PATH_WIDTH / 2.0, build, 0.0))
	for piece in pieces:
		match piece.name:
			&"tocha":
				_add_light(image, rect, Vector2(piece.at.origin.x, piece.at.origin.z), TORCH_REACH)
			&"catedral":
				_add_light(image, rect, Vector2(piece.at.origin.x - 0.4, piece.at.origin.z), 4.0)
	return image


func _add_light(image: Image, rect: Rect2, at: Vector2, reach: float) -> void:
	var from := Vector2i((at - rect.position - Vector2.ONE * reach) * FIELD_DETAIL).max(Vector2i.ZERO)
	var to := Vector2i((at - rect.position + Vector2.ONE * reach) * FIELD_DETAIL).min(image.get_size() - Vector2i.ONE)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var point := rect.position + (Vector2(x, y) + Vector2(0.5, 0.5)) / FIELD_DETAIL
			var color := image.get_pixel(x, y)
			color.b += pow(maxf(0.0, 1.0 - point.distance_to(at) / reach), 1.5)
			image.set_pixel(x, y, color)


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
