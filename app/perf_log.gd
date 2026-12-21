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
	print("TDVR start mode=%s tick=%d window=%s renderer=%s" % [
		"table" if _main.table_mode != null else "menu" if _main.menu != null else "window",
		_main.sim.tick if _main.sim != null else 0, get_window().size, RenderingServer.get_current_rendering_method()])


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
	var rhythm := "fps=%d worst=%dms" % [roundi(_frames / _elapsed), roundi(_worst * 1000.0)]
	_frames = 0
	_worst = 0.0
	_elapsed = 0.0
	# No menu não há partida.
	if sim == null:
		print("TDVR %s menu=%s" % [rhythm, _main.menu.current_screen()])
		return
	print("TDVR %s map=%s wave=%d running=%s enemies=%d units=%d lives=%d money=%d tick=%d" % [
		rhythm, sim.map.id, sim.wave_index + 1,
		sim.state == SimTypes.GameState.WAVE_RUNNING, sim.enemies.size(), sim.units.size(),
		sim.lives, sim.money, sim.tick])
	var table := _main.table_mode
	if table != null:
		var board := table.board
		print("TDVR table blend=%d tracked=%s head=%s ahead=%.2f below=%.2f width=%.2f hands=%s" % [
			XRServer.primary_interface.environment_blend_mode if XRServer.primary_interface != null else -1,
			table.is_head_tracked(),
			table.camera.global_position.snappedf(0.01),
			(board.global_position - table.camera.global_position).dot(-table.camera.global_basis.z),
			table.camera.global_position.y - board.global_position.y, board.width(),
			table.hands.map(func(hand: TableHand) -> bool: return hand.is_active)])
