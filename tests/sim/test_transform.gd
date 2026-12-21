extends GutTest
## Inimigo que muda de forma com metade da vida. Caminho em y=0.

var sim: Simulation
var man: EnemyDef
var beast: EnemyDef


func before_each() -> void:
	sim = Simulation.new(TestFactory.map(), 1)
	beast = TestFactory.enemy(3.0, 100.0)
	beast.id = &"beast"
	beast.resistances = {SimTypes.DamageType.FIRE: 2.0}
	man = TestFactory.enemy(1.0, 100.0)
	man.id = &"man"
	man.transforms_into = beast
	man.transform_seconds = 1.0


func test_changes_only_at_half_health() -> void:
	var enemy := sim.spawn_enemy(man)
	enemy.hp = 51.0
	sim.step()
	assert_false(enemy.is_transforming())
	enemy.hp = 50.0
	sim.step()
	assert_true(enemy.is_transforming())
	assert_eq(enemy.def, man, "ainda é homem enquanto se transforma")
	assert_eq(sim.events.filter(func(event: Dictionary) -> bool: return event.kind == &"transform").size(), 1)


func test_stands_still_then_runs_as_the_beast_with_the_same_health() -> void:
	var enemy := sim.spawn_enemy(man)
	enemy.hp = 40.0
	sim.step()
	var stopped := enemy.distance
	TestFactory.steps(sim, SimTypes.TICK_RATE - 1)
	assert_eq(enemy.distance, stopped)
	assert_eq(enemy.def, man)
	sim.step()
	assert_eq(enemy.def, beast)
	assert_false(enemy.is_transforming())
	assert_eq([enemy.hp, enemy.max_hp], [40.0, 100.0])
	TestFactory.steps(sim, SimTypes.TICK_RATE - 1)
	assert_almost_eq(enemy.distance, stopped + 3.0, 0.001)


func test_takes_damage_and_can_die_while_changing() -> void:
	var enemy := sim.spawn_enemy(man)
	enemy.hp = 20.0
	sim.step()
	TestFactory.place(sim, TestFactory.unit(30.0), Vector2i(0, 2))
	sim.step()
	assert_eq(sim.enemies.size(), 0)


func test_the_beast_does_not_change_again() -> void:
	var enemy := sim.spawn_enemy(man)
	enemy.hp = 40.0
	TestFactory.steps(sim, SimTypes.TICK_RATE + 2)
	enemy.hp = 5.0
	sim.step()
	assert_eq(enemy.def, beast)
	assert_false(enemy.is_transforming())


func test_the_harder_difficulty_changes_at_half_of_its_own_health() -> void:
	sim = Simulation.new(TestFactory.map(), 1, Difficulty.Level.MARTYRDOM)
	var enemy := sim.spawn_enemy(man)
	enemy.hp = enemy.max_hp * 0.51
	sim.step()
	assert_false(enemy.is_transforming())
	enemy.hp = enemy.max_hp * 0.5
	sim.step()
	assert_true(enemy.is_transforming())


func test_a_saved_match_continues_the_change() -> void:
	var def: EnemyDef = load("res://data/enemies/werewolf.tres")
	var enemy := sim.spawn_enemy(def)
	enemy.hp = enemy.max_hp * 0.4
	TestFactory.steps(sim, 5)
	var back := EnemyState.from_dict(enemy.to_dict())
	assert_true(back.is_transforming())
	assert_eq(back.transform_ticks, enemy.transform_ticks)
	var old := enemy.to_dict()
	old.erase("transform_ticks")
	assert_false(EnemyState.from_dict(old).is_transforming(), "partida guardada antes do lobisomem")


func test_werewolf_follows_the_design() -> void:
	var human: EnemyDef = load("res://data/enemies/werewolf.tres")
	var wolf := human.transforms_into
	var ghoul: EnemyDef = load("res://data/enemies/ghoul.tres")
	var necromancer: EnemyDef = load("res://data/enemies/necromancer.tres")
	assert_lt(human.speed, necromancer.speed)
	assert_between(wolf.speed, ghoul.speed * 0.8, ghoul.speed)
	assert_true(human.resistances.is_empty())
	assert_eq(human.terror_drain, 0.0)
	assert_gt(wolf.resistances[SimTypes.DamageType.FIRE], 1.0)
	assert_lt(wolf.resistances[SimTypes.DamageType.PHYSICAL], 1.0)
	assert_gt(wolf.terror_drain, 0.0)
