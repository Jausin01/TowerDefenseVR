extends GutTest


func before_each() -> void:
	TranslationServer.set_locale("pt_BR")


func test_upgrade_description_lists_only_changes() -> void:
	var upgrade := UpgradeDef.new()
	upgrade.damage_add = 5.0
	upgrade.range_add = 0.5
	assert_eq(Texts.describe_upgrade(upgrade), "+5 dano, +0,5 alcance")


func test_upgrade_description_of_type_and_speed() -> void:
	var upgrade := UpgradeDef.new()
	upgrade.damage_type_override = SimTypes.DamageType.HOLY
	upgrade.cooldown_mult = 0.7
	assert_eq(Texts.describe_upgrade(upgrade), "ataca 43% mais rápido, dano sagrado")


func test_every_upgrade_in_the_game_has_a_description() -> void:
	for def in WindowMode.ROSTER:
		for path in def.upgrade_paths:
			for upgrade in path:
				assert_ne(Texts.describe_upgrade(upgrade), "", upgrade.display_name)


func test_every_refusal_has_a_message() -> void:
	for reason in [&"no_money", &"outside_area", &"overlap", &"too_close", &"maxed", &"wave_running"]:
		assert_true(Texts.REFUSALS.has(reason), reason)


func test_wave_summary_merges_groups() -> void:
	var ghoul := EnemyDef.new()
	ghoul.display_name = "Carniçal"
	var demon := EnemyDef.new()
	demon.display_name = "Demônio"
	var wave := WaveDef.new()
	wave.groups = [{enemy = ghoul, count = 8}, {enemy = demon, count = 1}, {enemy = ghoul, count = 2}]
	assert_eq(Texts.describe_wave(wave), "10× Carniçal\n1× Demônio")


func test_wave_tells_how_to_answer_each_enemy() -> void:
	var demon := EnemyDef.new()
	demon.display_name = "Demônio"
	demon.resistances = {SimTypes.DamageType.PHYSICAL: 0.25, SimTypes.DamageType.HOLY: 2.0}
	var ghost := EnemyDef.new()
	ghost.display_name = "Aparição"
	ghost.terror_radius = 4.0
	var wave := WaveDef.new()
	wave.groups = [{enemy = demon, count = 1}, {enemy = ghost, count = 2}]
	assert_eq(Texts.describe_wave(wave), "1× Demônio\n   fraco a sagrado, resiste a físico\n2× Aparição\n   assusta heróis")


func test_wave_warns_about_the_other_form() -> void:
	assert_eq(Texts.describe_enemy(load("res://data/enemies/werewolf.tres")),
		"vira fera com metade da vida (assusta heróis, fraco a fogo, resiste a físico)")


func test_wave_warns_about_what_the_boss_leaves_behind() -> void:
	assert_eq(Texts.describe_enemy(load("res://data/enemies/vampire.tres")),
		"assusta heróis, fraco a sagrado, resiste a físico, deixa 5× Morcegos (fraco a fogo)")


func test_texts_follow_the_language() -> void:
	var upgrade := UpgradeDef.new()
	upgrade.damage_type_override = SimTypes.DamageType.FIRE
	upgrade.range_add = 0.5
	var demon: EnemyDef = load("res://data/enemies/armored_demon.tres")
	var expected := {
		"pt_BR": ["+0,5 alcance, dano de fogo", "fraco a sagrado, resiste a físico e fogo"],
		"en": ["+0.5 range, fire damage", "weak to holy, resists physical and fire"],
		"es": ["+0,5 alcance, daño de fuego", "teme lo sagrado, resiste lo físico y el fuego"],
		"fr": ["+0,5 portée, dégâts de feu", "craint le sacré, résiste aux coups et au feu"],
	}
	for locale in expected:
		TranslationServer.set_locale(locale)
		assert_eq([Texts.describe_upgrade(upgrade), Texts.describe_enemy(demon)], expected[locale])
	TranslationServer.set_locale("pt_BR")
