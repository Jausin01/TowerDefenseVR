extends GutTest
## O desenho do balanceamento da Cidade 1: cada inimigo pede uma resposta diferente.
## Ao mudar números em data/, estes testes dizem se o desenho continua valendo.

const CARELESS_SEEDS := 8

var map: MapDef = load("res://data/maps/city01.tres")


func _play(plan_name: String, opening: String, cycle: String, careless := false, rng_seed := 1) -> Bot:
	var bot := Bot.new(map, opening, cycle, careless, rng_seed).play()
	gut.p("%s: %s" % [plan_name, bot.summary()])
	return bot


func test_one_class_alone_loses() -> void:
	assert_false(_play("só Padres, sem melhoria", "P P", "P").won())
	# Com tudo na melhoria sagrada e lugares perfeitos, passa raspando.
	assert_lt(_play("Padres sagrados", "P P P P1 P1 P1", "P P1 P0 P1").sim.lives, 5)
	assert_false(_play("só Incendiárias", "F F", "F F1 F0").won())


func test_horde_needs_fire() -> void:
	assert_false(_play("sem Incendiária", "P P P P1 P1", "P B P1 P0 P1 B0 B1 P").won())


func test_terror_costs_lives_without_a_bishop() -> void:
	var bot := _play("sem Bispo", "P P F P1", "P F1 P1 F P0 F0 P1")
	assert_lt(bot.sim.lives, 20)


func test_full_team_wins_comfortably() -> void:
	var bot := _play("time completo", "P P F P1 P1", "B P P1 F1 P0 F P1 F0 B0 P B1")
	assert_true(bot.won())
	assert_gte(bot.sim.lives, 15)


func test_first_city_forgives_a_careless_full_team() -> void:
	for i in CARELESS_SEEDS:
		var bot := _play("descuidado %d" % i, "P P F", "P1 B P F1 P0 P F", true, i + 1)
		assert_true(bot.won())
		assert_gte(bot.lives_by_wave[5], 15, "as primeiras 6 ondas são para aprender")


## Imita quem ainda não descobriu o dano sagrado quando os demônios chegam (onda 3).
## Deve sentir a pancada e mesmo assim poder vencer.
func test_first_city_forgives_someone_still_learning() -> void:
	for plan in [["P P F F", "P F P1 P B P1 F1"], ["P F P F P", "P1 B F P P1 F1 P0"], ["P P P F", "P P0 P1 F B P1 F1"]]:
		for i in 4:
			var bot := _play("aprendiz %s %d" % [plan[0], i], plan[0], plan[1], true, i + 1)
			assert_true(bot.won())
			assert_lt(bot.lives_by_wave[3], 20, "o demônio precisa ensinar algo")
