class_name MineFinger
extends RefCounted
## Tells what your finger does: a tap, holding, a quick flick, or slowly looking around.

signal tapped
signal pressed
## The end of holding.
signal let_go
## A flick, and where it started on the screen: x and y are -1, 0 or 1. Up and down can lean to a side, sideways never leans.
signal flicked(way: Vector2i, from: Vector2)

enum State { UP, WAITING, HOLDING, LOOKING, DONE }

## A finger that stays this long without moving starts digging, in seconds. Shorter is a tap.
const HOLD_FROM := 0.18
## A finger that rolls no more than this is still on its place, in art pixels.
const ROOM := 9.0
## A flick goes this far within this time. A slower finger looks around.
const FLICK := 13.0  # art pixels
## While holding, only a clear one counts.
const FLICK_HOLDING := 22.0
const FLICK_WITHIN := 0.2  # seconds
## Letting go this soon after a slower swipe still makes it a flick.
const SHORT_SWIPE := 0.4
## While you hold, you can flick too, without letting go first: only the last moment counts. After a flick
## you go on holding once your finger rests this long.
const MOMENT := 0.15
## A slow frame counts for no more than this, so it is never taken for holding.
const LONGEST_FRAME := 0.05
## Sideways has to be this much more than up or down.
const FLAT := 1.5
## This much sideways, as a share of up or down, leans to a side.
const LEANS := 0.35

var state := State.UP
## In pixels of the screen.
var at := Vector2.ZERO

var _pressed_at := Vector2.ZERO
var _down_for := 0.0
var _moved := false
var _moment := 0.0


## pixel: the size of one art pixel.
func read(event: InputEvent, pixel: float) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		at = button.position
		if button.pressed:
			state = State.WAITING
			_pressed_at = at
			_down_for = 0.0
			_moved = false
			pressed.emit()
			return
		var was := state
		state = State.UP
		if was == State.WAITING:
			if _moved:
				flicked.emit(way_of(at - _pressed_at), _pressed_at)
			else:
				tapped.emit()
		elif was == State.HOLDING:
			let_go.emit()
		elif was == State.LOOKING and _down_for < SHORT_SWIPE and at.distance_to(_pressed_at) > FLICK * pixel:
			flicked.emit(way_of(at - _pressed_at), _pressed_at)
	var motion := event as InputEventMouseMotion
	if motion and state != State.UP:
		at = motion.position
		var far := at.distance_to(_pressed_at)
		_moved = _moved or far > ROOM * pixel
		if state in [State.WAITING, State.HOLDING] and far > (FLICK if state == State.WAITING else FLICK_HOLDING) * pixel:
			state = State.DONE
			_moment = 0.0
			flicked.emit(way_of(at - _pressed_at), _pressed_at)


func pass_time(delta: float) -> void:
	_down_for += minf(delta, LONGEST_FRAME)
	if state in [State.HOLDING, State.DONE]:
		_moment += minf(delta, LONGEST_FRAME)
		if _moment >= MOMENT:
			var rested := at.distance_to(_pressed_at) < 1.0
			_moment = 0.0
			_pressed_at = at
			if state == State.DONE and rested:
				state = State.HOLDING
	if state != State.WAITING:
		return
	if _moved and _down_for >= FLICK_WITHIN:
		state = State.LOOKING
	elif not _moved and _down_for >= HOLD_FROM:
		state = State.HOLDING


static func way_of(moved: Vector2) -> Vector2i:
	if absf(moved.x) > absf(moved.y) * FLAT:
		return Vector2i(signi(roundi(moved.x)), 0)
	var side := signi(roundi(moved.x)) if absf(moved.x) > absf(moved.y) * LEANS else 0
	return Vector2i(side, -1 if moved.y < 0.0 else 1)
