class_name TestFactory
## Definições mínimas para os testes. Não é um teste.


static func map(points := PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 5)])) -> MapDef:
	var def := MapDef.new()
	def.path_points = points
	def.starting_lives = 20
	def.starting_money = 1000
	return def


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
