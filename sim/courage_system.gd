class_name CourageSystem
## Terror dos inimigos, apoio dos aliados e pânico.

const COURAGE_AFTER_PANIC := 0.5


static func step(units: Array[UnitState], enemies: Array[EnemyState], path: SimPath, events: Array[Dictionary]) -> void:
	# Quem apoia é decidido antes, para o resultado não depender da ordem das unidades.
	var supporters := units.filter(func(unit: UnitState) -> bool:
		return not unit.is_panicking() and unit.stat_support_courage() > 0.0)
	for unit in units:
		if unit.is_panicking():
			unit.panic_ticks -= 1
			if not unit.is_panicking():
				unit.courage = unit.stat_max_courage() * COURAGE_AFTER_PANIC
			continue
		var drain := _drain_at(unit.center(), enemies, path)
		var change := _support_for(unit, supporters) - drain
		if drain <= 0.0:
			change += unit.def.courage_regen
		unit.courage = clampf(unit.courage + change / SimTypes.TICK_RATE, 0.0, unit.stat_max_courage())
		if unit.courage <= 0.0:
			unit.panic_ticks = roundi(unit.def.panic_duration * SimTypes.TICK_RATE)
			events.append({kind = &"panic", unit_id = unit.id})


static func _drain_at(center: Vector2, enemies: Array[EnemyState], path: SimPath) -> float:
	var drain := 0.0
	for enemy in enemies:
		if enemy.def.terror_drain > 0.0 and center.distance_to(enemy.position(path)) <= enemy.def.terror_radius:
			drain += enemy.def.terror_drain
	return drain


static func _support_for(unit: UnitState, supporters: Array[UnitState]) -> float:
	var support := 0.0
	for other in supporters:
		if other != unit and other.center().distance_to(unit.center()) <= other.stat_support_radius():
			support += other.stat_support_courage()
	return support
