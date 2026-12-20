class_name Crowd
extends MultiMeshInstance3D
## Muitas cópias de uma mesma malha em um só desenho. Cresce quando precisa.

const START_CAPACITY := 64


static func create(mesh_to_draw: Mesh, color: Color, unshaded := false) -> Crowd:
	var crowd := Crowd.new()
	crowd.multimesh = MultiMesh.new()
	crowd.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	crowd.multimesh.mesh = mesh_to_draw
	crowd.multimesh.instance_count = START_CAPACITY
	crowd.multimesh.visible_instance_count = 0
	crowd.material_override = Look.material(color, unshaded)
	if unshaded:
		crowd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# O mapa cabe inteiro na tela; recalcular limites por quadro não compensa.
	crowd.custom_aabb = AABB(Vector3(-50, -5, -50), Vector3(200, 20, 200))
	return crowd


func show_at(transforms: Array[Transform3D]) -> void:
	if transforms.size() > multimesh.instance_count:
		multimesh.instance_count = nearest_po2(transforms.size())
	for i in transforms.size():
		multimesh.set_instance_transform(i, transforms[i])
	multimesh.visible_instance_count = transforms.size()
