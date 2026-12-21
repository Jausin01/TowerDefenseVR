class_name TableMode
extends Node3D
## Modo mesa: a cidade em miniatura na sala, com heróis pegos com a mão ou com o controle.

signal window_requested
signal restart_requested

## Até onde a mão alcança o que está perto dela, em metros.
const REACH := 0.05
## Perto assim da bandeja, soltar devolve a peça.
const RETURN_REACH := 0.14
## Altura, em casas, em que a mão ainda está "em cima" da cidade com uma peça.
const HOLD_HEIGHT := 14.0
## Altura, em casas, em que a mão toca os heróis e o chão.
const TOUCH_HEIGHT := 2.5
const MESSAGE_SECONDS := 2.5
const SETTLE_SECONDS := 0.5
## Posição que a Godot informa, já marcada como rastreada, antes de o óculos saber onde está.
const UNTRACKED_HEAD := Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0))

var board := TableBoard.new()
var tray := Tray.new(WindowMode.ROSTER)
var status := StatusPanel.new()
var unit_panel := UnitPanel.new()
var hands: Array[TableHand] = [TableHand.new(0), TableHand.new(1)]
var camera := XRCamera3D.new()
var ghost: PlacementGhost
var selected: UnitState

var _sim: Simulation
var _runner: SimRunner
var _map_view: MapView
var _sim_view: SimView
var _message := Label3D.new()
var _message_left := 0.0
## O que cada mão segura, no formato de _pick().
var _held: Dictionary[int, Dictionary] = {}
var _models: Dictionary[int, Node3D] = {}
var _hand_views: Array[HandView] = []
## Enquanto for positivo, a cidade ainda acompanha a cabeça recém-rastreada.
var _settle_left := SETTLE_SECONDS


func _ready() -> void:
	var origin := XROrigin3D.new()
	add_child(origin)
	origin.add_child(camera)
	camera.near = 0.02
	camera.transform = UNTRACKED_HEAD
	add_child(board)
	board.add_child(tray)
	board.add_child(status)
	status.position = Vector3(0, 0.39, -TableBoard.HALF_DEPTH - 0.06) # acima das torres da muralha
	status.rotation.x = deg_to_rad(-12)
	add_child(unit_panel)
	_message.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_message.font_size = 64
	_message.pixel_size = 0.0004
	_message.outline_size = 20
	_message.no_depth_test = true
	add_child(_message)
	_build_light()
	for hand in hands:
		hand.moved.connect(_on_moved.bind(hand))
		hand.pressed.connect(_on_pressed.bind(hand))
		hand.released.connect(_on_released.bind(hand))
		hand.cancelled.connect(_drop_everything.bind(hand))
		var view := HandView.new()
		add_child(view)
		_hand_views.append(view)
		origin.add_child(XrHand.new(hand, "left" if hand.id == 0 else "right"))
	status.start_pressed.connect(start_wave)
	status.pause_pressed.connect(func() -> void: _runner.paused = not _runner.paused)
	status.speed_pressed.connect(func() -> void: _runner.speed = 1 if _runner.speed == 2 else 2)
	status.restart_pressed.connect(restart_requested.emit)
	status.closer_pressed.connect(bring_closer)
	status.window_pressed.connect(window_requested.emit)
	unit_panel.upgrade_pressed.connect(_buy_upgrade)
	unit_panel.sell_pressed.connect(_sell_selected)
	unit_panel.close_pressed.connect(func() -> void: selected = null)
	bring_closer()


## Começa a mostrar uma partida. Pode ser chamado de novo para reiniciar.
func setup(sim: Simulation, runner: SimRunner) -> void:
	for hand in hands:
		_drop_everything(hand)
	for old: Node in [_map_view, _sim_view, ghost]:
		if old != null:
			old.free()
	_sim = sim
	_runner = runner
	selected = null
	_map_view = MapView.new()
	board.world.add_child(_map_view)
	_map_view.setup(sim.map, true)
	_sim_view = SimView.new()
	board.world.add_child(_sim_view)
	_sim_view.setup(sim, runner)
	ghost = PlacementGhost.new()
	board.world.add_child(ghost)


func start_wave() -> void:
	_apply(Commands.StartWave.new(), status.global_position)
	_runner.paused = false


func bring_closer() -> void:
	board.place_in_front(camera.global_transform)


## Volta a pôr a cidade à frente assim que a cabeça for rastreada.
func place_when_tracked() -> void:
	_settle_left = SETTLE_SECONDS


func is_holding_piece() -> bool:
	return _held.values().any(func(item: Dictionary) -> bool: return item.kind == &"piece")


func message_text() -> String:
	return _message.text if _message_left > 0.0 else ""


func _process(delta: float) -> void:
	if _sim == null:
		return
	_settle(delta)
	if selected != null and _sim.find_unit(selected.id) == null:
		selected = null
	_sim_view.refresh((board.world.global_basis.inverse() * camera.global_basis).orthonormalized())
	_map_view.show_grid(is_holding_piece())
	if not is_holding_piece():
		ghost.show_selection(selected)
	_refresh_hands()
	status.refresh(_sim, _runner)
	_refresh_unit_panel()
	_message_left -= delta
	_message.visible = _message_left > 0.0


## A primeira posição da cabeça pode vir errada, então a cidade só fica parada
## depois de meio segundo de rastreio. Sem isso ela nasceria no lugar errado.
func _settle(delta: float) -> void:
	if _settle_left <= 0.0 or not get_viewport().use_xr or not is_head_tracked():
		return
	_settle_left -= delta
	bring_closer()


func is_head_tracked() -> bool:
	var head := XRServer.get_tracker("head") as XRPositionalTracker
	var pose := head.get_pose("default") if head != null else null
	return pose != null and pose.has_tracking_data and not camera.transform.is_equal_approx(UNTRACKED_HEAD)


func _refresh_hands() -> void:
	var hovered: Array[int] = []
	for hand in hands:
		var item: Dictionary = _held.get(hand.id, {})
		var shown := _pick(hand) if item.is_empty() else item
		if item.is_empty():
			if shown.kind == &"piece":
				hovered.append(shown.index)
			elif shown.kind == &"panel":
				shown.panel.hover(shown.pixel)
		elif item.kind == &"piece":
			_models[hand.id].global_position = _piece_place(hand, item)
		_hand_views[hand.id].refresh(hand, _ray_end(hand, shown))
	tray.refresh(_sim.money, hovered)


func _refresh_unit_panel() -> void:
	unit_panel.visible = selected != null and not is_holding_piece()
	if not unit_panel.visible:
		return
	unit_panel.refresh(_sim, selected)
	var center := selected.center()
	var base := board.from_cells(Vector3(center.x, 4.0, center.y))
	var away := base - camera.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	# À direita do herói e um pouco mais perto, sem tapá-lo, virada para quem joga.
	unit_panel.global_position = base + away.cross(Vector3.UP) * 0.2 - away * 0.12 + Vector3.UP * 0.08
	unit_panel.look_at(unit_panel.global_position * 2.0 - camera.global_position)


## O que a mão pegaria agora. Perto da mão vale mais que o raio.
func _pick(hand: TableHand) -> Dictionary:
	if not hand.is_active:
		return {kind = &"none"}
	var point := hand.point.origin
	if board.distance_to_handle(point) <= REACH:
		return {kind = &"handle", by_ray = false}
	var index := tray.nearest(point, REACH)
	if index >= 0:
		return {kind = &"piece", index = index, by_ray = false}
	var cells := board.to_cells(point)
	if _is_over_board(cells, TOUCH_HEIGHT):
		return {kind = &"ground", cell = _cell(cells), by_ray = false}
	return _pick_by_ray(hand)


func _pick_by_ray(hand: TableHand) -> Dictionary:
	var from := hand.aim.origin
	var direction := -hand.aim.basis.z.normalized()
	for panel: WorldPanel in [unit_panel, status]:
		var pixel := panel.hit(from, direction)
		if pixel.is_finite():
			return {kind = &"panel", panel = panel, pixel = pixel}
	for i in WindowMode.ROSTER.size():
		if _distance_to_ray(tray.piece_position(i), from, direction) <= REACH:
			return {kind = &"piece", index = i, by_ray = true}
	if _distance_to_ray(board.handle_position(), from, direction) <= REACH:
		return {kind = &"handle", by_ray = true}
	var ground := _ray_on_board(hand)
	if _is_over_board(ground, TOUCH_HEIGHT):
		return {kind = &"ground", cell = _cell(ground), by_ray = true}
	return {kind = &"none"}


func _on_moved(hand: TableHand) -> void:
	if _sim == null:
		return
	for panel: WorldPanel in [unit_panel, status]:
		if panel.touch(hand.id, hand.finger):
			hand.buzz()
	var item: Dictionary = _held.get(hand.id, {})
	match item.get("kind"):
		&"handle":
			board.drag(hand.id, hand.point)
		&"piece":
			_show_ghost(hand, item)
		&"panel":
			item.pixel = item.panel.hit(hand.aim.origin, -hand.aim.basis.z)


func _on_pressed(hand: TableHand) -> void:
	if _sim == null:
		return
	# Com a cidade já em uma mão, a outra só pode ajudar a girar e mudar o tamanho.
	var item := {kind = &"handle", by_ray = false} if board.is_grabbed() else _pick(hand)
	match item.kind:
		&"handle":
			board.grab(hand.id, hand.point)
		&"piece":
			if not _take_piece(hand, item):
				return
		&"panel":
			item.panel.point_at(item.pixel, true)
		&"ground":
			selected = Placement.unit_at(_sim, item.cell)
			return
		_:
			return
	_held[hand.id] = item
	hand.buzz()
	if item.kind == &"piece":
		_show_ghost(hand, item)


func _on_released(hand: TableHand) -> void:
	var item: Dictionary = _held.get(hand.id, {})
	_drop_everything(hand)
	match item.get("kind"):
		&"piece":
			_place_piece(hand, item)
		&"panel":
			# Soltar fora da tela desiste do botão.
			item.panel.point_at(item.pixel if item.pixel.is_finite() else Vector2(-1, -1), false)


func _drop_everything(hand: TableHand) -> void:
	board.release(hand.id)
	if _models.has(hand.id):
		_models[hand.id].queue_free()
		_models.erase(hand.id)
		ghost.clear()
	_held.erase(hand.id)


func _take_piece(hand: TableHand, item: Dictionary) -> bool:
	if _sim.is_over():
		return false
	item.def = tray.def_at(item.index)
	if _sim.money < item.def.cost:
		_show_message(Texts.refusal(&"no_money"), tray.piece_position(item.index) + Vector3.UP * 0.08)
		return false
	selected = null
	ghost.clear()
	var model := Tray.create_piece(item.def)
	add_child(model)
	model.scale = Vector3.ONE * TableBoard.CELL * board.scale.x
	_models[hand.id] = model
	item.aim = PlacementAim.new(_sim, item.def)
	model.global_position = _piece_place(hand, item)
	return true


func _place_piece(hand: TableHand, item: Dictionary) -> void:
	var place := _hover_cells(hand, item)
	if not _is_over_board(place, HOLD_HEIGHT):
		return
	var cell: Vector2i = item.aim.released_cell(Time.get_ticks_msec())
	# Não abre a placa do herói: ela taparia a placa de trás a cada peça colocada.
	if _apply(Commands.PlaceUnit.new(item.def, cell), board.from_cells(Vector3(place.x, 5, place.z))):
		hand.buzz()


func _show_ghost(hand: TableHand, item: Dictionary) -> void:
	var place := _hover_cells(hand, item)
	if not _is_over_board(place, HOLD_HEIGHT):
		ghost.clear()
		item.aim.reset()
		return
	item.aim.update(Vector2(place.x, place.z), Time.get_ticks_msec())
	ghost.show_placement(item.def, item.aim.cell, item.aim.is_allowed())


## Onde a peça está sobre o mapa, em casas: embaixo da mão ou, se a mão não está sobre
## a cidade, no fim do raio. Assim dá para alcançar o fundo de uma cidade grande.
func _hover_cells(hand: TableHand, item: Dictionary) -> Vector3:
	if not item.by_ray:
		var under_hand := board.to_cells(hand.point.origin)
		if _is_over_board(under_hand, HOLD_HEIGHT):
			return under_hand
		# Devolver à bandeja cancela, mesmo com a mão apontando para a cidade.
		if tray.nearest(hand.point.origin, RETURN_REACH) >= 0:
			return Vector3.INF
	return _ray_on_board(hand)


func _piece_place(hand: TableHand, item: Dictionary) -> Vector3:
	var in_hand := hand.point.origin + Vector3.DOWN * Tray.PIECE_MIDDLE
	if not item.by_ray and (not item.aim.is_aiming() or _is_over_board(board.to_cells(hand.point.origin), HOLD_HEIGHT)):
		return in_hand
	if item.aim.is_aiming():
		# Flutua sobre a casa escolhida, e não onde o raio treme.
		var center := Vector2(item.aim.cell) + Vector2(item.def.footprint) / 2.0
		return board.from_cells(Vector3(center.x, 1.0, center.y))
	return hand.aim.origin - hand.aim.basis.z.normalized() * 0.35


func _is_over_board(cells: Vector3, height: float) -> bool:
	return cells.is_finite() and TableBoard.AREA.has_point(Vector2(cells.x, cells.z)) and cells.y > -2.0 and cells.y < height


func _cell(cells: Vector3) -> Vector2i:
	return Vector2i(floori(cells.x), floori(cells.z))


## Ponto do chão da cidade sob o raio, em casas, ou Vector3.INF.
func _ray_on_board(hand: TableHand) -> Vector3:
	var hit: Variant = Plane(Vector3.UP, board.position.y).intersects_ray(hand.aim.origin, -hand.aim.basis.z)
	return Vector3.INF if hit == null else board.to_cells(hit)


func _distance_to_ray(point: Vector3, from: Vector3, direction: Vector3) -> float:
	var along := maxf(0.0, (point - from).dot(direction))
	return point.distance_to(from + direction * along)


func _ray_end(hand: TableHand, item: Dictionary) -> Vector3:
	if item.kind == &"panel":
		var plane := Plane(item.panel.global_basis.z.normalized(), item.panel.global_position)
		var hit: Variant = plane.intersects_ray(hand.aim.origin, -hand.aim.basis.z)
		return Vector3.INF if hit == null else hit
	if item.kind == &"piece" and _held.has(hand.id):
		var target := _hover_cells(hand, item)
		var by_hand: bool = not item.by_ray and _is_over_board(board.to_cells(hand.point.origin), HOLD_HEIGHT)
		return board.from_cells(target) if _is_over_board(target, HOLD_HEIGHT) and not by_hand else Vector3.INF
	if not item.get("by_ray", false):
		return Vector3.INF
	if item.kind == &"handle":
		return board.handle_position()
	if item.kind == &"piece":
		return tray.piece_position(item.index)
	var ground := _ray_on_board(hand)
	return board.from_cells(ground) if _is_over_board(ground, HOLD_HEIGHT) else Vector3.INF


func _buy_upgrade(path: int) -> void:
	if selected != null:
		_apply(Commands.BuyUpgrade.new(selected.id, path), unit_panel.global_position)


func _sell_selected() -> void:
	if selected != null and _apply(Commands.SellUnit.new(selected.id), unit_panel.global_position):
		selected = null


func _apply(command: Commands.Command, where: Vector3) -> bool:
	var result := _sim.apply(command)
	if not result.ok:
		_show_message(Texts.refusal(result.reason), where)
	return result.ok


func _show_message(text: String, where: Vector3) -> void:
	_message.text = text
	_message.position = where
	_message_left = MESSAGE_SECONDS


func _build_light() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0, 0, 0, 0) # transparente: deixa ver a sala
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.6, 0.62, 0.72)
	environment.ambient_light_energy = 0.8
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -35, 0)
	light.light_color = Color(0.95, 0.93, 1.0)
	light.light_energy = 1.1
	light.shadow_enabled = true
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	light.directional_shadow_max_distance = 3.0
	light.shadow_bias = 0.02
	light.shadow_normal_bias = 0.5
	add_child(light)
