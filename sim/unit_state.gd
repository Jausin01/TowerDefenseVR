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


func _init(p_id: int, p_def: UnitClassDef, p_cell: Vector2i) -> void:
	id = p_id
	def = p_def
	cell = p_cell
	spent = p_def.cost
	courage = p_def.max_courage


func rect() -> Rect2i:
	return Rect2i(cell, def.footprint)


func center() -> Vector2:
	return Vector2(cell) + Vector2(def.footprint) / 2.0


func sell_value() -> int:
	return floori(spent * def.sell_ratio)
