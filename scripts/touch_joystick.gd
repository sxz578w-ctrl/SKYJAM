extends Control

signal vector_changed(value: Vector2)

var _pointer_index: int = -1
var _vector: Vector2 = Vector2.ZERO
var _radius: float = 62.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(164, 164)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _pointer_index == -1:
			_pointer_index = event.index
			_update_from_position(event.position)
			accept_event()
		elif not event.pressed and event.index == _pointer_index:
			_pointer_index = -1
			_vector = Vector2.ZERO
			vector_changed.emit(_vector)
			queue_redraw()
			accept_event()
	elif event is InputEventScreenDrag and event.index == _pointer_index:
		_update_from_position(event.position)
		accept_event()

func _update_from_position(position: Vector2) -> void:
	var center: Vector2 = size * 0.5
	_vector = ((position - center) / _radius).limit_length(1.0)
	vector_changed.emit(_vector)
	queue_redraw()

func _draw() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = minf(size.x, size.y) * 0.43
	draw_circle(center, radius, Color(0.04, 0.09, 0.15, 0.55))
	draw_arc(center, radius, 0.0, TAU, 48, Color(0.77, 0.89, 0.96, 0.65), 3.0)
	draw_circle(center + _vector * radius * 0.58, radius * 0.34, Color(0.30, 0.78, 0.94, 0.86))
