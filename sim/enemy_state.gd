class_name EnemyState
extends RefCounted

var id: int
var def: EnemyDef
var hp: float
## Já com o multiplicador da dificuldade.
var max_hp: float
## Distância percorrida no caminho, em casas.
var distance: float
var alive := true
## Levantado por um Necromante. Não deixa corpo ao morrer, o que evita um ciclo infinito.
var is_raised := false
## Ticks até levantar corpos de novo. Só para quem tem raise_interval.
var raise_ticks := 0
## Ticks até terminar de mudar de forma. 0 = não está se transformando.
var transform_ticks := 0


func _init(p_id: int, p_def: EnemyDef, p_distance: float, health := 1.0) -> void:
	id = p_id
	def = p_def
	max_hp = p_def.max_hp * health
	hp = max_hp
	distance = p_distance
	reset_raise_timer()


func position(path: SimPath) -> Vector2:
	return path.position_at(distance)


func is_transforming() -> bool:
	return transform_ticks > 0


## Casas por segundo agora: parado enquanto se transforma.
func speed() -> float:
	return 0.0 if is_transforming() else def.speed


func reset_raise_timer() -> void:
	raise_ticks = roundi(def.raise_interval * SimTypes.TICK_RATE)


func to_dict() -> Dictionary:
	return {id = id, def = def.resource_path, hp = hp, max_hp = max_hp, distance = distance, is_raised = is_raised, raise_ticks = raise_ticks,
		transform_ticks = transform_ticks}


static func from_dict(data: Dictionary) -> EnemyState:
	var enemy := EnemyState.new(data.id, load(data.def), data.distance)
	enemy.hp = data.hp
	enemy.max_hp = data.max_hp
	enemy.is_raised = data.is_raised
	enemy.raise_ticks = data.raise_ticks
	# Ausente nas partidas guardadas antes de existir o lobisomem.
	enemy.transform_ticks = data.get("transform_ticks", 0)
	return enemy
