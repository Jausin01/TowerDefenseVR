class_name CorpseSystem
## Destruição, necromancia e decomposição dos corpos, nessa ordem.

const CLEANSING_TYPES: Array[SimTypes.DamageType] = [SimTypes.DamageType.FIRE, SimTypes.DamageType.HOLY]


static func destroy_by_impacts(corpses: Array[CorpseState], impacts: Array[Dictionary]) -> void:
	var cleansing := impacts.filter(func(impact: Dictionary) -> bool: return impact.type in CLEANSING_TYPES)
	for i in range(corpses.size() - 1, -1, -1):
		var corpse := corpses[i]
		if cleansing.any(func(impact: Dictionary) -> bool: return corpse.pos.distance_to(impact.pos) <= impact.radius):
			corpses.remove_at(i)


static func raise(sim: Simulation) -> void:
	# duplicate: os levantados entram em sim.enemies durante o laço.
	for enemy in sim.enemies.duplicate():
		if enemy.def.raise_interval <= 0.0:
			continue
		enemy.raise_ticks -= 1
		if enemy.raise_ticks > 0:
			continue
		enemy.reset_raise_timer()
		_raise_around(sim, enemy)


static func decay(corpses: Array[CorpseState]) -> void:
	for i in range(corpses.size() - 1, -1, -1):
		corpses[i].ticks_left -= 1
		if corpses[i].ticks_left <= 0:
			corpses.remove_at(i)


static func _raise_around(sim: Simulation, necromancer: EnemyState) -> void:
	var center := necromancer.position(sim.path)
	var remaining: Array[CorpseState] = []
	for corpse in sim.corpses:
		if center.distance_to(corpse.pos) > necromancer.def.raise_radius:
			remaining.append(corpse)
			continue
		var risen := sim.spawn_enemy(necromancer.def.raised_as, corpse.distance)
		risen.is_raised = true
		sim.events.append({kind = &"raise", pos = corpse.pos})
	sim.corpses = remaining
