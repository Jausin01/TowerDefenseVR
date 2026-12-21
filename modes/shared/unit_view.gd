class_name UnitView
extends Node3D
## Um herói no mapa, com modelo animado ou, enquanto não tem, formas simples, e com barra de coragem e aviso de pânico.

const BAR_WIDTH := 1.6
## Radianos por segundo ao virar para o alvo.
const TURN_SPEED := 14.0
## Intervalo entre badaladas, em segundos do jogo.
const TOLL_SECONDS := 2.0

## Nulo enquanto o herói ainda usa formas simples.
var model: HeroModel

var _body := Node3D.new()
var _bar := Node3D.new()
var _fill: MeshInstance3D
var _alert: Label3D
var _heading := 0.0
## Distância à frente e altura de onde sai o ataque.
var _muzzle := Vector2(0.0, 1.1)
var _next_toll := 0


func setup(unit: UnitState) -> void:
	position = Vector3(unit.center().x, 0.05, unit.center().y)
	add_child(_body)
	model = build_body(_body, unit.def)
	if model != null:
		_muzzle = unit.def.muzzle
	_build_bar()


## time_scale: 0 com o jogo parado, 2 com o tempo em dobro.
func update(unit: UnitState, camera_basis: Basis, time_scale: float) -> void:
	_bar.basis = camera_basis
	var ratio := clampf(unit.courage / unit.stat_max_courage(), 0.0, 1.0)
	# Cheia não diz nada: esconder mantém o campo limpo.
	_bar.visible = ratio < 0.995
	_fill.visible = ratio > 0.0
	_fill.scale.x = maxf(ratio, 0.001)
	_fill.position.x = -BAR_WIDTH * (1.0 - ratio) / 2.0
	(_fill.material_override as StandardMaterial3D).albedo_color = Look.BLOOD.lerp(Color("6fb7e8"), ratio)
	_alert.visible = unit.is_panicking()
	_body.rotation.y = rotate_toward(_body.rotation.y, _heading, TURN_SPEED * time_scale * get_process_delta_time())
	if model != null:
		model.time_scale = time_scale
		model.set_panicking(unit.is_panicking())
		return
	# Em pânico o herói treme, para ser notado sem olhar a barra.
	_body.position.x = sin(Time.get_ticks_msec() * 0.06) * 0.08 if unit.is_panicking() else 0.0


func attack(target: Vector2) -> void:
	var delta := target - Vector2(position.x, position.z)
	if delta.length_squared() > 0.01:
		_heading = atan2(delta.x, delta.y)
	if model != null:
		model.attack()


## O sino toca quando há alguém recebendo coragem dele (a mesma regra do CourageSystem).
static func should_toll(unit: UnitState, units: Array[UnitState]) -> bool:
	if unit.is_panicking() or unit.stat_support_courage() <= 0.0:
		return false
	return units.any(func(other: UnitState) -> bool:
		var helped := other != unit and not other.is_panicking() and other.courage < other.stat_max_courage()
		return helped and other.center().distance_to(unit.center()) <= unit.stat_support_radius())


## Dá uma badalada, se a anterior já terminou. Devolve se tocou.
func toll(tick: int) -> bool:
	if tick < _next_toll:
		return false
	_next_toll = tick + ceili(TOLL_SECONDS * SimTypes.TICK_RATE)
	if model != null:
		model.attack()
	return true


## De onde sai o ataque, já apontado para o alvo, sem esperar o herói terminar de virar.
func attack_origin(target: Vector2) -> Vector3:
	var center := Vector2(position.x, position.z)
	var delta := target - center
	# Alvo colado: a chama não pode nascer depois dele.
	var at := center + delta.limit_length(minf(_muzzle.x, delta.length() * 0.5))
	return Vector3(at.x, _muzzle.y, at.y)


## Usado também para as peças da bandeja.
static func build_body(body: Node3D, def: UnitClassDef) -> HeroModel:
	if def.model != null:
		# Pedra clara: o Padre é escuro e sumiria em uma base escura.
		Look.add(body, Look.cylinder(0.95, 0.88, 0.1), Color("8d8578"))
		var hero := HeroModel.new(def.model)
		hero.position.y = 0.05
		body.add_child(hero)
		return hero
	var color: Color = Look.UNITS.get(def.id, Look.BONE)
	Look.add(body, Look.cylinder(0.95, 0.95, 0.08), color.darkened(0.45))
	Look.add(body, Look.cylinder(0.62, 0.34, 1.3), color, Vector3(0, 0.7, 0))
	Look.add(body, Look.sphere(0.3), Color("c9a088"), Vector3(0, 1.6, 0))
	return null


func _build_bar() -> void:
	add_child(_bar)
	_bar.position = Vector3(0, HeroModel.HEIGHT + 0.3 if model != null else 2.7, 0)
	var quad := QuadMesh.new()
	quad.size = Vector2(BAR_WIDTH + 0.12, 0.3)
	Look.add(_bar, quad, Color("0d0b10"), Vector3.ZERO, true)
	quad = QuadMesh.new()
	quad.size = Vector2(BAR_WIDTH, 0.18)
	_fill = Look.add(_bar, quad, Look.BONE, Vector3(0, 0, 0.02), true)
	_alert = Label3D.new()
	_alert.text = "!"
	_alert.font_size = 160
	_alert.pixel_size = 0.01
	_alert.outline_size = 40
	_alert.modulate = Look.BLOOD
	_alert.position = Vector3(0, 0.9, 0.05)
	_bar.add_child(_alert)
