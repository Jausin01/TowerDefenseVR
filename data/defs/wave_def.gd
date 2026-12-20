class_name WaveDef
extends Resource

## Grupos que correm em paralelo:
## {enemy: EnemyDef, count: int, interval: float (s), delay: float (s)}
@export var groups: Array[Dictionary] = []
## Dinheiro pago ao terminar a onda.
@export var bonus := 0
