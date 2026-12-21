class_name MatchSave
## Guarda a partida em arquivo, para continuar depois ou sobreviver à troca de modo.

const PATH := "user://match.save"
## Início do arquivo, para reconhecer o que é nosso antes de decodificar.
const SIGNATURE := "TDVR"
## O que abrir quando o aplicativo começar. Sem destino, abre o menu.
const TO_MATCH := &"match"
const TO_MISSIONS := &"missions"


static func save(sim: Simulation, path := PATH, destination := &"") -> bool:
	return _write({target = destination, sim = sim.to_dict()}, path)


## Só o destino, sem partida.
static func save_target(destination: StringName, path := PATH) -> bool:
	return _write({target = destination}, path)


static func target(path := PATH) -> StringName:
	return StringName(str(_read(path).get("target", "")))


## A partida guardada, ou null se não há ou não serve.
static func load_match(path := PATH) -> Simulation:
	var data: Variant = _read(path).get("sim")
	return Simulation.from_dict(data) if data is Dictionary else null


static func delete(path := PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func _write(data: Dictionary, path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	# Binário, e não texto: o texto arredonda os números e a partida terminaria diferente.
	return file != null and file.store_buffer(SIGNATURE.to_ascii_buffer() + var_to_bytes(data))


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() <= SIGNATURE.length() or bytes.slice(0, SIGNATURE.length()) != SIGNATURE.to_ascii_buffer():
		return {}
	var data: Variant = bytes_to_var(bytes.slice(SIGNATURE.length()))
	return data if data is Dictionary else {}
