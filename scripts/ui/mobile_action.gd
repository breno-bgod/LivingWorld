extends Button

var finger := -1

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or disabled:
		return
	# Godot also sends an emulated mouse event for the first finger.
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		if get_global_rect().has_point(event.position):
			get_viewport().set_input_as_handled()
		return
	if not event is InputEventScreenTouch:
		return
	if event.pressed and finger == -1 and get_global_rect().has_point(event.position):
		finger = event.index
		get_viewport().set_input_as_handled()
		# Fase 9.1: segurar precisa funcionar no toque (bloqueio Souls).
		button_down.emit()
	elif not event.pressed and finger == event.index:
		finger = -1
		get_viewport().set_input_as_handled()
		button_up.emit()
		if not event.canceled and get_global_rect().has_point(event.position):
			pressed.emit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_VISIBILITY_CHANGED:
		finger = -1
