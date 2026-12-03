extends AnimatableBody3D
## Hinged door. The body's origin is the hinge; press E while looking at it to open / close.

var is_open := false
var closed_rot := 0.0
var open_sign := 1.0
var _tween: Tween


func setup(rot: float, sign_v: float, start_open: bool) -> void:
	closed_rot = rot
	open_sign = sign_v
	is_open = start_open
	rotation.y = _target()


func _target() -> float:
	return closed_rot + (open_sign * deg_to_rad(100.0) if is_open else 0.0)


func interact() -> void:
	is_open = not is_open
	var snd := get_tree().get_first_node_in_group("sound")
	if snd:
		snd.door(global_position, is_open)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "rotation:y", _target(), 0.9)


func hint() -> String:
	return "Close door" if is_open else "Open door"
