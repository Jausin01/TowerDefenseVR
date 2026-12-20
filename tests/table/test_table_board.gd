extends GutTest

var board: TableBoard


func before_each() -> void:
	board = TableBoard.new()
	add_child_autofree(board)


func _hand(pos: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), pos)


func test_appears_in_front_of_the_head_and_below_the_eyes() -> void:
	var head := Transform3D(Basis(Vector3.UP, PI / 2) * Basis(Vector3.RIGHT, -0.5), Vector3(1, 1.6, 2))
	board.place_in_front(head)
	var offset := board.position - head.origin
	assert_lt(offset.x, -0.4, "a cabeça olha para -X")
	assert_almost_eq(offset.z, 0.0, 0.001)
	assert_between(offset.y, -0.8, -0.3)
	assert_almost_eq(board.basis.y.normalized(), Vector3.UP, Vector3.ONE * 0.001, "nivelada mesmo olhando para baixo")
	assert_almost_eq(board.basis.z.normalized(), Vector3.RIGHT, Vector3.ONE * 0.001, "lado da bandeja virado para o jogador")


func test_one_hand_moves_and_turns() -> void:
	board.grab(0, _hand(Vector3(0, 1, 0.5)))
	board.drag(0, _hand(Vector3(0.2, 1.1, 0.5)))
	assert_almost_eq(board.position, Vector3(0.2, 0.1, 0), Vector3.ONE * 0.001)
	board.drag(0, _hand(Vector3(0, 1, 0.5), PI / 2))
	assert_almost_eq(board.position, Vector3(-0.5, 0, 0.5), Vector3.ONE * 0.001, "gira em torno da mão")


func test_tilting_the_hand_never_tilts_the_city() -> void:
	board.grab(0, _hand(Vector3(0, 1, 0.5)))
	board.drag(0, Transform3D(Basis(Vector3.RIGHT, 0.8) * Basis(Vector3.BACK, 0.4), Vector3(0, 1, 0.5)))
	assert_almost_eq(board.basis.y.normalized(), Vector3.UP, Vector3.ONE * 0.001)


func test_two_hands_resize_within_limits() -> void:
	board.grab(0, _hand(Vector3(-0.2, 1, 0)))
	board.grab(1, _hand(Vector3(0.2, 1, 0)))
	var before := board.width()
	board.drag(0, _hand(Vector3(-0.25, 1, 0)))
	board.drag(1, _hand(Vector3(0.25, 1, 0)))
	assert_almost_eq(board.width(), before * 1.25, 0.001)
	board.drag(0, _hand(Vector3(-3, 1, 0)))
	board.drag(1, _hand(Vector3(3, 1, 0)))
	assert_almost_eq(board.width(), TableBoard.MAX_WIDTH, 0.001)
	board.drag(0, _hand(Vector3(-0.01, 1, 0)))
	board.drag(1, _hand(Vector3(0.01, 1, 0)))
	assert_almost_eq(board.width(), TableBoard.MIN_WIDTH, 0.001)


func test_letting_go_with_one_hand_does_not_jump() -> void:
	board.grab(0, _hand(Vector3(-0.2, 1, 0)))
	board.grab(1, _hand(Vector3(0.2, 1, 0)))
	board.drag(1, _hand(Vector3(0.3, 1, 0.1)))
	var before := board.transform
	board.release(0)
	board.drag(1, _hand(Vector3(0.3, 1, 0.1)))
	assert_almost_eq(board.position, before.origin, Vector3.ONE * 0.001)
	board.release(1)
	board.drag(1, _hand(Vector3(2, 2, 2)))
	assert_almost_eq(board.position, before.origin, Vector3.ONE * 0.001, "solta, não segue mais")


func test_cells_and_world_agree() -> void:
	board.position = Vector3(1, 0.8, -2)
	board.rotation.y = 0.7
	for cell in [Vector3(0, 0, 0), Vector3(39, 2, 23)]:
		assert_almost_eq(board.to_cells(board.from_cells(cell)), cell, Vector3.ONE * 0.01)
