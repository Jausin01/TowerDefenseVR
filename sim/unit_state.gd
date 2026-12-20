class_name UnitState
extends RefCounted

var id: int
var def: UnitClassDef
## Canto superior esquerdo do footprint.
var cell: Vector2i
var courage: float
var panic_ticks := 0
var cooldown_ticks := 0
## Total pago, incluindo upgrades. Base do valor de venda.
var spent: int
## Colocado agora, entre duas ondas: vender devolve tudo, para errar o lugar não custar ouro.
var can_undo := false
## Nível comprado em cada caminho.
var upgrades := PackedInt32Array()


func _init(p_id: int, p_def: UnitClassDef, p_cell: Vector2i) -> void:
	id = p_id
	def = p_def
	cell = p_cell
	spent = p_def.cost
	courage = p_def.max_courage
	upgrades.resize(def.upgrade_paths.size())


func to_dict() -> Dictionary:
	return {id = id, def = def.resource_path, cell = cell, courage = courage, panic_ticks = panic_ticks,
		cooldown_ticks = cooldown_ticks, spent = spent, can_undo = can_undo, upgrades = upgrades}


static func from_dict(data: Dictionary) -> UnitState:
	var unit := UnitState.new(data.id, load(data.def), data.cell)
	unit.courage = data.courage
	unit.panic_ticks = data.panic_ticks
	unit.cooldown_ticks = data.cooldown_ticks
	unit.spent = data.spent
	unit.can_undo = data.can_undo
	unit.upgrades = data.upgrades.duplicate()
	return unit


func rect() -> Rect2i:
	return Rect2i(cell, def.footprint)


func center() -> Vector2:
	return Vector2(cell) + Vector2(def.footprint) / 2.0


func is_panicking() -> bool:
	return panic_ticks > 0


func sell_value() -> int:
	if can_undo:
		return spent
	# A folga evita que 202.99999 vire 202.
	return floori(spent * def.sell_ratio + 0.0001)


## O próximo nível do caminho, ou null se está no máximo ou o caminho não existe.
func next_upgrade(path: int) -> UpgradeDef:
	if path < 0 or path >= upgrades.size() or upgrades[path] >= def.upgrade_paths[path].size():
		return null
	return def.upgrade_paths[path][upgrades[path]]


func stat_damage() -> float:
	return def.damage + _sum(&"damage_add")


func stat_range() -> float:
	return def.attack_range + _sum(&"range_add")


func stat_cooldown() -> float:
	var cooldown := def.cooldown
	for upgrade in _bought():
		cooldown *= upgrade.cooldown_mult
	return cooldown


func stat_splash() -> float:
	return def.splash_radius + _sum(&"splash_add")


func stat_damage_type() -> SimTypes.DamageType:
	var type := def.damage_type
	for upgrade in _bought():
		if upgrade.damage_type_override >= 0:
			type = upgrade.damage_type_override as SimTypes.DamageType
	return type


func stat_support_courage() -> float:
	return def.support_courage + _sum(&"support_courage_add")


func stat_support_radius() -> float:
	return def.support_radius + _sum(&"support_radius_add")


func stat_max_courage() -> float:
	return def.max_courage + _sum(&"max_courage_add")


func _bought() -> Array[UpgradeDef]:
	var result: Array[UpgradeDef] = []
	for path in upgrades.size():
		for level in upgrades[path]:
			result.append(def.upgrade_paths[path][level])
	return result


func _sum(property: StringName) -> float:
	var total := 0.0
	for upgrade in _bought():
		total += upgrade.get(property)
	return total
