class_name EnemyState
extends RefCounted

var id: int
var def: EnemyDef
var hp: float
## Distância percorrida no caminho, em casas.
var distance: float
var alive := true
## Levantado por um Necromante. Não deixa corpo ao morrer, o que evita um ciclo infinito.
var is_raised := false
## Ticks até levantar corpos de novo. Só para quem tem raise_interval.
var raise_ticks := 0


func _init(p_id: int, p_def: EnemyDef, p_distance: float) -> void:
	id = p_id
	def = p_def
	hp = p_def.max_hp
	distance = p_distance
	reset_raise_timer()


func position(path: SimPath) -> Vector2:
	return path.position_at(distance)


func reset_raise_timer() -> void:
	raise_ticks = roundi(def.raise_interval * SimTypes.TICK_RATE)
