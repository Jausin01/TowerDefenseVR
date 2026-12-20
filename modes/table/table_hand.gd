class_name TableHand
extends RefCounted
## O que o modo mesa sabe de uma mão, venha ela da pinça, do controle ou de um teste.

signal moved
signal pressed
signal released
## A mão sumiu enquanto segurava algo.
signal cancelled
signal buzzed

var id: int
## Onde a mão pega.
var point := Transform3D.IDENTITY
## Para onde aponta (-Z).
var aim := Transform3D.IDENTITY
## Ponta do dedo, para tocar botões.
var finger := Vector3.ZERO
var is_pressed := false
var is_active := false


func _init(p_id: int) -> void:
	id = p_id


func feed(p_point: Transform3D, p_aim: Transform3D, p_pressed: bool, p_finger := Vector3.INF) -> void:
	is_active = true
	point = p_point
	aim = p_aim
	finger = p_finger if p_finger.is_finite() else p_point.origin
	moved.emit()
	if p_pressed == is_pressed:
		return
	is_pressed = p_pressed
	if is_pressed:
		pressed.emit()
	else:
		released.emit()


func lose() -> void:
	is_active = false
	if is_pressed:
		is_pressed = false
		cancelled.emit()


## Vibra o controle, se houver.
func buzz() -> void:
	buzzed.emit()
