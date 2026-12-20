class_name Texts
## Textos para o jogador montados a partir dos dados.

const REFUSALS: Dictionary[StringName, String] = {
	&"no_money": "Dinheiro insuficiente",
	&"outside_area": "Só dá para construir nas áreas marcadas",
	&"overlap": "Já existe um herói aqui",
	&"too_close": "Perto demais de outro herói",
	&"maxed": "Este caminho já está no máximo",
	&"wave_running": "A onda já começou",
}
const DAMAGE_TYPES: Dictionary[SimTypes.DamageType, String] = {
	SimTypes.DamageType.PHYSICAL: "físico",
	SimTypes.DamageType.HOLY: "sagrado",
	SimTypes.DamageType.FIRE: "fogo",
}
const ROLES: Dictionary[StringName, String] = {
	&"priest": "Alvo único, longe",
	&"bishop": "Dá coragem aos aliados",
	&"pyro": "Área, queima corpos",
}


static func number(value: float) -> String:
	return String.num(value, 1).trim_suffix(".0").replace(".", ",")


static func describe_upgrade(upgrade: UpgradeDef) -> String:
	var parts := PackedStringArray()
	if upgrade.damage_add != 0.0:
		parts.append("+%s dano" % number(upgrade.damage_add))
	if upgrade.range_add != 0.0:
		parts.append("+%s alcance" % number(upgrade.range_add))
	if upgrade.splash_add != 0.0:
		parts.append("+%s área" % number(upgrade.splash_add))
	if upgrade.cooldown_mult != 1.0:
		parts.append("ataca %d%% mais rápido" % roundi((1.0 / upgrade.cooldown_mult - 1.0) * 100.0))
	if upgrade.damage_type_override >= 0:
		parts.append("dano %s" % DAMAGE_TYPES[upgrade.damage_type_override])
	if upgrade.support_courage_add != 0.0:
		parts.append("+%s coragem/s" % number(upgrade.support_courage_add))
	if upgrade.support_radius_add != 0.0:
		parts.append("+%s raio do sino" % number(upgrade.support_radius_add))
	if upgrade.max_courage_add != 0.0:
		parts.append("+%s coragem máxima" % number(upgrade.max_courage_add))
	return ", ".join(parts)


static func describe_unit(unit: UnitState) -> String:
	if unit.stat_damage() <= 0.0:
		return "%s coragem/s · raio %s" % [number(unit.stat_support_courage()), number(unit.stat_support_radius())]
	return "%s dano %s · alcance %s" % [
		number(unit.stat_damage()), DAMAGE_TYPES[unit.stat_damage_type()], number(unit.stat_range())]


static func describe_wave(wave: WaveDef) -> String:
	var counts := {}
	for group in wave.groups:
		counts[group.enemy.display_name] = counts.get(group.enemy.display_name, 0) + group.count
	var lines := PackedStringArray()
	for enemy_name in counts:
		lines.append("%d× %s" % [counts[enemy_name], enemy_name])
	return "\n".join(lines)
