class_name WorkshopSmith
extends RefCounted
## You in the Workshop: you walk between the Furnace and the Anvil, hammer while something is forged, and hold up
## what you made.

signal struck

const SPEED := 60.0  # art pixels in a second
const STEP := 9.0
const SWING_EVERY := 0.95
const HITS_AT := 0.62  # share of a swing
const RAISED := deg_to_rad(-75.0)
const DOWN := deg_to_rad(80.0)
const RESTS := deg_to_rad(25.0)

var feet := Vector2.ZERO
var hammers := false

var _goal := 0.0
var _looks_right := false
var _faces_right := true
var _swing := 0.0
var _time := 0.0
var _bodies: Dictionary[bool, ImageTexture] = {}


## Your body, with the armour you have.
func dress(gear: Gear) -> void:
	for right: bool in [false, true]:
		_bodies[right] = Outline.around(WorkerPicture.you("right" if right else "left", gear), Color.BLACK)


## Stands here at once.
func put(at: Vector2) -> void:
	feet = at
	_goal = at.x


## Walks there, and then looks to that side.
func go_to(x: float, looks_right: bool) -> void:
	_goal = x
	_looks_right = looks_right


func is_there() -> bool:
	return feet.x == _goal


## speed: how many times as fast you walk.
func pass_time(delta: float, speed := 1.0) -> void:
	_time = fmod(_time + delta, 60.0)
	if not is_there():
		_faces_right = _goal > feet.x
		feet.x = move_toward(feet.x, _goal, SPEED * speed * delta)
		_swing = 0.0
		return
	_faces_right = _looks_right
	if not hammers:
		_swing = 0.0
		return
	var before := _swing
	_swing += delta / SWING_EVERY
	if before < HITS_AT and _swing >= HITS_AT:
		struck.emit()
	_swing = fmod(_swing, 1.0)


func draw(on: CanvasItem, floor_y: float) -> void:
	var body := _bodies[_faces_right]
	var hop := 0.0 if is_there() else roundf(absf(sin((_goal - feet.x) / STEP * PI)) * 3.0)
	var breath := roundf(0.5 + 0.5 * sin(_time * 2.6)) if is_there() and not hammers else 0.0
	var at := Vector2(roundf(feet.x), floor_y - hop)
	var size := body.get_size() + Vector2(breath, -breath)
	on.draw_texture_rect(body, Rect2(at - Vector2(floorf(size.x / 2.0), size.y - 1.0), size), false)
	var side := 1.0 if _faces_right else -1.0
	var hammer := Art.picture("hammer")
	on.draw_set_transform(at + Vector2(8.0 * side, -8.0 + breath), _turn() * side, Vector2(side, 1.0))
	on.draw_texture(hammer, Vector2(-6.0, 2.0 - hammer.get_height()))
	on.draw_set_transform(Vector2.ZERO)


## Slowly up, fast down, and a short bounce on the metal.
func _turn() -> float:
	if not hammers or not is_there():
		return RESTS
	if _swing < 0.45:
		return lerpf(RESTS, RAISED, sin(_swing / 0.45 * PI / 2.0))
	if _swing < HITS_AT:
		return lerpf(RAISED, DOWN, pow((_swing - 0.45) / (HITS_AT - 0.45), 2.0))
	return lerpf(DOWN, RESTS, (_swing - HITS_AT) / (1.0 - HITS_AT))
