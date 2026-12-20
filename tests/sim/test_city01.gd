extends GutTest

const MAP := "res://data/maps/city01.tres"
const PRIEST := "res://data/units/priest.tres"
const BISHOP := "res://data/units/bishop.tres"
const PYRO := "res://data/units/pyro.tres"
const MAX_TICKS := 30 * 60 * 40

## Ordem de compra de uma partida que vence: herói novo (classe + casa) ou
## upgrade (índice do herói na ordem de colocação + caminho).
const BUILD_ORDER: Array[Dictionary] = [
	{unit = PRIEST, cell = Vector2i(14, 6)},
	{unit = PRIEST, cell = Vector2i(17, 6)},
	{unit = PYRO, cell = Vector2i(14, 9)},
	{upgrade = 0, path = 1},
	{upgrade = 1, path = 1},
	{unit = BISHOP, cell = Vector2i(11, 8)},
	{unit = PRIEST, cell = Vector2i(17, 9)},
	{upgrade = 4, path = 1},
	{unit = PYRO, cell = Vector2i(23, 9)},
	{upgrade = 2, path = 1},
	{unit = PRIEST, cell = Vector2i(14, 14)},
	{upgrade = 6, path = 1},
	{unit = PYRO, cell = Vector2i(17, 14)},
	{upgrade = 5, path = 1},
	{unit = BISHOP, cell = Vector2i(20, 8)},
	{upgrade = 0, path = 0},
	{upgrade = 1, path = 0},
	{upgrade = 7, path = 1},
	{upgrade = 2, path = 0},
	{upgrade = 4, path = 1},
]


func _play(map: MapDef, order: Array[Dictionary], rng_seed := 7) -> Simulation:
	var sim := Simulation.new(map, rng_seed)
	var next := 0
	while not sim.is_over() and sim.tick < MAX_TICKS:
		if sim.tick % 30 == 0:
			while next < order.size() and sim.apply(_command(sim, order[next])).ok:
				next += 1
		if sim.state == SimTypes.GameState.BUILDING:
			sim.apply(Commands.StartWave.new())
		sim.step()
	gut.p("onda %d, vidas %d, dinheiro %d, compras %d/%d, %d s" % [
		sim.wave_index, sim.lives, sim.money, next, order.size(), sim.tick / 30])
	return sim


func _command(sim: Simulation, item: Dictionary) -> Commands.Command:
	if item.has("unit"):
		return Commands.PlaceUnit.new(load(item.unit), item.cell)
	return Commands.BuyUpgrade.new(sim.units[item.upgrade].id, item.path)


func test_map_is_well_formed() -> void:
	var map: MapDef = load(MAP)
	assert_eq(map.waves.size(), 10)
	assert_eq(map.starting_lives, 20)
	assert_eq(map.starting_money, 700)
	assert_between(map.build_areas.size(), 4, 6)
	var path := SimPath.new(map.path_points)
	for area in map.build_areas:
		assert_true(Rect2i(Vector2i.ZERO, map.grid_size).encloses(area), "área na grade: %s" % area)
		var distance := 0.0
		while distance <= path.length():
			# O caminho tem 2 casas de largura: 1 para cada lado da linha.
			if Rect2(area).grow(0.99).has_point(path.position_at(distance)):
				fail_test("área %s em cima do caminho em %s" % [area, path.position_at(distance)])
				return
			distance += 0.25


func test_every_unit_has_two_paths_of_three() -> void:
	for file in [PRIEST, BISHOP, PYRO]:
		var def: UnitClassDef = load(file)
		assert_eq(def.upgrade_paths.map(func(path: Array) -> int: return path.size()), [3, 3], file)


func test_new_enemies_arrive_every_two_waves() -> void:
	var map: MapDef = load(MAP)
	var first_wave := {}
	for i in map.waves.size():
		for group in map.waves[i].groups:
			if not first_wave.has(group.enemy.id):
				first_wave[group.enemy.id] = i + 1
	assert_eq(first_wave, {&"ghoul": 1, &"armored_demon": 3, &"necromancer": 5, &"apparition": 7})


func test_undefended_city_falls() -> void:
	assert_eq(_play(load(MAP), []).state, SimTypes.GameState.DEFEAT)


func test_good_defense_wins() -> void:
	var sim := _play(load(MAP), BUILD_ORDER)
	assert_eq(sim.state, SimTypes.GameState.VICTORY)


func test_same_seed_and_commands_give_same_game() -> void:
	var a := _play(load(MAP), BUILD_ORDER)
	var b := _play(load(MAP), BUILD_ORDER)
	assert_eq(a.state_hash(), b.state_hash())
	var c := _play(load(MAP), BUILD_ORDER.slice(0, 3))
	assert_ne(a.state_hash(), c.state_hash())


func test_one_apparition_panics_a_lonely_hero_but_not_one_beside_a_bishop() -> void:
	for has_bishop in [false, true]:
		var sim := Simulation.new(load(MAP), 1)
		sim.apply(Commands.PlaceUnit.new(load(PRIEST), Vector2i(14, 6)))
		if has_bishop:
			sim.apply(Commands.PlaceUnit.new(load(BISHOP), Vector2i(14, 9)))
		sim.spawn_enemy(load("res://data/enemies/apparition.tres"), 5.0).hp = 10000.0
		var panicked := false
		for i in 30 * 15:
			sim.step()
			panicked = panicked or sim.units[0].is_panicking()
		assert_eq(panicked, not has_bishop)


func test_apparitions_cause_panic_without_a_bishop() -> void:
	var sim := Simulation.new(load(MAP), 1)
	sim.apply(Commands.PlaceUnit.new(load(PRIEST), Vector2i(14, 6)))
	for distance in [5.0, 6.0, 7.0]:
		sim.spawn_enemy(load("res://data/enemies/apparition.tres"), distance)
	var panicked := false
	for i in 30 * 15:
		sim.step()
		panicked = panicked or sim.units[0].is_panicking()
	assert_true(panicked)


## Quem ataca precisa cobrir um bom trecho da estrada de qualquer lugar encostado nela.
func test_attackers_beside_the_road_reach_it() -> void:
	var map: MapDef = load(MAP)
	var sim := Simulation.new(map, 1)
	var road: Array[Vector2] = []
	for i in int(sim.path.length() / 0.25):
		road.append(sim.path.position_at(i * 0.25))
	for file in [PRIEST, PYRO]:
		var def: UnitClassDef = load(file)
		var spots := 0
		var too_short: Array[Vector2i] = []
		for x in map.grid_size.x:
			for y in map.grid_size.y:
				var cell := Vector2i(x, y)
				if sim.grid.can_place(cell, def.footprint, sim.units) != &"":
					continue
				var center := Vector2(cell) + Vector2(def.footprint) / 2.0
				var nearest := INF
				var covered := 0.0
				for point in road:
					var distance := center.distance_to(point)
					nearest = minf(nearest, distance)
					if distance <= def.attack_range:
						covered += 0.25
				if nearest > 3.05:
					continue
				spots += 1
				# Na quina de fora de uma curva cobre menos, e tudo bem.
				if covered < 2.0:
					too_short.append(cell)
		assert_gt(spots, 0)
		assert_eq(too_short.size(), 0, "%s: %d de %d lugares não alcançam" % [def.display_name, too_short.size(), spots])
