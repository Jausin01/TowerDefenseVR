class_name SimRunner
extends Node
## Converte o tempo dos quadros em ticks fixos da simulação.

## Emitido depois de cada tick. Leia sim.events aqui: eles só duram um tick.
signal ticked

## Evita uma avalanche de ticks quando o app volta de uma pausa. O excesso é descartado.
const MAX_TICKS_PER_FRAME := 8
## Folga para o erro de ponto flutuante ao somar deltas.
const EPSILON := 0.000001

var sim: Simulation
var speed := 1
var paused := false

## Ticks pendentes, em fração.
var _pending := 0.0


func _process(delta: float) -> void:
	advance(delta)


## Executa os ticks inteiros acumulados e retorna quantos foram.
func advance(delta: float) -> int:
	if sim == null or paused:
		return 0
	_pending += delta * speed * SimTypes.TICK_RATE
	var ticks := floori(_pending + EPSILON)
	_pending = maxf(0.0, _pending - ticks)
	if ticks > MAX_TICKS_PER_FRAME:
		ticks = MAX_TICKS_PER_FRAME
		_pending = 0.0
	for i in ticks:
		sim.step()
		ticked.emit()
	return ticks


## Fração do próximo tick já decorrida, para interpolar posições.
func alpha() -> float:
	return clampf(_pending, 0.0, 1.0)
