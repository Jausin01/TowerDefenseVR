extends GutTest

var runner: SimRunner


func before_each() -> void:
	runner = autofree(SimRunner.new())
	runner.sim = Simulation.new(TestFactory.map(), 1)


func _advance_one_second() -> int:
	var total := 0
	for i in 72:
		total += runner.advance(1.0 / 72.0)
	return total


func test_one_second_is_thirty_ticks() -> void:
	assert_eq(_advance_one_second(), 30)
	assert_eq(runner.sim.tick, 30)


func test_double_speed() -> void:
	runner.speed = 2
	assert_eq(_advance_one_second(), 60)


func test_huge_delta_is_capped_and_discarded() -> void:
	assert_eq(runner.advance(30.0), 8)
	assert_eq(runner.alpha(), 0.0)
	assert_eq(runner.advance(0.0), 0)


func test_paused() -> void:
	runner.paused = true
	assert_eq(_advance_one_second(), 0)


func test_alpha_is_fraction_of_next_tick() -> void:
	runner.advance(0.5 / 30.0)
	assert_almost_eq(runner.alpha(), 0.5, 0.001)


func test_ticked_is_emitted_for_every_tick() -> void:
	# Vários ticks podem cair no mesmo quadro, e os eventos só duram um tick.
	watch_signals(runner)
	runner.advance(3.0 / 30.0)
	assert_signal_emit_count(runner, "ticked", 3)


func test_without_simulation_does_nothing() -> void:
	runner.sim = null
	assert_eq(runner.advance(1.0), 0)


func test_stops_ticking_when_the_match_ends() -> void:
	runner.sim.lives = 1
	runner.sim.spawn_enemy(TestFactory.enemy(3.0), 14.95)
	watch_signals(runner)
	assert_eq(runner.advance(3.0 / 30.0), 1, "para no meio do lote")
	assert_eq(runner.advance(1.5 / 30.0), 0)
	assert_eq(runner.alpha(), 0.0)
	assert_signal_emit_count(runner, "ticked", 1)
