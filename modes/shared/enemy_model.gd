class_name EnemyModel
extends Node3D
## Um inimigo com modelo 3D. Toda forma precisa de: anda e morre. Quem se transforma: vira na forma antiga, surge na nova.
## A passada segue o chão percorrido, então o pé não escorrega e a pausa e a velocidade do jogo valem sozinhas.

const BLEND := 0.12
const SINK_SECONDS := 0.8

## Forma que está na tela. Troca no meio da transformação, antes da simulação trocar.
var shape: EnemyDef
## 0 congela, 2 toca no dobro da velocidade. Só para a queda: o resto segue a simulação.
var time_scale := 1.0

var _body: Node3D
var _player: AnimationPlayer
var _distance := 0.0
var _change := 0.0
var _dying := false
var _sunk := 0.0


func _init(def: EnemyDef) -> void:
	become(def)


func _process(delta: float) -> void:
	advance(delta)


func become(def: EnemyDef) -> void:
	shape = def
	if _body != null:
		_body.queue_free()
	_body = def.model.instantiate()
	_body.scale = Vector3.ONE * HeroModel.SCALE * def.size
	add_child(_body)
	for mesh: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = HeroModel.painted(def.model, mesh)
	_player = _body.find_children("*", "AnimationPlayer", true, false)[0]
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_player.get_animation(&"anda").loop_mode = Animation.LOOP_LINEAR
	_player.play(&"anda")
	_player.advance(0.0)


## `lag` é quanto falta, em segundos, para alcançar o tick. Retorna true no momento em que troca de corpo.
func follow(enemy: EnemyState, distance: float, lag: float) -> bool:
	var changed := false
	if enemy.is_transforming():
		var elapsed := maxf(0.0, enemy.def.transform_seconds - enemy.transform_ticks / float(SimTypes.TICK_RATE) - lag)
		if shape == enemy.def:
			_play(&"vira")
			var half := length(&"vira")
			if elapsed >= half:
				become(enemy.def.transforms_into)
				_player.play(&"surge")
				_change = half
				changed = true
		_player.advance(maxf(0.0, elapsed - _change))
		_change = maxf(_change, elapsed)
	else:
		if shape != enemy.def:
			become(enemy.def)
			changed = true
		_change = 0.0
		_play(&"anda")
		_player.advance(maxf(0.0, distance - _distance) / shape.stride * length(&"anda"))
	_distance = distance
	return changed


func die() -> void:
	_dying = true
	_play(&"morre")


## Só a queda depende do relógio: o inimigo já saiu da simulação.
func advance(delta: float) -> void:
	delta *= time_scale
	if not _dying or delta <= 0.0:
		return
	var left := length(&"morre") - time() if current() == &"morre" else 0.0
	_player.advance(delta)
	if delta >= left and shape.splits_into != null:
		# Desfez-se em outros: não há corpo para afundar.
		queue_free()
		return
	_sunk += maxf(0.0, delta - left)
	_body.position.y = -_sunk / SINK_SECONDS
	if _sunk >= SINK_SECONDS:
		queue_free()


## Topo da cabeça, já em escala.
func height() -> float:
	return HeroModel.HEIGHT * shape.size


func is_dying() -> bool:
	return _dying


func current() -> StringName:
	return _player.current_animation


func time() -> float:
	return _player.current_animation_position


func length(animation: StringName) -> float:
	return _player.get_animation(animation).length


func _play(animation: StringName) -> void:
	if current() != animation:
		_player.play(animation, BLEND)
