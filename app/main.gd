class_name Main
extends Node
## Alterna entre o menu e a partida, e liga a partida ao modo de jogo: janela, ou mesa quando o app abre em VR.

enum Mode { AUTO, MENU, WINDOW, TABLE }

const FIRST_MAP: MapDef = preload("res://data/maps/city01.tres")
const WINDOW_SCENE := preload("res://modes/window/window_mode.tscn")
## Valores de OpenXRHybridApp.HybridMode.
const HYBRID_SPATIAL := 0
const HYBRID_PANEL := 1

## Para testes: abre direto num modo. No PC, `-- --table` abre a mesa sem óculos.
var forced_mode := Mode.AUTO
## Trocados nos testes, para não mexer no que é do jogador.
var save_path := MatchSave.PATH
var progress_path := Progress.PATH
var progress: Progress
var sim: Simulation
var menu: MenuMode
var window_mode: WindowMode
var table_mode: TableMode

var _switching := false
var _last_state := SimTypes.GameState.BUILDING

@onready var runner: SimRunner = $SimRunner


func _ready() -> void:
	Language.load_saved()
	progress = Progress.new(progress_path)
	var xr := XRServer.find_interface("OpenXR")
	var in_vr := xr != null and xr.is_initialized()
	if forced_mode == Mode.TABLE or (forced_mode == Mode.AUTO and (in_vr or "--table" in OS.get_cmdline_user_args())):
		_create_table(xr if in_vr else null)
		if forced_mode == Mode.TABLE or not continue_match():
			start_match(FIRST_MAP)
	elif forced_mode == Mode.WINDOW:
		start_match(FIRST_MAP)
	else:
		_open_after_launch()
	if OS.has_feature("android") and OS.is_debug_build():
		add_child(PerfLog.new(self))


func _process(_delta: float) -> void:
	if sim == null or sim.state == _last_state:
		return
	_last_state = sim.state
	if sim.state == SimTypes.GameState.WAVE_RUNNING:
		_save_match()
	elif sim.is_over():
		_finish_match()


func _notification(what: int) -> void:
	# O sistema pode encerrar o aplicativo a qualquer momento depois disto.
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST] and not _switching:
		_save_match()


func start_match(map: MapDef, difficulty := Difficulty.Level.PENANCE) -> void:
	MatchSave.delete(save_path)
	_show(Simulation.new(map, randi(), difficulty))
	runner.paused = false


## Continua, em pausa, a partida guardada.
func continue_match() -> bool:
	var saved := MatchSave.load_match(save_path)
	if saved == null:
		MatchSave.delete(save_path)
		return false
	# Tira o destino antes de abrir: se algo der errado, o próximo começo é no menu.
	MatchSave.save(saved, save_path)
	_show(saved)
	runner.paused = true
	return true


## Guarda a partida, se houver, e mostra uma tela do menu.
func open_menu(screen := MenuMode.TITLE) -> void:
	_save_match()
	sim = null
	runner.sim = null
	if window_mode != null:
		window_mode.free()
		window_mode = null
	if menu == null:
		menu = MenuMode.new()
		add_child(menu)
		menu.continue_pressed.connect(continue_match)
		menu.mission_started.connect(_start_mission)
		menu.progress_reset.connect(_reset_progress)
		menu.quit_pressed.connect(get_tree().quit)
	menu.setup(progress, MatchSave.load_match(save_path), _hybrid() != null)
	menu.show_screen(screen)


func _open_after_launch() -> void:
	var target := MatchSave.target(save_path)
	if target == MatchSave.TO_MATCH and continue_match():
		return
	if target == MatchSave.TO_MISSIONS:
		MatchSave.delete(save_path)
	open_menu(MenuMode.MISSIONS if target == MatchSave.TO_MISSIONS else MenuMode.TITLE)


func _show(new_sim: Simulation) -> void:
	sim = new_sim
	_last_state = sim.state
	runner.sim = sim
	runner.speed = 1
	if table_mode != null:
		table_mode.setup(sim, runner)
		return
	if menu != null:
		menu.queue_free()
		menu = null
	if window_mode == null:
		_create_window()
	window_mode.setup(sim, runner)


func _start_mission(index: int, difficulty: int, on_table: bool) -> void:
	start_match(Campaign.MISSIONS[index].map, difficulty)
	# Se a troca falhar, a partida já está aberta na janela.
	if on_table:
		_switch_to(HYBRID_SPATIAL)


func _restart() -> void:
	start_match(sim.map, sim.difficulty)


func _next_city() -> void:
	var next := Campaign.next_open(Campaign.index_of(sim.map), progress)
	if next != -1:
		start_match(Campaign.MISSIONS[next].map, sim.difficulty)


func _save_match() -> void:
	if sim != null and not sim.is_over():
		MatchSave.save(sim, save_path)


func _finish_match() -> void:
	MatchSave.delete(save_path)
	var index := Campaign.index_of(sim.map)
	var won := sim.state == SimTypes.GameState.VICTORY
	var medal := ""
	if won and index != -1 and progress.award(Campaign.MISSIONS[index].id, sim.difficulty):
		medal = Texts.t("MISSION_MEDAL") % Texts.t(Difficulty.NAMES[sim.difficulty])
	if window_mode != null:
		window_mode.hud.show_rewards(medal, won and Campaign.next_open(index, progress) != -1)


func _reset_progress() -> void:
	progress.reset()
	MatchSave.delete(save_path)
	menu.setup(progress, null, _hybrid() != null)


func _create_window() -> void:
	window_mode = WINDOW_SCENE.instantiate()
	add_child(window_mode)
	var hud := window_mode.hud
	hud.restart_pressed.connect(_restart)
	hud.next_pressed.connect(_next_city)
	# O modo janela é apagado ao abrir o menu: espera o clique terminar.
	hud.menu_pressed.connect(open_menu, CONNECT_DEFERRED)
	hud.missions_pressed.connect(open_menu.bind(MenuMode.MISSIONS), CONNECT_DEFERRED)
	hud.table_pressed.connect(_switch_to.bind(HYBRID_SPATIAL))
	hud.show_table_button(_hybrid() != null)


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
	table_mode.restart_requested.connect(_restart)
	table_mode.window_requested.connect(_switch_to.bind(HYBRID_PANEL))


## A troca reinicia o aplicativo, então a partida e o destino viajam em arquivo.
func _switch_to(mode: int) -> void:
	var hybrid := _hybrid()
	if hybrid == null or _switching:
		return
	if sim.is_over():
		MatchSave.save_target(MatchSave.TO_MISSIONS, save_path)
	else:
		MatchSave.save(sim, save_path, MatchSave.TO_MATCH)
	_switching = hybrid.switch_mode(mode, "")
	if not _switching:
		MatchSave.delete(save_path)
		_save_match()


## O plugin que alterna entre painel e VR. Só funciona no Quest.
func _hybrid() -> Object:
	if OS.has_feature("android") and Engine.has_singleton(&"OpenXRHybridApp"):
		return Engine.get_singleton(&"OpenXRHybridApp")
	return null
