class_name Main
extends Node
## Cria a partida e a liga ao modo de jogo: janela, ou mesa quando o app abre em VR.

enum Mode { AUTO, WINDOW, TABLE }

const MAP: MapDef = preload("res://data/maps/city01.tres")
const WINDOW_SCENE := preload("res://modes/window/window_mode.tscn")
## Valores de OpenXRHybridApp.HybridMode.
const HYBRID_SPATIAL := 0
const HYBRID_PANEL := 1

## Para testes. No PC, `-- --table` abre a mesa sem óculos.
var forced_mode := Mode.AUTO
var sim: Simulation
var window_mode: WindowMode
var table_mode: TableMode

var _switching := false

@onready var runner: SimRunner = $SimRunner


func _ready() -> void:
	Language.load_saved()
	var xr := XRServer.find_interface("OpenXR")
	var in_vr := xr != null and xr.is_initialized()
	if forced_mode == Mode.TABLE or (forced_mode == Mode.AUTO and (in_vr or "--table" in OS.get_cmdline_user_args())):
		_create_table(xr if in_vr else null)
	else:
		_create_window()
	# Só há partida guardada logo depois de uma troca de modo.
	if forced_mode != Mode.AUTO or not resume_from(MatchSave.PATH):
		start_match()
	if OS.has_feature("android") and OS.is_debug_build():
		add_child(PerfLog.new(self))


func start_match() -> void:
	runner.paused = false
	_show(Simulation.new(MAP, randi()))


## Continua, em pausa, a partida guardada. O arquivo serve uma vez só.
func resume_from(path: String) -> bool:
	var saved := MatchSave.load_match(path)
	MatchSave.delete(path)
	if saved == null:
		return false
	_show(saved)
	runner.paused = true
	return true


func _show(new_sim: Simulation) -> void:
	sim = new_sim
	runner.sim = sim
	runner.speed = 1
	if table_mode != null:
		table_mode.setup(sim, runner)
	else:
		window_mode.setup(sim, runner)


func _create_window() -> void:
	window_mode = WINDOW_SCENE.instantiate()
	add_child(window_mode)
	window_mode.hud.restart_pressed.connect(start_match)
	window_mode.hud.table_pressed.connect(_switch_to.bind(HYBRID_SPATIAL))
	window_mode.hud.show_table_button(_hybrid() != null)


func _create_table(xr: XRInterface) -> void:
	if xr != null:
		var viewport := get_viewport()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		viewport.use_xr = true
		viewport.msaa_3d = Viewport.MSAA_4X
		# Mostra a sala de verdade atrás da cidade, se o aparelho permitir.
		if XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND in xr.get_supported_environment_blend_modes():
			viewport.transparent_bg = true
			xr.environment_blend_mode = XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND
	table_mode = TableMode.new()
	add_child(table_mode)
	if xr is OpenXRInterface:
		# Segurar o botão Meta recentraliza o mundo: a cidade acompanha.
		(xr as OpenXRInterface).pose_recentered.connect(table_mode.place_when_tracked)
	table_mode.restart_requested.connect(start_match)
	table_mode.window_requested.connect(_switch_to.bind(HYBRID_PANEL))


## A troca reinicia o aplicativo, então a partida viaja em arquivo.
func _switch_to(mode: int) -> void:
	var hybrid := _hybrid()
	if hybrid == null or _switching:
		return
	if not sim.is_over():
		MatchSave.save(sim)
	_switching = hybrid.switch_mode(mode, "")
	if not _switching:
		MatchSave.delete(MatchSave.PATH)


## O plugin que alterna entre painel e VR. Só funciona no Quest.
func _hybrid() -> Object:
	if OS.has_feature("android") and Engine.has_singleton(&"OpenXRHybridApp"):
		return Engine.get_singleton(&"OpenXRHybridApp")
	return null
