class_name HeroModel
extends Node3D
## Um herói com modelo 3D e animações. O arquivo precisa ter: parado, pronto, arremesso e panico.

const SCALE := 1.6
## Topo da cabeça, já em escala.
const HEIGHT := 3.4
## Altura de onde sai o ataque, já em escala.
const THROW_HEIGHT := 2.1
## Quanto espera com a arma erguida antes de relaxar.
const READY_SECONDS := 1.2
const BLEND := 0.15

## Um material por modelo, para todas as cópias.
static var _materials: Dictionary[PackedScene, ShaderMaterial] = {}

## 0 congela, 2 toca no dobro da velocidade.
var time_scale := 1.0

var _player: AnimationPlayer
var _ready_left := 0.0
var _panicking := false


func _init(scene: PackedScene) -> void:
	var body := scene.instantiate()
	body.scale = Vector3.ONE * SCALE
	add_child(body)
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _material(scene, mesh)
	_player = body.find_children("*", "AnimationPlayer", true, false)[0]
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for loop in [&"parado", &"pronto", &"panico"]:
		_player.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
	_player.play(&"parado")
	# Cada um começa em um ponto, para não respirarem todos juntos.
	_player.seek(randf() * length(&"parado"), true)


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	delta *= time_scale
	if delta <= 0.0:
		return
	_player.advance(delta)
	if current() == &"pronto":
		_ready_left -= delta
		if _ready_left <= 0.0:
			_player.play(&"parado", BLEND * 2.0)


func attack() -> void:
	if _panicking:
		return
	_ready_left = READY_SECONDS
	_player.stop(true)
	# O golpe já aconteceu na simulação: a transição tem de ser curta.
	_player.play(&"arremesso", 0.03)
	_player.queue(&"pronto")


func set_panicking(value: bool) -> void:
	if value == _panicking:
		return
	_panicking = value
	_player.clear_queue()
	_player.play(&"panico" if value else &"parado", BLEND)


func current() -> StringName:
	return _player.current_animation


func length(animation: StringName) -> float:
	return _player.get_animation(animation).length


static func _material(scene: PackedScene, mesh: MeshInstance3D) -> ShaderMaterial:
	if not _materials.has(scene):
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://modes/shared/toon.gdshader")
		paint.set_shader_parameter(&"paint", (mesh.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
		var outline := ShaderMaterial.new()
		outline.shader = preload("res://modes/shared/outline.gdshader")
		paint.next_pass = outline
		_materials[scene] = paint
	return _materials[scene]
