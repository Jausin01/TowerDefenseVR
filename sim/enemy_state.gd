class_name EnemyState
extends RefCounted

var id: int
var def: EnemyDef
var hp: float
## Distância percorrida no caminho, em casas.
var distance: float
var alive := true
var is_raised := false


func _init(p_id: int, p_def: EnemyDef, p_distance: float) -> void:
	id = p_id
	def = p_def
	hp = p_def.max_hp
	distance = p_distance


func position(path: SimPath) -> Vector2:
	return path.position_at(distance)
