class_name MineHand
extends RefCounted
## A small hand that taps on a block until you dig for the first time. A placeholder made in code.

const PICTURE: Array[String] = [
	"...##.......",
	"..#oo#......",
	"..#oo#......",
	"..#oo#......",
	"..#oo###....",
	"..#oo#oo##..",
	"###oo#oo#o#.",
	"#o#oooooooo#",
	"#oooooooooo#",
	".#ooooooooo#",
	"..#oooooooo#",
	"..#ooooooo#.",
	"...#ooooo#..",
	"...#######..",
]
const SKIN := Color("f6d7b0")
const TAPS_EVERY := 0.9  # seconds
const LIFT := 7.0
## The tip of the finger in the picture.
const TIP := Vector2(3.0, 0.0)

var _picture: ImageTexture
var _time := 0.0


func _init() -> void:
	var image := Image.create_empty(PICTURE[0].length(), PICTURE.size(), false, Image.FORMAT_RGBA8)
	for y: int in PICTURE.size():
		for x: int in PICTURE[y].length():
			if PICTURE[y][x] != ".":
				image.set_pixel(x, y, Color.BLACK if PICTURE[y][x] == "#" else SKIN)
	_picture = ImageTexture.create_from_image(image)


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, TAPS_EVERY)


func draw(on: CanvasItem, at: Vector2) -> void:
	var lift := LIFT * absf(cos(_time / TAPS_EVERY * PI))
	if lift < 1.5:
		for side: Vector2 in [Vector2(-6, -3), Vector2(5, -3), Vector2(-1, -7)]:
			on.draw_rect(Rect2((at + side).round(), Vector2(2, 2)), Color.WHITE)
	on.draw_texture(_picture, (at - TIP + Vector2(0.0, lift)).round())
