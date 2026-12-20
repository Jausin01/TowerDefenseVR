class_name WindowMode
extends Node3D
## Modo janela: câmera de cima, e só apontar e clicar (mouse no PC, ponteiro no painel do Quest).

const ROSTER: Array[UnitClassDef] = [
	preload("res://data/units/priest.tres"),
	preload("res://data/units/bishop.tres"),
	preload("res://data/units/pyro.tres"),
]
const NO_CELL := Vector2i(-1, -1)
const PITCH := deg_to_rad(58.0)
const CAMERA_DISTANCE := 60.0
## Casas livres em volta da grade, para caber o portão e a catedral.
const MAP_MARGIN := 5.5
const MIN_ZOOM := 0.35
const ZOOM_STEP := 0.8
## Pixels até um clique virar arrasto. Folgado, porque o ponteiro do Quest treme.
const DRAG_THRESHOLD := 18.0

## Classe escolhida na loja, esperando um lugar.
var placing: UnitClassDef
var selected: UnitState

var _sim: Simulation
var _runner: SimRunner
var _zoom := 1.0
var _focus: Vector2
var _pressed := false
var _dragging := false
var _press_pos: Vector2
var _map_view: MapView
var _sim_view: SimView
var _ghost: PlacementGhost

@onready var camera: Camera3D = $Camera
@onready var hud: Hud = $Hud


func _ready() -> void:
	hud.build(ROSTER)
	hud.shop_pressed.connect(_toggle_placing)
	hud.start_wave_pressed.connect(func() -> void: _apply(Commands.StartWave.new()))
	hud.speed_pressed.connect(func() -> void: _runner.speed = 1 if _runner.speed == 2 else 2)
	hud.pause_pressed.connect(func() -> void: _runner.paused = not _runner.paused)
	hud.zoom_pressed.connect(func(closer: bool) -> void: zoom_by(ZOOM_STEP if closer else 1.0 / ZOOM_STEP))
	hud.upgrade_pressed.connect(_buy_upgrade)
	hud.sell_pressed.connect(_sell_selected)


## Começa a mostrar uma partida. Pode ser chamado de novo para reiniciar.
func setup(sim: Simulation, runner: SimRunner) -> void:
	for old in [_map_view, _sim_view, _ghost]:
		if old != null:
			old.free()
	_sim = sim
	_runner = runner
	placing = null
	selected = null
	_zoom = 1.0
	_focus = Vector2(sim.map.grid_size) / 2.0
	_map_view = MapView.new()
	add_child(_map_view)
	_map_view.setup(sim.map)
	_sim_view = SimView.new()
	add_child(_sim_view)
	_sim_view.setup(sim, runner)
	_ghost = PlacementGhost.new()
	add_child(_ghost)
	_place_camera()


func _process(_delta: float) -> void:
	if _sim == null:
		return
	if _sim.is_over():
		placing = null
	_map_view.show_grid(placing != null)
	if placing == null:
		_ghost.show_selection(selected)
	_place_camera()
	_sim_view.refresh(camera.global_basis)
	hud.refresh(_sim, _runner, selected, placing)


func _unhandled_input(event: InputEvent) -> void:
	if _sim == null or _sim.is_over():
		return
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_on_pointer_button(event.position, event.pressed)
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed:
					zoom_by(ZOOM_STEP)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					zoom_by(1.0 / ZOOM_STEP)
	elif event is InputEventMouseMotion:
		_on_pointer_moved(event.position, event.relative)


## Casa da grade sob um ponto da tela, ou NO_CELL.
static func screen_to_cell(from: Camera3D, screen_pos: Vector2, grid_size: Vector2i) -> Vector2i:
	var point := screen_to_ground(from, screen_pos)
	if not point.is_finite():
		return NO_CELL
	var cell := Vector2i(point.floor())
	return cell if Rect2i(Vector2i.ZERO, grid_size).has_point(cell) else NO_CELL


## Ponto do chão sob a tela. Vector2.INF se o raio não encontra o chão.
static func screen_to_ground(from: Camera3D, screen_pos: Vector2) -> Vector2:
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(
		from.project_ray_origin(screen_pos), from.project_ray_normal(screen_pos))
	return Vector2.INF if hit == null else Vector2(hit.x, hit.z)


func zoom_by(factor: float) -> void:
	_zoom = clampf(_zoom * factor, MIN_ZOOM, 1.0)


func _on_pointer_button(pos: Vector2, pressed: bool) -> void:
	if pressed:
		_pressed = true
		_dragging = false
		_press_pos = pos
		_update_ghost(pos)
	elif _pressed:
		_pressed = false
		# Ao colocar, arrastar também vale: solta onde o fantasma está.
		if placing != null:
			_place_at(pos)
		elif not _dragging:
			_select_at(pos)


func _on_pointer_moved(pos: Vector2, relative: Vector2) -> void:
	_update_ghost(pos)
	if not _pressed or placing != null:
		return
	if not _dragging and pos.distance_to(_press_pos) >= DRAG_THRESHOLD:
		_dragging = true
	if _dragging:
		var cells_per_pixel := camera.size / get_viewport().get_visible_rect().size.y
		_focus -= Vector2(relative.x, relative.y / sin(PITCH)) * cells_per_pixel


func _toggle_placing(def: UnitClassDef) -> void:
	placing = null if placing == def else def
	selected = null
	_ghost.clear()


func _footprint_cell(pos: Vector2) -> Vector2i:
	var point := screen_to_ground(camera, pos)
	if not point.is_finite():
		return NO_CELL
	return Vector2i((point - Vector2(placing.footprint) / 2.0).round())


func _refusal_at(cell: Vector2i) -> StringName:
	if _sim.money < placing.cost:
		return &"no_money"
	return _sim.grid.can_place(cell, placing.footprint, _sim.units)


func _update_ghost(pos: Vector2) -> void:
	if placing != null:
		var cell := _footprint_cell(pos)
		_ghost.show_placement(placing, cell, _refusal_at(cell) == &"")


func _place_at(pos: Vector2) -> void:
	if _apply(Commands.PlaceUnit.new(placing, _footprint_cell(pos))):
		selected = _sim.units[-1]
		placing = null


func _select_at(pos: Vector2) -> void:
	selected = null
	var cell := screen_to_cell(camera, pos, _sim.map.grid_size)
	for unit in _sim.units:
		if unit.rect().has_point(cell):
			selected = unit


func _buy_upgrade(path: int) -> void:
	if selected != null:
		_apply(Commands.BuyUpgrade.new(selected.id, path))


func _sell_selected() -> void:
	if selected != null and _apply(Commands.SellUnit.new(selected.id)):
		selected = null


func _apply(command: Commands.Command) -> bool:
	var result := _sim.apply(command)
	if not result.ok:
		hud.show_message(Texts.REFUSALS.get(result.reason, ""))
	return result.ok


## Enquadra o mapa na parte da tela que o painel lateral e a barra de cima deixam livre.
func _place_camera() -> void:
	var screen := get_viewport().get_visible_rect().size
	var free := Vector2(screen.x - Hud.SIDE_WIDTH, screen.y - Hud.TOP_HEIGHT)
	var grid := Vector2(_sim.map.grid_size)
	var fit_width := (grid.x + MAP_MARGIN * 2.0) * screen.y / free.x
	var fit_height := (grid.y * sin(PITCH) + MAP_MARGIN * 2.0) * screen.y / free.y
	camera.size = maxf(fit_width, fit_height) * _zoom
	# Com zoom total o mapa fica centrado; perto, dá para andar até as bordas.
	var reach := grid / 2.0 * (1.0 - _zoom) / (1.0 - MIN_ZOOM)
	_focus = _focus.clamp(grid / 2.0 - reach, grid / 2.0 + reach)
	var cells_per_pixel := camera.size / screen.y
	camera.basis = Basis(Vector3.RIGHT, -PITCH)
	camera.position = (Vector3(_focus.x, 0, _focus.y)
		+ camera.basis.z * CAMERA_DISTANCE
		+ camera.basis.x * Hud.SIDE_WIDTH / 2.0 * cells_per_pixel
		+ camera.basis.y * Hud.TOP_HEIGHT / 2.0 * cells_per_pixel)
