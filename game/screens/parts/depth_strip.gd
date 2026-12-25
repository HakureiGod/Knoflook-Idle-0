class_name DepthStrip
extends Control
## A small shaft that grows from where you stopped to where you are now, with the metres beside it.

const WIDE := 58.0  # art pixels
const HIGH := 62.0
const SHAFT := 11.0
const TOP := 9.0
const DIRT := Color("4a2f2b")
const DARK := Color("1c1214")
const NEW := Color("e08a3c")
const EDGE := Color("7a4c3c")

## How much of the story is told, 0 to 1.
var share := 0.0:
	set(value):
		share = value
		queue_redraw()

var _from := 0
var _to := 0
var _pixel := 1


func _init(from: int, to: int, pixel: int) -> void:
	_from = from
	_to = to
	_pixel = pixel
	custom_minimum_size = Vector2(WIDE, HIGH) * pixel
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	var bottom := HIGH - 9.0
	_block(Rect2(0.0, 0.0, SHAFT + 10.0, HIGH), DIRT)
	_block(Rect2(5.0, 0.0, SHAFT, TOP), DARK)
	var deep := roundf((bottom - TOP) * share) if _to > _from else 0.0
	_block(Rect2(5.0, TOP, SHAFT, deep), NEW)
	_block(Rect2(5.0, TOP, SHAFT, 1.0), Color.WHITE)
	_block(Rect2(5.0, TOP + deep, SHAFT, 1.0), EDGE if _to > _from else Color.WHITE)
	_say("%d m" % _from, TOP, PixelTheme.TEXT_COLOR)
	if _to > _from:
		_say("%d m" % roundi(lerpf(_from, _to, share)), bottom, GameWindow.HEAD_COLOR)


func _block(place: Rect2, color: Color) -> void:
	draw_rect(Rect2(place.position * _pixel, place.size * _pixel), color)


func _say(text: String, y: float, color: Color) -> void:
	var font := get_theme_font("font", "Label")
	var letters := get_theme_font_size("font_size", "Label")
	draw_string(font, Vector2((SHAFT + 13.0) * _pixel, (y + 3.0) * _pixel), text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, color)
