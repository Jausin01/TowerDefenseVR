class_name PerfLog
extends Node
## Só em builds de teste no Quest: uma linha "TDVR" por segundo, para ler com adb logcat.

var _main: Main
var _frames := 0
var _worst := 0.0
var _elapsed := 0.0
var _last_usec := Time.get_ticks_usec()


func _init(main: Main) -> void:
	_main = main


func _ready() -> void:
	print("TDVR start window=%s renderer=%s" % [get_window().size, RenderingServer.get_current_rendering_method()])


func _process(_delta: float) -> void:
	# Tempo real, sem o limite de delta da engine: uma pausa aparece em "worst".
	var now := Time.get_ticks_usec()
	var gap := (now - _last_usec) / 1_000_000.0
	_last_usec = now
	_frames += 1
	_elapsed += gap
	_worst = maxf(_worst, gap)
	if _elapsed < 1.0:
		return
	var sim := _main.sim
	print("TDVR fps=%d worst=%dms wave=%d running=%s enemies=%d units=%d lives=%d money=%d tick=%d" % [
		roundi(_frames / _elapsed), roundi(_worst * 1000.0), sim.wave_index + 1,
		sim.state == SimTypes.GameState.WAVE_RUNNING, sim.enemies.size(), sim.units.size(),
		sim.lives, sim.money, sim.tick])
	_frames = 0
	_worst = 0.0
	_elapsed = 0.0
