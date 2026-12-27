class_name FingerDrag
extends RefCounted
## Turns a finger on the screen into movement that glides on for a moment after letting go.

## The share of its speed a glide keeps after one second.
const GLIDE_LEFT := 0.02
const SLOWEST := 4.0
## A finger that rested this long before letting go doesn't start a glide, in seconds.
const REST := 0.08

var _held := false
var _moved := Vector2.ZERO
var _speed := Vector2.ZERO
var _still_for := 0.0


func read(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		_held = button.pressed
		if button.pressed:
			_speed = Vector2.ZERO
			_still_for = 0.0
		elif _still_for > REST:
			_speed = Vector2.ZERO
	var motion := event as InputEventMouseMotion
	if motion and _held:
		_moved += motion.relative


## How far things moved since the last call, in the same unit as the events.
func take(delta: float) -> Vector2:
	if _held:
		var moved := _moved
		_moved = Vector2.ZERO
		_still_for = 0.0 if moved != Vector2.ZERO else _still_for + delta
		if moved != Vector2.ZERO and delta > 0.0:
			_speed = _speed.lerp(moved / delta, 0.4)
		return moved
	var rest := _moved
	_moved = Vector2.ZERO
	_speed *= pow(GLIDE_LEFT, delta)
	if _speed.length() < SLOWEST:
		_speed = Vector2.ZERO
	return rest + _speed * delta


func is_held() -> bool:
	return _held


func stop() -> void:
	_speed = Vector2.ZERO
