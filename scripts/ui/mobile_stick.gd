extends Panel

signal moved(direction: Vector2)

var finger := -1
var knob: Control

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.index == finger and not event.pressed:
			reset()
			get_viewport().set_input_as_handled()
		elif finger < 0 and event.pressed and get_global_rect().has_point(event.position):
			finger = event.index
			aim(event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == finger:
		aim(event.position)
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		reset()

func aim(point: Vector2) -> void:
	var local := get_global_transform_with_canvas().affine_inverse() * point
	var radius := size.x * .35
	var offset := (local-size*.5).limit_length(radius)
	knob.position = (size-knob.size)*.5+offset
	var direction := offset / radius
	moved.emit(direction if direction.length() >= .12 else Vector2.ZERO)

func reset() -> void:
	finger = -1
	if is_instance_valid(knob):
		knob.position = (size-knob.size)*.5
	moved.emit(Vector2.ZERO)
