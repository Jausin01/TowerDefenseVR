class_name MissionDef
extends Resource
## Uma cidade no mapa de missões.

@export var id: StringName
## Chaves de texto.
@export var title: String
@export var story: String
## Sem mapa, a cidade aparece trancada, como "em breve".
@export var map: MapDef
@export var art: Texture2D
## Posição no desenho do condado, em pixels da imagem.
@export var spot: Vector2


func enemies() -> Array[EnemyDef]:
	var result: Array[EnemyDef] = []
	if map != null:
		for wave in map.waves:
			for group in wave.groups:
				if group.enemy not in result:
					result.append(group.enemy)
	return result
