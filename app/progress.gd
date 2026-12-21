class_name Progress
extends RefCounted
## Medalhas ganhas: uma por cidade e dificuldade. Grava a cada mudança.

const PATH := "user://progress.cfg"
const SECTION := "medals"

var _path: String
## Níveis vencidos em cada cidade.
var _medals: Dictionary[StringName, Array] = {}


func _init(path := PATH) -> void:
	_path = path
	var file := ConfigFile.new()
	# Arquivo que não abre ou não faz sentido conta como nenhum progresso.
	if not FileAccess.file_exists(path) or file.load(path) != OK or not file.has_section(SECTION):
		return
	for id in file.get_section_keys(SECTION):
		var levels: Variant = file.get_value(SECTION, id)
		if levels is Array:
			_medals[StringName(id)] = levels.filter(func(level: Variant) -> bool: return level is int and Difficulty.NAMES.has(level))


func has_medal(id: StringName, level: int) -> bool:
	return level in _medals.get(id, [])


func is_won(id: StringName) -> bool:
	return not _medals.get(id, []).is_empty()


## Retorna true se a medalha é nova.
func award(id: StringName, level: int) -> bool:
	if has_medal(id, level):
		return false
	_medals[id] = _medals.get(id, []) + [level]
	_save()
	return true


func reset() -> void:
	_medals.clear()
	_save()


func _save() -> void:
	var file := ConfigFile.new()
	for id in _medals:
		file.set_value(SECTION, id, _medals[id])
	file.save(_path)
