class_name Texts
## Textos para o jogador montados a partir dos dados, no idioma atual.
## As frases ficam em translations/texts.csv; aqui só há chaves.

const REFUSALS: Dictionary[StringName, String] = {
	&"no_money": "REFUSE_NO_MONEY",
	&"outside_area": "REFUSE_OUTSIDE",
	&"overlap": "REFUSE_OVERLAP",
	&"too_close": "REFUSE_TOO_CLOSE",
	&"maxed": "REFUSE_MAXED",
	&"wave_running": "REFUSE_WAVE_RUNNING",
}
const ROLES: Dictionary[StringName, String] = {
	&"priest": "ROLE_PRIEST",
	&"bishop": "ROLE_BISHOP",
	&"pyro": "ROLE_PYRO",
}
const DAMAGE: Dictionary[SimTypes.DamageType, String] = {
	SimTypes.DamageType.PHYSICAL: "DAMAGE_PHYSICAL",
	SimTypes.DamageType.HOLY: "DAMAGE_HOLY",
	SimTypes.DamageType.FIRE: "DAMAGE_FIRE",
}
const WEAK: Dictionary[SimTypes.DamageType, String] = {
	SimTypes.DamageType.PHYSICAL: "WEAK_PHYSICAL",
	SimTypes.DamageType.HOLY: "WEAK_HOLY",
	SimTypes.DamageType.FIRE: "WEAK_FIRE",
}
const RESIST: Dictionary[SimTypes.DamageType, String] = {
	SimTypes.DamageType.PHYSICAL: "RESIST_PHYSICAL",
	SimTypes.DamageType.HOLY: "RESIST_HOLY",
	SimTypes.DamageType.FIRE: "RESIST_FIRE",
}


static func t(key: String) -> String:
	return TranslationServer.translate(key)


static func number(value: float) -> String:
	var text := String.num(value, 1).trim_suffix(".0")
	return text if TranslationServer.get_locale().begins_with("en") else text.replace(".", ",")


static func refusal(reason: StringName) -> String:
	return t(REFUSALS[reason]) if REFUSALS.has(reason) else ""


static func describe_upgrade(upgrade: UpgradeDef) -> String:
	var parts := PackedStringArray()
	if upgrade.damage_add != 0.0:
		parts.append(t("STAT_DAMAGE") % number(upgrade.damage_add))
	if upgrade.range_add != 0.0:
		parts.append(t("STAT_RANGE") % number(upgrade.range_add))
	if upgrade.splash_add != 0.0:
		parts.append(t("STAT_SPLASH") % number(upgrade.splash_add))
	if upgrade.cooldown_mult != 1.0:
		parts.append(t("STAT_FASTER") % roundi((1.0 / upgrade.cooldown_mult - 1.0) * 100.0))
	if upgrade.damage_type_override >= 0:
		parts.append(t(DAMAGE[upgrade.damage_type_override]))
	if upgrade.support_courage_add != 0.0:
		parts.append(t("STAT_COURAGE_RATE") % number(upgrade.support_courage_add))
	if upgrade.support_radius_add != 0.0:
		parts.append(t("STAT_BELL_RADIUS") % number(upgrade.support_radius_add))
	if upgrade.max_courage_add != 0.0:
		parts.append(t("STAT_MAX_COURAGE") % number(upgrade.max_courage_add))
	return ", ".join(parts)


## Texto do botão de um caminho de melhoria.
static func upgrade_button(unit: UnitState, path: int) -> String:
	var upgrade := unit.next_upgrade(path)
	if upgrade == null:
		return "%s\n%s" % [t(unit.def.upgrade_paths[path][-1].display_name), t("UI_MAX_LEVEL")]
	return "%s · %d\n%s" % [t(upgrade.display_name), upgrade.cost, describe_upgrade(upgrade)]


static func describe_unit(unit: UnitState) -> String:
	if unit.stat_damage() <= 0.0:
		return t("DESC_SUPPORT") % [number(unit.stat_support_courage()), number(unit.stat_support_radius())]
	return t("DESC_ATTACKER") % [
		number(unit.stat_damage()), t(DAMAGE[unit.stat_damage_type()]), number(unit.stat_range())]


## Como describe_unit(), para um herói que ainda não foi colocado.
static func describe_class(def: UnitClassDef) -> String:
	return describe_unit(UnitState.new(0, def, Vector2i.ZERO))


static func describe_courage(unit: UnitState) -> String:
	if unit.is_panicking():
		return t("UI_PANIC")
	return t("UI_COURAGE") % [ceili(unit.courage), roundi(unit.stat_max_courage())]


static func describe_wave(wave: WaveDef) -> String:
	var lines := PackedStringArray()
	for entry in wave_entries(wave):
		lines.append(entry[0])
		if entry[1] != "":
			lines.append("   " + entry[1])
	return "\n".join(lines)


## Cada tipo de inimigo da onda: [quantidade e nome, dica].
static func wave_entries(wave: WaveDef) -> Array[PackedStringArray]:
	var counts: Dictionary[EnemyDef, int] = {}
	for group in wave.groups:
		counts[group.enemy] = counts.get(group.enemy, 0) + group.count
	var result: Array[PackedStringArray] = []
	for enemy in counts:
		result.append(PackedStringArray(["%d× %s" % [counts[enemy], t(enemy.display_name)], describe_enemy(enemy)]))
	return result


## O que o jogador precisa saber para responder a esse inimigo.
static func describe_enemy(enemy: EnemyDef) -> String:
	var weak := PackedStringArray()
	var strong := PackedStringArray()
	for type in DAMAGE:
		var multiplier: float = enemy.resistances.get(type, 1.0)
		if multiplier > 1.0:
			weak.append(t(WEAK[type]))
		elif multiplier < 1.0:
			strong.append(t(RESIST[type]))
	var parts := PackedStringArray()
	if enemy.terror_radius > 0.0:
		parts.append(t("HINT_TERROR"))
	if not weak.is_empty():
		parts.append(t("HINT_WEAK") % t("LIST_AND").join(weak))
	if not strong.is_empty():
		parts.append(t("HINT_RESIST") % t("LIST_AND").join(strong))
	if enemy.raise_interval > 0.0:
		parts.append(t("HINT_RAISE"))
	if enemy.transforms_into != null:
		parts.append(t("HINT_TRANSFORM") % describe_enemy(enemy.transforms_into))
	if enemy.splits_into != null:
		parts.append(t("HINT_SPLIT") % [enemy.split_count, t(enemy.splits_into.display_name), describe_enemy(enemy.splits_into)])
	return ", ".join(parts)


static func end_title(sim: Simulation) -> String:
	return t("END_VICTORY") if sim.state == SimTypes.GameState.VICTORY else t("END_DEFEAT")


static func end_text(sim: Simulation) -> String:
	if sim.state == SimTypes.GameState.VICTORY:
		return t("END_VICTORY_TEXT") % [sim.map.waves.size(), sim.lives]
	return t("END_DEFEAT_TEXT") % (sim.wave_index + 1)


static func start_button(sim: Simulation) -> String:
	if sim.state == SimTypes.GameState.BUILDING:
		return t("UI_START_WAVE") % (sim.wave_index + 1)
	return t("UI_WAVE_RUNNING")
