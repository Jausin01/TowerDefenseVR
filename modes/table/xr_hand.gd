class_name XrHand
extends Node3D
## Liga uma mão ou controle de verdade a uma TableHand. Filho do XROrigin3D.

const PRESS := 0.75
const RELEASE := 0.45
## Tempo sem rastreio até soltar o que a mão segurava.
const LOST_SECONDS := 0.7

var _hand: TableHand
var _side: String
var _grip := XRController3D.new()
var _aim := XRController3D.new()
var _lost := 0.0


func _init(hand: TableHand, side: String) -> void:
	_hand = hand
	_side = side
	_grip.tracker = side + "_hand"
	_grip.pose = &"grip"
	_aim.tracker = side + "_hand"
	_aim.pose = &"aim"
	add_child(_grip)
	add_child(_aim)
	hand.buzzed.connect(func() -> void: _grip.trigger_haptic_pulse("haptic", 0.0, 0.5, 0.05, 0.0))


func _process(delta: float) -> void:
	var fingers := XRServer.get_tracker("/user/hand_tracker/" + _side) as XRHandTracker
	var uses_hand := fingers != null and fingers.has_tracking_data \
		and fingers.hand_tracking_source != XRHandTracker.HAND_TRACKING_SOURCE_CONTROLLER
	if not uses_hand and not _grip.get_has_tracking_data():
		_lost += delta
		if _lost > LOST_SECONDS:
			_hand.lose()
		return
	_lost = 0.0
	var value := _grip.get_float("trigger")
	var is_pressed := value > (RELEASE if _hand.is_pressed else PRESS)
	var aim := _aim.global_transform
	if not uses_hand:
		# A ponta útil do controle fica um pouco à frente dele.
		var tip := aim.origin - aim.basis.z * 0.04
		_hand.feed(Transform3D(_grip.global_basis, tip), aim, is_pressed)
		return
	var index := _joint(fingers, XRHandTracker.HAND_JOINT_INDEX_FINGER_TIP)
	var thumb := _joint(fingers, XRHandTracker.HAND_JOINT_THUMB_TIP)
	var palm := _joint(fingers, XRHandTracker.HAND_JOINT_PALM)
	if not _aim.get_has_tracking_data():
		aim = Transform3D(palm.basis, index.origin)
	_hand.feed(Transform3D(palm.basis, (index.origin + thumb.origin) / 2.0), aim, is_pressed, index.origin)


func _joint(fingers: XRHandTracker, joint: XRHandTracker.HandJoint) -> Transform3D:
	return global_transform * fingers.get_hand_joint_transform(joint)
