extends GutTest


func test_path_length() -> void:
	var path := SimPath.new(PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 5)]))
	assert_eq(path.length(), 15.0)
	assert_eq(path.position_at(12.0), Vector2(10, 2))


func test_path_clamps_outside_distances() -> void:
	var path := SimPath.new(PackedVector2Array([Vector2(0, 0), Vector2(10, 0)]))
	assert_eq(path.position_at(-1.0), Vector2(0, 0))
	assert_eq(path.position_at(99.0), Vector2(10, 0))


func test_enemy_moves_speed_per_second() -> void:
	var sim := Simulation.new(TestFactory.map(), 1)
	var enemy := sim.spawn_enemy(TestFactory.enemy(3.0))
	TestFactory.steps(sim, 30)
	assert_almost_eq(enemy.distance, 3.0, 0.001)
	assert_eq(sim.tick, 30)


func test_leak_reduces_lives() -> void:
	var sim := Simulation.new(TestFactory.map(), 1)
	var def := TestFactory.enemy(3.0)
	def.leak_damage = 2
	sim.spawn_enemy(def, 14.95)
	sim.step()
	assert_eq(sim.lives, 18)
	assert_eq(sim.enemies.size(), 0)
	assert_eq(sim.money, 1000, "vazar não paga recompensa")


func test_defeat_when_lives_zero() -> void:
	var map := TestFactory.map()
	map.starting_lives = 1
	var sim := Simulation.new(map, 1)
	sim.spawn_enemy(TestFactory.enemy(3.0), 14.95)
	var other := sim.spawn_enemy(TestFactory.enemy(3.0))
	sim.step()
	assert_eq(sim.state, SimTypes.GameState.DEFEAT)
	var distance := other.distance
	sim.step()
	assert_eq(other.distance, distance)
	assert_eq(sim.tick, 1)


func test_lives_never_go_negative() -> void:
	var map := TestFactory.map()
	map.starting_lives = 1
	var sim := Simulation.new(map, 1)
	var def := TestFactory.enemy(3.0)
	def.leak_damage = 5
	sim.spawn_enemy(def, 14.95)
	sim.step()
	assert_eq(sim.lives, 0)
