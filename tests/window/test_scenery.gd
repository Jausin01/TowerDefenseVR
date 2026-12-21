extends GutTest
## O cenário é enfeite: não pode cobrir o caminho nem os lugares de construir.


func _cities() -> Array[MapDef]:
	var maps: Array[MapDef] = []
	for mission in Campaign.MISSIONS:
		if mission.map != null:
			maps.append(mission.map)
	return maps


func test_pieces_leave_the_path_and_the_build_areas_free() -> void:
	for map in _cities():
		var path := SimPath.new(map.path_points)
		for piece in Scenery.plan(map):
			if piece.name in [&"portao", &"catedral"]:
				continue # o caminho começa em um e termina no outro
			for area in map.build_areas:
				assert_false(piece.rect.intersects(Rect2(area)), "%s: %s sobre uma área" % [map.id, piece.name])
			var distance := 0.0
			while distance <= path.length():
				if piece.rect.grow(0.95).has_point(path.position_at(distance)):
					fail_test("%s: %s sobre o caminho" % [map.id, piece.name])
					break
				distance += 0.25


func test_pieces_do_not_pile_up_and_stay_on_the_table() -> void:
	for map in _cities():
		var plan := Scenery.plan(map)
		for i in plan.size():
			assert_true(TableBoard.AREA.encloses(plan[i].rect), "%s: %s fora da base" % [map.id, plan[i].name])
			for j in i:
				# Muro e torre se encaixam.
				var wall := plan[i].name in Scenery.WALL and (plan[j].name in Scenery.WALL or plan[j].name == &"catedral")
				if not wall:
					assert_false(plan[i].rect.intersects(plan[j].rect), "%s: %s em %s" % [map.id, plan[i].name, plan[j].name])


func test_tall_pieces_do_not_hide_the_path_from_the_window_camera() -> void:
	for map in _cities():
		var path := SimPath.new(map.path_points)
		for piece in Scenery.plan(map):
			if piece.name in [&"portao", &"catedral", &"tocha"]:
				continue
			var hidden: float = piece.height / tan(WindowMode.PITCH)
			var shadow := Rect2(piece.rect.position - Vector2(0, hidden * 0.85), piece.rect.size + Vector2(0, hidden * 0.85))
			var distance := 0.0
			while distance <= path.length():
				if shadow.has_point(path.position_at(distance)):
					fail_test("%s: %s esconde o caminho" % [map.id, piece.name])
					break
				distance += 0.25
	pass_test("nada esconde")


func test_every_city_has_gate_cathedral_and_houses_and_is_always_the_same() -> void:
	for map in _cities():
		var plan := Scenery.plan(map)
		var count := {}
		for piece in plan:
			count[piece.name] = count.get(piece.name, 0) + 1
		assert_eq(count.get(&"portao"), 1)
		assert_eq(count.get(&"catedral"), 1)
		assert_gt(plan.filter(func(piece: Scenery.Piece) -> bool: return piece.name in Scenery.HOUSES).size(), 9, map.id)
		assert_gt(count.get(&"tocha", 0), 3)
		var again := Scenery.plan(map)
		assert_eq(again.size(), plan.size())
		assert_eq(again[-1].at, plan[-1].at)


func test_only_the_walled_town_has_walls() -> void:
	for map in _cities():
		var walls := Scenery.plan(map).filter(func(piece: Scenery.Piece) -> bool: return piece.name == &"muro").size()
		if map.id == &"city01":
			assert_gt(walls, 25)
		else:
			assert_eq(walls, 0)


func test_the_wall_reaches_the_cathedral_on_both_sides() -> void:
	var plan := Scenery.plan(Campaign.MISSIONS[0].map)
	var church := plan.filter(func(piece: Scenery.Piece) -> bool: return piece.name == &"catedral")[0] as Scenery.Piece
	var touching := plan.filter(func(piece: Scenery.Piece) -> bool: return piece.name == &"muro" and piece.rect.grow(0.05).intersects(church.rect))
	assert_eq(touching.size(), 2)


func test_the_forest_stays_outside_the_board_and_off_the_road() -> void:
	for map in _cities():
		var trees := Scenery.outskirts(map)
		assert_gt(trees.size(), 40)
		for tree in trees:
			assert_false(tree.rect.intersects(TableBoard.AREA))
			assert_false(tree.rect.intersects(Rect2(-60, map.path_points[0].y - 1, 60, 2)))


func test_the_whole_city_is_drawn_at_once() -> void:
	for map in _cities():
		var view := MapView.new()
		add_child_autofree(view)
		view.setup(map)
		var meshes := view.find_children("*", "MeshInstance3D", true, false)
		assert_lt(meshes.size(), 5, "cada malha custa tempo no Quest")
