class_name Look
## Cores e materiais provisórios. Os modelos finais entram no modo mesa.

const BONE := Color("e9e4d8")
const BRASS := Color("c9a24a")
const BLOOD := Color("d9452b")
const PANEL := Color("1b171e")
const PANEL_LIGHT := Color("2b2530")
const DIM := Color("9a917f")
const GOOD := Color("7fc77a")

const UNITS: Dictionary[StringName, Color] = {
	&"priest": Color("4f7fc4"),
	&"bishop": Color("ece5d4"),
	&"pyro": Color("c9362a"),
}
const ENEMIES: Dictionary[StringName, Color] = {
	&"ghoul": Color("8fa36a"),
	&"risen_ghoul": Color("a77fd0"),
	&"armored_demon": Color("8c2a22"),
	&"necromancer": Color("6a3fa0"),
	&"apparition": Color("a8dcea"),
}


static func material(color: Color, unshaded := false) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = 1.0
	if unshaded:
		result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		result.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return result


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func cylinder(bottom: float, top: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 24
	mesh.rings = 1
	return mesh


static func sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	return mesh


static func ring(radius: float, width := 0.1) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.outer_radius = radius
	mesh.inner_radius = maxf(0.01, radius - width)
	mesh.rings = 48
	mesh.ring_segments = 4
	return mesh


## Cria uma peça já posicionada dentro de parent.
static func add(parent: Node3D, mesh: Mesh, color: Color, position := Vector3.ZERO, unshaded := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material(color, unshaded)
	node.position = position
	# Barras, luzes e efeitos não fazem sombra.
	if unshaded:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
