class_name UnitView
extends Node3D
## Um herói no mapa, com modelo animado ou, enquanto não tem, formas simples, e com barra de coragem e aviso de pânico.

const BAR_WIDTH := 1.6
## Radianos por segundo ao virar para o alvo.
const TURN_SPEED := 14.0

## Nulo enquanto o herói ainda usa formas simples.
var model: HeroModel

var _body := Node3D.new()
var _bar := Node3D.new()
var _fill: MeshInstance3D
var _alert: Label3D
var _heading := 0.0


func setup(unit: UnitState) -> void:
	position = Vector3(unit.center().x, 0.05, unit.center().y)
	add_child(_body)
	model = build_body(_body, unit.def)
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


## Altura de onde sai o ataque.
func throw_height() -> float:
	return HeroModel.THROW_HEIGHT if model != null else 1.1


## Usado também para as peças da bandeja.
static func build_body(body: Node3D, def: UnitClassDef) -> HeroModel:
	if def.model != null:
		# Pedra clara: o Padre é escuro e sumiria em uma base escura.
		Look.add(body, Look.cylinder(0.95, 0.88, 0.1), Color("8d8578"))
		var hero := HeroModel.new(def.model)
		hero.position.y = 0.05
		body.add_child(hero)
		return hero
	var id := def.id
	var color: Color = Look.UNITS.get(id, Look.BONE)
	Look.add(body, Look.cylinder(0.95, 0.95, 0.08), color.darkened(0.45))
	Look.add(body, Look.cylinder(0.62, 0.34, 1.3), color, Vector3(0, 0.7, 0))
	Look.add(body, Look.sphere(0.3), Color("c9a088"), Vector3(0, 1.6, 0))
	match id:
		&"priest":
			Look.add(body, Look.box(Vector3(0.3, 1.2, 0.1)), Look.BONE, Vector3(0, 0.7, 0.5)).rotation.x = -0.2
			Look.add(body, Look.cylinder(0.33, 0.24, 0.22), Color("1d1a22"), Vector3(0, 1.82, -0.02))
			var stake := Look.add(body, Look.cylinder(0.07, 0.0, 0.9), Color("a5723f"), Vector3(0.6, 1.0, 0.35))
			stake.rotation.x = PI / 2
		&"bishop":
			Look.add(body, Look.box(Vector3(0.26, 1.2, 0.1)), Color("8f2320"), Vector3(0, 0.7, 0.5)).rotation.x = -0.2
			Look.add(body, Look.cylinder(0.3, 0.06, 0.75), Look.BONE, Vector3(0, 2.1, 0))
			Look.add(body, Look.cylinder(0.32, 0.14, 0.45), Look.BRASS, Vector3(0.7, 0.75, 0.2))
		&"pyro":
			Look.add(body, Look.cylinder(0.26, 0.26, 0.85), Color("7d1f18"), Vector3(0, 1.0, -0.55))
			Look.add(body, Look.sphere(0.32), Color("1d1a22"), Vector3(0, 1.68, -0.08))
			var nozzle := Look.add(body, Look.cylinder(0.08, 0.17, 1.0), Look.BRASS, Vector3(0.5, 0.95, 0.5))
			nozzle.rotation.x = PI / 2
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
