class_name MineCrystals
extends Control
## Your charges at the bottom of the screen: crystals that fill up while you dig. Drawn in code, until
## there is a real picture.

const SHAPE: Array[String] = [
	"......aaa......",
	".....abbca.....",
	"....abbbcca....",
	"...abbbbccca...",
	"..abbbbbcccca..",
	".abbbbbbccccca.",
	".abbbbbbccccda.",
	".abbbbbbccccda.",
	".abbbbbbccccda.",
	".abbbbbcccddda.",
	".abbbbbcccddda.",
	".abbbbbcccddda.",
	".abbbbbcccddda.",
	".abbbbbccdddda.",
	"..abbbbccddda..",
	"...abbbcddda...",
	"....abbcdda....",
	".....abcda.....",
	"......aaa......",
]
const FULL: Dictionary[String, Color] = {
	"a": Color("0b1a1c"), "b": Color("d6fff0"), "c": Color("5ff2c8"), "d": Color("22a88f")}
const EMPTY: Dictionary[String, Color] = {
	"a": Color("0b1a1c"), "b": Color("33464e"), "c": Color("27363e"), "d": Color("1f2b33")}
const APART := 16  # art pixels
const POP := 0.3  # seconds
const BEAT := 0.5

static var _full: Texture2D

var _charges: MineCharges
var _pixel := 1
var _pictures: Array[Texture2D] = []
var _popped_for := POP
var _time := 0.0
var _count := 0


func _init(charges: MineCharges) -> void:
	_charges = charges
	_count = charges.count()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for is_full: bool in [false, true]:
		_pictures.append(picture(is_full))


static func picture(is_full: bool) -> Texture2D:
	var colors := FULL if is_full else EMPTY
	var image := Image.create_empty(SHAPE[0].length(), SHAPE.size(), false, Image.FORMAT_RGBA8)
	for y: int in SHAPE.size():
		for x: int in SHAPE[y].length():
			if colors.has(SHAPE[y][x]):
				image.set_pixel(x, y, colors[SHAPE[y][x]])
	return ImageTexture.create_from_image(image)


static func full_picture() -> Texture2D:
	if _full == null:
		_full = picture(true)
	return _full


func fit(pixel: int) -> void:
	_pixel = pixel
	custom_minimum_size = Vector2(APART * _charges.most(), SHAPE.size() + 6) * pixel


func _process(delta: float) -> void:
	_time = fmod(_time + delta, BEAT)
	_popped_for += delta
	if _charges.count() > _count:
		_popped_for = 0.0
	_count = _charges.count()
	queue_redraw()


func _draw() -> void:
	var size_now := _pictures[0].get_size()
	var most := _charges.most()
	# In the middle of the screen, whatever buttons there are.
	var middle: float = get_parent_control().size.x / 2.0 - position.x
	var left := roundf(middle / _pixel - APART * most / 2.0)
	for number: int in most:
		var share := _charges.share(number)
		var at := Vector2(left + number * APART + 1.0, size.y / _pixel - size_now.y - 3.0)
		if number == _count - 1 and _popped_for < POP:
			at.y -= roundf(4.0 * sin(_popped_for / POP * PI))  # the new one hops
		elif _count == most and _time < BEAT / 2.0:
			at.y -= 1.0
		draw_texture_rect(_pictures[0], Rect2(at * _pixel, size_now * _pixel), false)
		var full := roundf(size_now.y * share)
		var part := Rect2(0.0, size_now.y - full, size_now.x, full)
		draw_texture_rect_region(_pictures[1], Rect2((at + part.position) * _pixel, part.size * _pixel), part)
