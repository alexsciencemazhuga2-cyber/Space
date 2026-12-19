class_name VirtualJoystick
extends Control
## Виртуальный джойстик для сенсорного управления (палец + мышь для десктопа).

signal moved(value: Vector2)

var value := Vector2.ZERO
var _dragging := false
var _knob := Vector2.ZERO
var base_color := Color(1, 1, 1, 0.12)
var knob_color := Color(1, 1, 1, 0.35)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_knob = size * 0.5


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.45
	draw_circle(center, radius, base_color)
	draw_arc(center, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.25), 2.0)
	draw_circle(_knob, radius * 0.42, knob_color)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_dragging = true
			_update_value(event.position)
		elif _dragging:
			_dragging = false
			_reset()
	elif event is InputEventScreenDrag:
		if _dragging:
			_update_value(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = true
			_update_value(event.position)
		elif _dragging:
			_dragging = false
			_reset()
	elif event is InputEventMouseMotion and _dragging:
		_update_value(event.position)


func _update_value(pos: Vector2) -> void:
	var center := size * 0.5
	var max_radius := minf(size.x, size.y) * 0.45
	value = ((pos - center) / max_radius).limit_length(1.0)
	_knob = center + value * max_radius
	queue_redraw()
	moved.emit(value)


func _reset() -> void:
	value = Vector2.ZERO
	_knob = size * 0.5
	queue_redraw()
	moved.emit(value)
