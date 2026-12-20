class_name WaveRunner
extends RefCounted
## Decide quais inimigos entram em cada tick de uma onda.

var _wave: WaveDef
var _tick := 0
var _spawned := PackedInt32Array()


func _init(wave: WaveDef) -> void:
	_wave = wave
	_spawned.resize(wave.groups.size())


func to_dict() -> Dictionary:
	return {tick = _tick, spawned = _spawned}


static func from_dict(data: Dictionary, wave: WaveDef) -> WaveRunner:
	var runner := WaveRunner.new(wave)
	runner._tick = data.tick
	runner._spawned = data.spawned.duplicate()
	return runner


func step() -> Array[EnemyDef]:
	var spawns: Array[EnemyDef] = []
	for i in _wave.groups.size():
		var group := _wave.groups[i]
		while _spawned[i] < group.count and _tick >= _spawn_tick(group, _spawned[i]):
			spawns.append(group.enemy)
			_spawned[i] += 1
	_tick += 1
	return spawns


func is_finished() -> bool:
	for i in _wave.groups.size():
		if _spawned[i] < _wave.groups[i].count:
			return false
	return true


func _spawn_tick(group: Dictionary, index: int) -> int:
	return roundi((group.delay + group.interval * index) * SimTypes.TICK_RATE)
