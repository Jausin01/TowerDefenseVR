extends GutTest
## O lobisomem na tela: anda pelo chão percorrido, vira fera e cai ao morrer.

const MAN := preload("res://data/enemies/werewolf.tres")
const VAMPIRE := preload("res://data/enemies/vampire.tres")
const GHOUL := preload("res://data/enemies/ghoul.tres")

var sim: Simulation
var runner: SimRunner
var view: SimView


func before_each() -> void:
	sim = Simulation.new(TestFactory.map(), 1)
	runner = SimRunner.new()
	runner.sim = sim
	runner.set_process(false)
	add_child_autofree(runner)
	view = SimView.new()
	add_child_autofree(view)
	view.setup(sim, runner)


func test_only_enemies_with_a_model_get_a_body() -> void:
	sim.spawn_enemy(GHOUL)
	_step(1)
	assert_eq(_bodies().size(), 0)
	sim.spawn_enemy(MAN)
	_step(1)
	assert_eq(_bodies().size(), 1)


func test_walk_follows_the_ground_covered() -> void:
	var enemy := sim.spawn_enemy(MAN)
	_step(1)
	var body := _bodies()[0]
	assert_eq(body.current(), &"anda")
	var before := body.time()
	view.refresh(Basis.IDENTITY)
	assert_eq(body.time(), before, "sem andar, a perna não mexe")
	enemy.distance += MAN.stride / 4.0
	view.refresh(Basis.IDENTITY)
	assert_almost_eq(body.time() - before, body.length(&"anda") / 4.0, 0.01)


func test_turns_into_the_beast_while_standing_still() -> void:
	var enemy := sim.spawn_enemy(MAN)
	_step(5)
	enemy.hp = enemy.max_hp * 0.4
	_step(2)
	var body := _bodies()[0]
	assert_eq(body.current(), &"vira")
	assert_eq(body.shape, MAN)
	_step(28)
	assert_eq(body.current(), &"surge")
	assert_eq(body.shape, MAN.transforms_into)
	_step(10)
	assert_eq(enemy.def, MAN.transforms_into)
	assert_eq(body.current(), &"anda")
	assert_eq(_bodies().size(), 1, "é o mesmo inimigo")


func test_both_animations_fit_the_transformation() -> void:
	sim.spawn_enemy(MAN)
	_step(1)
	var body := _bodies()[0]
	var total := body.length(&"vira")
	body.become(MAN.transforms_into)
	assert_almost_eq(total + body.length(&"surge"), MAN.transform_seconds, 0.05)


func test_saved_in_the_middle_comes_back_as_the_beast() -> void:
	var enemy := sim.spawn_enemy(MAN)
	enemy.hp = 1.0
	enemy.transform_ticks = 5
	view.refresh(Basis.IDENTITY)
	assert_eq(_bodies()[0].current(), &"surge")


func test_dead_body_falls_then_disappears() -> void:
	var enemy := sim.spawn_enemy(MAN)
	_step(3)
	enemy.alive = false
	_step(1)
	var body := _bodies()[0]
	assert_eq(body.current(), &"morre")
	runner.paused = true
	view.refresh(Basis.IDENTITY)
	body.advance(5.0)
	assert_false(body.is_queued_for_deletion(), "na pausa ele espera")
	runner.paused = false
	view.refresh(Basis.IDENTITY)
	body.advance(5.0)
	assert_true(body.is_queued_for_deletion())


func test_enemy_that_reaches_the_village_vanishes_without_falling() -> void:
	sim.spawn_enemy(MAN)
	_step(1)
	var body := _bodies()[0]
	sim.enemies.clear()
	view.refresh(Basis.IDENTITY)
	assert_true(body.is_queued_for_deletion())


func test_vampire_dissolves_while_her_bats_fly_out() -> void:
	var boss := sim.spawn_enemy(VAMPIRE, 5.0)
	_step(2)
	assert_eq(_bodies().size(), 1)
	boss.alive = false
	_step(1)
	assert_eq(_bodies().size(), 1 + VAMPIRE.split_count)
	var bats := _bodies().filter(func(body: EnemyModel) -> bool: return body.shape == VAMPIRE.splits_into)
	assert_eq(bats.size(), VAMPIRE.split_count)
	for bat in bats:
		assert_eq(bat.current(), &"anda")
	var body := _bodies()[0]
	assert_eq(body.current(), &"morre")
	body.advance(body.length(&"morre") + 0.01)
	assert_true(body.is_queued_for_deletion(), "virou morcegos: não fica corpo para afundar")


func test_boss_is_bigger_than_a_hero_and_bats_are_smaller() -> void:
	sim.spawn_enemy(VAMPIRE)
	sim.spawn_enemy(VAMPIRE.splits_into)
	_step(1)
	assert_gt(_bodies()[0].height(), HeroModel.HEIGHT)
	assert_lt(_bodies()[1].height(), HeroModel.HEIGHT)


func _step(ticks: int) -> void:
	for i in ticks:
		runner.advance(1.0 / SimTypes.TICK_RATE)
		view.refresh(Basis.IDENTITY)


func _bodies() -> Array[EnemyModel]:
	var result: Array[EnemyModel] = []
	for child in view.get_children():
		if child is EnemyModel:
			result.append(child)
	return result
