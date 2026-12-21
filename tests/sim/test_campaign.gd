extends GutTest
## Dificuldade, medalhas e as cidades da campanha.

const PATH := "user://test_progress.cfg"
const TEAM := ["P P F P1 P1", "B P P1 F1 P0 F P1 F0 B0 P B1"]


func before_each() -> void:
	MatchSave.delete(PATH)


func after_all() -> void:
	MatchSave.delete(PATH)


func _playable() -> Array[MissionDef]:
	return Campaign.MISSIONS.filter(func(mission: MissionDef) -> bool: return mission.map != null)


func test_difficulty_changes_lives_and_enemy_health() -> void:
	var map := Campaign.MISSIONS[0].map
	var demon: EnemyDef = load("res://data/enemies/armored_demon.tres")
	for item in [[Difficulty.Level.PENANCE, 20, 240.0], [Difficulty.Level.TRIAL, 15, 288.0], [Difficulty.Level.MARTYRDOM, 10, 312.0]]:
		var sim := Simulation.new(map, 1, item[0])
		assert_eq(sim.lives, item[1])
		assert_almost_eq(sim.spawn_enemy(demon).hp, item[2], 0.01)
		var back := Simulation.from_dict(sim.to_dict())
		assert_eq(back.difficulty, item[0])
		assert_almost_eq(back.enemies[0].max_hp, item[2], 0.01)
		assert_almost_eq(back.spawn_enemy(demon).hp, item[2], 0.01)


func test_medals_are_kept_and_given_once() -> void:
	var progress := Progress.new(PATH)
	assert_true(progress.award(&"vila", 1))
	assert_false(progress.award(&"vila", 1))
	var again := Progress.new(PATH)
	assert_true(again.has_medal(&"vila", 1))
	assert_false(again.has_medal(&"vila", 0))
	again.reset()
	assert_false(Progress.new(PATH).is_won(&"vila"))


func test_cities_open_one_after_the_other() -> void:
	var progress := Progress.new(PATH)
	var opened := func() -> Array: return range(Campaign.MISSIONS.size()).filter(func(i: int) -> bool: return Campaign.is_open(i, progress))
	assert_eq(opened.call(), [0])
	assert_eq(Campaign.frontier(progress), 0)
	progress.award(&"vila", 2)
	assert_eq(opened.call(), [0, 1])
	progress.award(&"porto", 0)
	progress.award(&"ponte", 0)
	assert_eq(opened.call(), [0, 1, 2], "as outras ainda não existem")
	assert_eq(Campaign.frontier(progress), 2)


func test_maps_are_well_formed() -> void:
	for mission in _playable():
		var map := mission.map
		assert_eq(map.waves.size(), 10, map.id)
		assert_eq(map.path_points[0].x, 0.0, "o portão fica à esquerda")
		assert_eq(map.path_points[-1].x, float(map.grid_size.x), "a catedral fica à direita")
		var path := SimPath.new(map.path_points)
		for area in map.build_areas:
			assert_true(Rect2i(Vector2i.ZERO, map.grid_size).encloses(area), "%s %s" % [map.id, area])
			for step in int(path.length() * 4.0):
				if Rect2(area).grow(0.99).has_point(path.position_at(step * 0.25)):
					fail_test("%s: área %s em cima do caminho" % [map.id, area])
					break


func test_werewolf_only_shows_up_late_in_the_third_city() -> void:
	for mission in _playable():
		var counts := mission.map.waves.map(func(wave: WaveDef) -> int:
			var total := 0
			for group in wave.groups:
				if group.enemy.id == &"werewolf":
					total += group.count
			return total)
		assert_eq(counts, [0, 0, 0, 0, 0, 1, 1, 2, 3, 2] if mission.id == &"ponte" else [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], mission.id)


func test_vampire_is_the_boss_of_the_last_wave_of_the_third_city() -> void:
	for mission in _playable():
		for i in mission.map.waves.size():
			var bosses := 0
			for group in mission.map.waves[i].groups:
				if group.enemy.id == &"vampire":
					bosses += group.count
			assert_eq(bosses, 1 if mission.id == &"ponte" and i == 9 else 0, "%s onda %d" % [mission.id, i + 1])


func test_every_city_falls_without_defense_and_holds_with_a_full_team() -> void:
	for mission in _playable():
		var nobody := Bot.new(mission.map, "", "").play()
		assert_false(nobody.won(), mission.id)
		var team := Bot.new(mission.map, TEAM[0], TEAM[1]).play()
		gut.p("%s: %s" % [mission.id, team.summary()])
		assert_true(team.won(), mission.id)
		assert_gte(team.sim.lives, 10, mission.id)


func test_every_city_forgives_most_careless_teams() -> void:
	for mission in _playable():
		var wins := 0
		for i in 6:
			var bot := Bot.new(mission.map, "P P F", "P1 B P F1 P0 P F", true, i + 1).play()
			gut.p("%s descuidado %d: %s" % [mission.id, i, bot.summary()])
			wins += int(bot.won())
		assert_gte(wins, 5, mission.id)


func test_harder_levels_can_be_won_but_cost_more() -> void:
	for mission in _playable():
		for level in [Difficulty.Level.TRIAL, Difficulty.Level.MARTYRDOM]:
			var best := 0
			for plan in [TEAM, ["P P F P1 P1 F1", "P1 B P P1 F P0 F1 P F0 B1"], ["P F P P1 F1", "P P1 B F P1 F1 P0 P P1 F0"],
					["P F B", "F B P F P P0 B P1 F P0 P"], ["P F B", "P1 P P1 P B P F0 P P F P"]]:
				var bot := Bot.new(mission.map, plan[0], plan[1], false, 1, level).play()
				gut.p("%s nível %d: %s" % [mission.id, level, bot.summary()])
				best = maxi(best, bot.sim.lives if bot.won() else 0)
			assert_gt(best, 0, "%s nível %d não tem saída" % [mission.id, level])
