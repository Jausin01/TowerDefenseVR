class_name CorpseState
extends RefCounted

var id: int
var pos: Vector2
## Posição no caminho, para quem for levantado continuar daqui.
var distance: float
var ticks_left: int
var source: EnemyDef


func _init(p_id: int, p_pos: Vector2, p_distance: float, p_ticks: int, p_source: EnemyDef) -> void:
	id = p_id
	pos = p_pos
	distance = p_distance
	ticks_left = p_ticks
	source = p_source


func to_dict() -> Dictionary:
	return {id = id, pos = pos, distance = distance, ticks_left = ticks_left, source = source.resource_path}


static func from_dict(data: Dictionary) -> CorpseState:
	return CorpseState.new(data.id, data.pos, data.distance, data.ticks_left, load(data.source))
