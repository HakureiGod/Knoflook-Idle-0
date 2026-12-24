class_name MineBigName
extends RefCounted
## A name in big letters: it drops in from above, stays a moment, and blinks away.

const FONT := preload("res://assets/fonts/clear_font.woff2")
const FONT_SIZE := 18  # its pixels twice as big, so the name is easy to read
const STAYS := 2.4  # seconds

var _text := ""
var _color := Color.WHITE
var _for := STAYS


func show(text: String, color: Color) -> void:
	_text = text
	_color = color
	_for = 0.0


func pass_time(delta: float) -> void:
	_for += delta


## width: of the picture, in art pixels.
func draw(on: CanvasItem, width: int) -> void:
	if _for >= STAYS or (_for > STAYS - 0.4 and fmod(_for, 0.12) < 0.06):
		return
	var text_width := FONT.get_string_size(_text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var arrives := minf(1.0, _for / 0.25)
	var at := Vector2(roundf((width - text_width) / 2.0), roundf(lerpf(20.0, 78.0, 1.0 - pow(1.0 - arrives, 3.0))))
	for x: int in [-2, 0, 2]:
		for y: int in [-2, 0, 2, 4]:
			on.draw_string(FONT, at + Vector2(x, y), _text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color.BLACK)
	on.draw_string(FONT, at, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, _color)
