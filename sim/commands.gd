class_name Commands
## Tudo que o jogador pode fazer. Executados por Simulation.apply().


class Command:
	extends RefCounted


class PlaceUnit:
	extends Command
	var class_def: UnitClassDef
	var cell: Vector2i

	func _init(p_class_def: UnitClassDef, p_cell: Vector2i) -> void:
		class_def = p_class_def
		cell = p_cell


class SellUnit:
	extends Command
	var unit_id: int

	func _init(p_unit_id: int) -> void:
		unit_id = p_unit_id


class BuyUpgrade:
	extends Command
	var unit_id: int
	var path: int

	func _init(p_unit_id: int, p_path: int) -> void:
		unit_id = p_unit_id
		path = p_path


class StartWave:
	extends Command


class CommandResult:
	extends RefCounted
	var ok: bool
	## Vazio se ok. Senão: no_money, outside_area, overlap, too_close, no_unit, maxed, wave_running, no_wave, game_over.
	var reason: StringName

	func _init(p_reason := &"") -> void:
		reason = p_reason
		ok = reason == &""
