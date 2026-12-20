class_name TestFactory
## Definições mínimas para os testes. Não é um teste.


static func map(points := PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 5)])) -> MapDef:
	var def := MapDef.new()
	def.path_points = points
	def.starting_lives = 20
	def.starting_money = 1000
	def.grid_size = Vector2i(40, 24)
	def.build_areas = [Rect2i(0, 2, 12, 10)]
	def.min_spacing = 1
	return def


## Unidade 2x2 que, por padrão, não ataca.
static func unit(damage := 0.0, attack_range := 4.0) -> UnitClassDef:
	var def := UnitClassDef.new()
	def.id = &"test_unit"
	def.cost = 100
	def.footprint = Vector2i(2, 2)
	def.damage = damage
	def.attack_range = attack_range
	def.cooldown = 1.0
	def.max_courage = 100.0
	def.courage_regen = 10.0
	def.panic_duration = 2.0
	return def


static func place(sim: Simulation, def: UnitClassDef, cell: Vector2i) -> UnitState:
	var result := sim.apply(Commands.PlaceUnit.new(def, cell))
	assert(result.ok, "place falhou: %s" % result.reason)
	return sim.units[-1]


static func enemy(speed := 0.0, max_hp := 100.0) -> EnemyDef:
	var def := EnemyDef.new()
	def.id = &"test_enemy"
	def.max_hp = max_hp
	def.speed = speed
	def.leak_damage = 1
	def.reward = 10
	return def


static func steps(sim: Simulation, count: int) -> void:
	for i in count:
		sim.step()
