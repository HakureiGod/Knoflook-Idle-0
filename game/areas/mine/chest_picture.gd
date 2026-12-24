class_name ChestPicture
extends Control
## The big chest of the boss: it shakes until you open it, and then its gold jumps out.

const SIZE := Vector2(160, 62)  # art pixels
const FLOOR := 52.0
const BLOCK := PixelSize.BLOCK
const SHADE := Color(0.5, 0.46, 0.5)
const LIGHT := Color(1.0, 0.75, 0.3, 0.09)
const COINS := 24
const FALL := 420.0
const HOPS_EVERY := 0.9

var _pixel := 1
var _time := 0.0
var _is_open := false
var _coins: Array[Dictionary] = []


func _init(pixel: int) -> void:
	_pixel = pixel
	custom_minimum_size = SIZE * pixel
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func open() -> void:
	_is_open = true
	_time = 0.0
	for number: int in COINS:
		_coins.append({"at": Vector2(SIZE.x / 2.0 + randf_range(-10, 10), FLOOR - 14.0),
			"speed": Vector2(randf_range(-95, 95), randf_range(-190, -90)), "floor": FLOOR - randf_range(1, 4)})


func _process(delta: float) -> void:
	_time += delta
	for coin: Dictionary in _coins:
		coin.speed.y += FALL * delta
		coin.at += coin.speed * delta
		if coin.at.y >= coin.floor and coin.speed.y > 0.0:
			coin.at.y = coin.floor
			coin.speed = Vector2(coin.speed.x * 0.4, -coin.speed.y * 0.3 if coin.speed.y > 60.0 else 0.0)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_pixel, _pixel))
	for column: int in 5:
		for row: int in 2:
			draw_texture(Art.picture("background_%d" % (absi(hash(Vector2i(column, row))) % 3 + 1)), Vector2(column, row) * BLOCK, SHADE)
	var middle := Vector2(SIZE.x / 2.0, FLOOR)
	for ring: int in 3:
		draw_circle(middle - Vector2(0, 16), 54.0 - ring * 14.0 + roundf(sin(_time * 6.0 + ring)), LIGHT)
	# What is left of the boss is the floor under it.
	draw_texture_rect_region(Art.picture("boss_block"), Rect2(0, FLOOR, SIZE.x, SIZE.y - FLOOR),
		Rect2(16, 0, SIZE.x, SIZE.y - FLOOR), MineBossPicture.SHADE)
	var picture := Art.picture("big_chest_open" if _is_open else "big_chest_closed")
	var at := middle - Vector2(picture.get_width() / 2.0, picture.get_height())
	var beat := fmod(_time, HOPS_EVERY)
	if not _is_open and beat < 0.24:
		at += Vector2(roundf(sin(beat * 60.0)), -roundf(sin(beat / 0.24 * PI) * 3.0))
	draw_texture(picture, at.round())
	var coin_picture := Art.picture(Content.item(Bag.GOLD).picture)
	for coin: Dictionary in _coins:
		draw_texture(coin_picture, (coin.at - Vector2(coin_picture.get_width() / 2.0, coin_picture.get_height())).round())
