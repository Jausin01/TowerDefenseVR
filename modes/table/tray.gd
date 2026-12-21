class_name Tray
extends Node3D
## A bandeja com um exemplar de cada herói, presa à borda mais próxima de quem joga.

const SPACING := 0.2
const PIECE_SCALE := TableBoard.CELL * 1.5
## Altura do meio da peça, por onde a mão pega.
const PIECE_MIDDLE := 0.035

var _roster: Array[UnitClassDef]
var _pieces: Array[Node3D] = []
var _labels: Array[Label3D] = []
## Escurece quem está caro demais. `transparency` não funciona no renderizador Mobile.
var _shade := Look.material(Color(0.12, 0.1, 0.12, 0.75), true)


func _init(roster: Array[UnitClassDef]) -> void:
	_roster = roster
	position = Vector3(0, 0, TableBoard.HALF_DEPTH + 0.075)
	Look.add(self, Look.box(Vector3(SPACING * roster.size(), 0.014, 0.12)), Color("4a3826"), Vector3(0, -0.012, 0))
	for i in roster.size():
		var piece := create_piece(roster[i])
		piece.position = Vector3((i - (roster.size() - 1) / 2.0) * SPACING, 0, -0.015)
		add_child(piece)
		_pieces.append(piece)
		var label := Label3D.new()
		label.font_size = 48
		label.pixel_size = 0.00028
		label.outline_size = 14
		label.position = piece.position + Vector3(0, 0.006, 0.052)
		label.rotation.x = deg_to_rad(-50)
		add_child(label)
		_labels.append(label)


static func create_piece(def: UnitClassDef) -> Node3D:
	var piece := Node3D.new()
	piece.scale = Vector3.ONE * PIECE_SCALE
	UnitView.build_body(piece, def)
	return piece


func def_at(index: int) -> UnitClassDef:
	return _roster[index]


func piece_position(index: int) -> Vector3:
	return _pieces[index].global_position + Vector3.UP * PIECE_MIDDLE * global_basis.get_scale().y


## A peça mais perto de um ponto, até max_distance, ou -1.
func nearest(point: Vector3, max_distance: float) -> int:
	var best := -1
	for i in _pieces.size():
		var distance := piece_position(i).distance_to(point)
		if distance <= max_distance:
			max_distance = distance
			best = i
	return best


func refresh(money: int, hovered: Array[int]) -> void:
	for i in _roster.size():
		var affordable := money >= _roster[i].cost
		_labels[i].text = "%s\n%d" % [Texts.t(_roster[i].display_name), _roster[i].cost]
		_labels[i].modulate = Look.BONE if affordable else Look.DIM
		_pieces[i].scale = Vector3.ONE * PIECE_SCALE * (1.15 if i in hovered and affordable else 1.0)
		for mesh: GeometryInstance3D in _pieces[i].find_children("*", "GeometryInstance3D", true, false):
			mesh.material_overlay = null if affordable else _shade
