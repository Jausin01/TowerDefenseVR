extends GutTest
## A partida precisa sobreviver à troca de modo, que reinicia o aplicativo.

const MAP := preload("res://data/maps/city01.tres")
const PATH := "user://test_match.save"
const FORGET_AFTER := 30 * 60 * 20


func after_each() -> void:
	MatchSave.delete(PATH)


## Uma partida com tudo ao mesmo tempo: melhorias, pânico, corpos, inimigos e a onda pela metade.
func _messy_match() -> Simulation:
	var sim := Simulation.new(MAP, 7)
	sim.money = 5000
	sim.wave_index = 7
	for spot in [["priest", Vector2i(14, 6)], ["pyro", Vector2i(14, 9)], ["bishop", Vector2i(30, 14)], ["priest", Vector2i(17, 6)]]:
		sim.apply(Commands.PlaceUnit.new(load("res://data/units/%s.tres" % spot[0]), spot[1]))
	sim.apply(Commands.BuyUpgrade.new(sim.units[0].id, 1))
	sim.apply(Commands.BuyUpgrade.new(sim.units[3].id, 0))
	sim.apply(Commands.SellUnit.new(sim.units[1].id))
	sim.apply(Commands.StartWave.new())
	for i in 30 * 60:
		sim.step()
		var panicking := sim.units.any(func(unit: UnitState) -> bool: return unit.is_panicking())
		if panicking and not sim.corpses.is_empty() and not sim._wave.is_finished():
			var risen := sim.spawn_enemy(load("res://data/enemies/risen_ghoul.tres"), 20.0)
			risen.is_raised = true
			risen.hp = 7.3
			return sim
	fail_test("a partida de teste não ficou complicada o bastante")
	return sim


func test_resumed_match_ends_exactly_like_the_one_that_never_stopped() -> void:
	var original := _messy_match()
	assert_true(MatchSave.save(original, PATH))
	var resumed := MatchSave.load_match(PATH)
	assert_not_null(resumed)
	assert_eq(resumed.state_hash(), original.state_hash())
	var ticks := 0
	while not original.is_over() and original.state == SimTypes.GameState.WAVE_RUNNING and ticks < FORGET_AFTER:
		original.step()
		resumed.step()
		ticks += 1
		if resumed.state_hash() != original.state_hash():
			fail_test("divergiu %d ticks depois" % ticks)
			return
	assert_gt(ticks, 300, "a comparação precisa durar")
	assert_eq(resumed.units[0].sell_value(), original.units[0].sell_value())
	assert_eq(resumed.rng.randi(), original.rng.randi())


func test_new_ids_do_not_repeat_after_resuming() -> void:
	var original := _messy_match()
	MatchSave.save(original, PATH)
	var ghoul: EnemyDef = load("res://data/enemies/ghoul.tres")
	assert_eq(MatchSave.load_match(PATH).spawn_enemy(ghoul).id, original.spawn_enemy(ghoul).id)


func test_bad_files_start_over_instead_of_crashing() -> void:
	assert_null(MatchSave.load_match("user://nao_existe.save"))
	var data := _messy_match().to_dict()
	var wrong_version := data.duplicate(true)
	wrong_version.version = -1
	assert_null(Simulation.from_dict(wrong_version))
	var missing := data.duplicate(true)
	missing.erase("enemies")
	assert_null(Simulation.from_dict(missing))
	var foreign := data.duplicate(true)
	foreign.map = "res://app/main.tscn"
	assert_null(Simulation.from_dict(foreign))
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string("lixo")
	file.close()
	assert_null(MatchSave.load_match(PATH))
