class_name PlacementGrid
extends RefCounted
## Regras de onde uma unidade pode ficar.

var _map: MapDef


func _init(map: MapDef) -> void:
	_map = map


## Retorna &"" se pode colocar, ou o motivo da recusa.
func can_place(cell: Vector2i, footprint: Vector2i, units: Array[UnitState]) -> StringName:
	var rect := Rect2i(cell, footprint)
	if not _is_buildable(rect):
		return &"outside_area"
	for unit in units:
		if rect.intersects(unit.rect()):
			return &"overlap"
	for unit in units:
		if rect.grow(_map.min_spacing).intersects(unit.rect()):
			return &"too_close"
	return &""


func _is_buildable(rect: Rect2i) -> bool:
	if not Rect2i(Vector2i.ZERO, _map.grid_size).encloses(rect):
		return false
	# Casa a casa, para aceitar um footprint que cruza duas áreas vizinhas.
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			var cell := Vector2i(x, y)
			if not _map.build_areas.any(func(area: Rect2i) -> bool: return area.has_point(cell)):
				return false
	return true
