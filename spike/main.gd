extends Node3D
## Teste descartável (Task 0): painel <-> imersivo, e se o app segue rodando sem foco.
## Cada segundo vai uma linha "SPIKE" para o log, para conferir pelo adb logcat.

const MODE_SPATIAL := 0 # OpenXRHybridApp.HYBRID_MODE_SPATIAL
const MODE_PANEL := 1 # OpenXRHybridApp.HYBRID_MODE_PANEL

var counter := 0.0
var focused := true
var max_gap := 0.0
var frames := 0
var last_second := -1
var last_usec := 0
var immersive := false
var switching := false
var hybrid: Object # singleton do plugin; null se o plugin não estiver instalado
var cube: MeshInstance3D
var label_2d: Label
var label_3d: Label3D


func _ready() -> void:
	if Engine.has_singleton(&"OpenXRHybridApp"):
		hybrid = Engine.get_singleton(&"OpenXRHybridApp")
		var data = JSON.parse_string(hybrid.get_launch_data()) if hybrid.get_launch_data() != "" else null
		if data is Dictionary:
			counter = float(data.get("counter", 0.0))
	last_usec = Time.get_ticks_usec()
	last_second = int(counter)

	var xr := XRServer.find_interface("OpenXR")
	immersive = xr != null and xr.is_initialized()
	_build_world()
	if immersive:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		get_viewport().use_xr = true
		_build_immersive()
	else:
		_build_panel()
	print("SPIKE start immersive=%s plugin=%s mode=%s counter=%.1f" % [
		immersive, hybrid != null, hybrid.get_mode() if hybrid else "-", counter])


func _process(delta: float) -> void:
	# Tempo real, sem o limite de delta da engine: uma pausa aparece como max_gap alto.
	var now := Time.get_ticks_usec()
	max_gap = maxf(max_gap, (now - last_usec) / 1_000_000.0)
	last_usec = now
	frames += 1
	counter += delta
	cube.rotate_y(delta * 1.5)
	var text := "Contador: %d" % int(counter)
	if immersive:
		label_3d.text = text + "\nAperte o gatilho para voltar ao painel"
	else:
		label_2d.text = "%s\nFoco: %s" % [text, "sim" if focused else "NÃO"]
	if int(counter) != last_second:
		last_second = int(counter)
		print("SPIKE t=%d immersive=%s focus=%s fps=%d max_gap=%.2f" % [
			last_second, immersive, focused, frames, max_gap])
		frames = 0
		max_gap = 0.0


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			focused = false
			print("SPIKE focus_out")
		NOTIFICATION_APPLICATION_FOCUS_IN:
			focused = true
			print("SPIKE focus_in")
		NOTIFICATION_APPLICATION_PAUSED:
			print("SPIKE app_paused")
		NOTIFICATION_APPLICATION_RESUMED:
			print("SPIKE app_resumed")


func _switch_mode() -> void:
	if switching:
		return
	if hybrid == null:
		print("SPIKE sem plugin: troca de modo indisponível")
		return
	switching = true
	var target := MODE_PANEL if immersive else MODE_SPATIAL
	var ok: bool = hybrid.switch_mode(target, JSON.stringify({"counter": counter}))
	print("SPIKE switch target=%d ok=%s counter=%.1f" % [target, ok, counter])
	if not ok:
		switching = false


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("17131c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("6b6478")
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, -30, 0)
	add_child(light)

	cube = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("d9452b")
	mesh.material = material
	cube.mesh = mesh
	cube.position = Vector3(0, 1.3, -1.8)
	add_child(cube)


func _build_panel() -> void:
	var camera := Camera3D.new()
	camera.position = Vector3(0, 1.5, 0)
	add_child(camera)
	camera.make_current()

	var layer := CanvasLayer.new()
	add_child(layer)
	label_2d = Label.new()
	label_2d.position = Vector2(40, 30)
	label_2d.add_theme_font_size_override("font_size", 48)
	layer.add_child(label_2d)

	var button := Button.new()
	button.text = "Entrar em VR"
	button.custom_minimum_size = Vector2(420, 110)
	button.add_theme_font_size_override("font_size", 44)
	button.position = Vector2(40, 640)
	button.pressed.connect(_switch_mode)
	layer.add_child(button)


func _build_immersive() -> void:
	var origin := XROrigin3D.new()
	add_child(origin)
	origin.add_child(XRCamera3D.new())
	for tracker in [&"left_hand", &"right_hand"]:
		var controller := XRController3D.new()
		controller.tracker = tracker
		controller.button_pressed.connect(_on_controller_button)
		origin.add_child(controller)
		var hand := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.03
		ball.height = 0.06
		hand.mesh = ball
		controller.add_child(hand)

	label_3d = Label3D.new()
	label_3d.position = Vector3(0, 2.0, -1.8)
	label_3d.pixel_size = 0.003
	label_3d.font_size = 48
	add_child(label_3d)


func _on_controller_button(action: String) -> void:
	if action == "trigger_click":
		_switch_mode()
