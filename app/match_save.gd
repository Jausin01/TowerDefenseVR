class_name MatchSave
## Guarda a partida em arquivo, para sobreviver à troca de modo.

const PATH := "user://match.save"
## Início do arquivo, para reconhecer o que é nosso antes de decodificar.
const SIGNATURE := "TDVR"


static func save(sim: Simulation, path := PATH) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	# Binário, e não texto: o texto arredonda os números e a partida terminaria diferente.
	return file != null and file.store_buffer(SIGNATURE.to_ascii_buffer() + var_to_bytes(sim.to_dict()))


## A partida guardada, ou null se não há ou não serve.
static func load_match(path := PATH) -> Simulation:
	if not FileAccess.file_exists(path):
		return null
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.slice(0, SIGNATURE.length()) != SIGNATURE.to_ascii_buffer():
		return null
	var data: Variant = bytes_to_var(bytes.slice(SIGNATURE.length()))
	return Simulation.from_dict(data) if data is Dictionary else null


static func delete(path := PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
