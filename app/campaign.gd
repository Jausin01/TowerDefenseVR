class_name Campaign
## As cidades, na ordem em que abrem.

const MISSIONS: Array[MissionDef] = [
	preload("res://data/missions/vila.tres"),
	preload("res://data/missions/porto.tres"),
	preload("res://data/missions/ponte.tres"),
	preload("res://data/missions/mosteiro.tres"),
	preload("res://data/missions/minas.tres"),
	preload("res://data/missions/catedral.tres"),
]


static func index_of(map: MapDef) -> int:
	for i in MISSIONS.size():
		if MISSIONS[i].map == map:
			return i
	return -1


## A primeira está sempre aberta; as outras abrem ao vencer a anterior.
static func is_open(index: int, progress: Progress) -> bool:
	if index < 0 or index >= MISSIONS.size() or MISSIONS[index].map == null:
		return false
	return index == 0 or progress.is_won(MISSIONS[index - 1].id)


## A cidade seguinte, se já pode ser jogada, ou -1.
static func next_open(index: int, progress: Progress) -> int:
	return index + 1 if index >= 0 and is_open(index + 1, progress) else -1


## Onde o jogador está na campanha: a última cidade aberta.
static func frontier(progress: Progress) -> int:
	var result := 0
	while next_open(result, progress) != -1:
		result += 1
	return result
