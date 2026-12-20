class_name Placement
## Onde um herói cairia e se pode. Igual em todos os modos.


## Casa do canto do footprint centrado em um ponto do mapa.
static func cell_at(point: Vector2, def: UnitClassDef) -> Vector2i:
	return Vector2i((point - Vector2(def.footprint) / 2.0).round())


## Motivo da recusa, ou &"" se pode.
static func refusal(sim: Simulation, def: UnitClassDef, cell: Vector2i) -> StringName:
	if sim.money < def.cost:
		return &"no_money"
	return sim.grid.can_place(cell, def.footprint, sim.units)


static func unit_at(sim: Simulation, cell: Vector2i) -> UnitState:
	for unit in sim.units:
		if unit.rect().has_point(cell):
			return unit
	return null
