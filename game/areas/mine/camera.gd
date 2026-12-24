class_name MineCamera
extends RefCounted
## Where the mine's view looks: it follows you down, shakes, and lets you look around.

const BLOCK := PixelSize.BLOCK
const FOLLOWS := 7.0  # higher follows faster
const LOOK_ABOVE := 6  # rows
const LOOK_BELOW := 4

## The top of the view, in art pixels of the mine.
var top := 0.0

var _looked_away := 0.0
var _glide := FingerDrag.new()
var _shake := 0.0
var _shake_size := 0.0


func read(event: InputEvent) -> void:
	_glide.read(event)


func look_back() -> void:
	_looked_away = 0.0


func shake_by(pixels: float, seconds: float) -> void:
	_shake_size = maxf(pixels, _shake_size if _shake > 0.0 else 0.0)
	_shake = maxf(seconds, _shake)


## goal: where it wants to be. floor_row: how far down you can look. stays: you can't look around now.
func pass_time(delta: float, goal: float, finger: MineFinger.State, floor_row: int, screen: Vector2, pixel: float, stays: bool) -> void:
	_shake = maxf(0.0, _shake - delta)
	var moved := _glide.take(delta)
	if finger == MineFinger.State.LOOKING or (finger == MineFinger.State.UP and _looked_away != 0.0):
		_looked_away -= moved.y / pixel
	else:
		_glide.stop()
	if stays:
		_looked_away = 0.0
	var highest := -LOOK_ABOVE * BLOCK - goal
	var lowest := maxf(0.0, (floor_row + LOOK_BELOW) * BLOCK - screen.y / pixel * 0.7 - goal)
	_looked_away = clampf(_looked_away, minf(0.0, highest), lowest)
	if finger == MineFinger.State.LOOKING and not stays:
		top = goal + _looked_away
	else:
		top = lerpf(top, goal + _looked_away, 1.0 - exp(-FOLLOWS * delta))


## How far it is shaken right now.
func shaken() -> Vector2i:
	if _shake <= 0.0:
		return Vector2i.ZERO
	var most := ceili(_shake_size * minf(1.0, _shake / 0.12))
	return Vector2i(randi_range(-most, most) / 2, randi_range(-most, most))
