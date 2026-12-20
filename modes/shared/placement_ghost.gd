class_name PlacementGhost
extends Node3D
## Prévia do lugar e do alcance, ao colocar ou selecionar um herói.

var _base: MeshInstance3D
var _range: MeshInstance3D
var _radius := 0.0


func _ready() -> void:
	_base = Look.add(self, Look.box(Vector3.ONE), Color(Look.GOOD, 0.55), Vector3.ZERO, true)
	_range = Look.add(self, Look.ring(1.0), Color(Look.BONE, 0.8), Vector3.ZERO, true)
	clear()


func clear() -> void:
	visible = false


func show_placement(def: UnitClassDef, cell: Vector2i, allowed: bool) -> void:
	var center := Vector2(cell) + Vector2(def.footprint) / 2.0
	_show(center, def.footprint, def.attack_range if def.damage > 0.0 else def.support_radius)
	_tint(Look.GOOD if allowed else Look.BLOOD, 0.55)


func show_selection(unit: UnitState) -> void:
	if unit == null:
		clear()
		return
	_show(unit.center(), unit.def.footprint, unit.stat_range() if unit.stat_damage() > 0.0 else unit.stat_support_radius())
	_tint(Look.BRASS, 0.5)


func _show(center: Vector2, footprint: Vector2i, radius: float) -> void:
	visible = true
	position = Vector3(center.x, 0.1, center.y)
	_base.scale = Vector3(footprint.x, 0.06, footprint.y)
	if not is_equal_approx(radius, _radius):
		_radius = radius
		_range.mesh = Look.ring(radius, 0.12)


func _tint(color: Color, alpha: float) -> void:
	(_base.material_override as StandardMaterial3D).albedo_color = Color(color, alpha)
	(_range.material_override as StandardMaterial3D).albedo_color = Color(color.lightened(0.3), 0.85)
