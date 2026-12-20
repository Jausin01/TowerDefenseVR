extends GutTest

var camera: Camera3D


func before_each() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(800, 600)
	add_child_autofree(viewport)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 30.0 # 600 px = 30 casas, ou 20 px por casa
	camera.position = Vector3(20.5, 50, 12.5)
	camera.rotation_degrees.x = -90
	viewport.add_child(camera)


func test_center_and_neighbour_cells() -> void:
	assert_eq(WindowMode.screen_to_cell(camera, Vector2(400, 300), Vector2i(40, 24)), Vector2i(20, 12))
	assert_eq(WindowMode.screen_to_cell(camera, Vector2(460, 340), Vector2i(40, 24)), Vector2i(23, 14))


func test_outside_the_grid() -> void:
	assert_eq(WindowMode.screen_to_cell(camera, Vector2(400, 5), Vector2i(40, 24)), Vector2i(-1, -1))


func test_ray_that_misses_the_ground() -> void:
	camera.rotation_degrees.x = 0
	assert_eq(WindowMode.screen_to_cell(camera, Vector2(400, 300), Vector2i(40, 24)), Vector2i(-1, -1))
