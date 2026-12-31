class_name GroundPicture
extends RefCounted
## Paints a place's ground into one picture: thick grass with flowers and pebbles, and light grass with
## ragged edges. Under the ground is a strip for the bank down to the water. From Knoflook Nights.

const TILE := 16
const HALF := 8
const SAME := 0.06
const BANK_HEIGHT := 8  # how far the water lies below the ground, in pixels
## The first 6 tiles of the decor sheet are flowers, blades and pebbles.
const DECOR_TILES := 6
const DECOR_CHANCE := 0.1

## How far the grass hangs over a bank, across its 16 pixels.
const GRASS_OVER_BANK: Array[int] = [2, 2, 1, 2, 2, 2, 1, 1, 2, 2, 2, 2, 1, 2, 2, 1]
const UNDER_GRASS := Color("24523b")

var image: Image
## From this column on the other colours count, or 0.
var other_from := 0

var _map: GroundMap
var _size: Vector2
var _light: Image
var _corners: Image
var _grass: Image
var _decor: Image


## colors: other greens for this place, {from: to} as hex.
func _init(map: GroundMap, colors := {}, other_colors := {}, from_column := 0) -> void:
	_map = map
	other_from = from_column
	var luck := RandomNumberGenerator.new()
	luck.seed = 7
	var height := map.rows * TILE
	image = Image.create_empty(map.columns * TILE, height + BANK_HEIGHT, false, Image.FORMAT_RGBA8)
	_size = Vector2(image.get_size())
	_take(colors)
	_paint(luck, 0, other_from if other_from > 0 else map.columns)
	_paint_bank(height, 0)
	if other_from > 0:
		_take(other_colors)
		_paint(luck, other_from, map.columns)
		_paint_bank(height, 1)


## The grass in these colours.
func _take(colors: Dictionary) -> void:
	_light = _art("ground_path")
	_corners = _art("ground_corners")
	_grass = _art("grass_thick")
	_decor = _art("grass_decor")
	if not colors.is_empty():
		for picture: Image in [_light, _corners, _grass, _decor]:
			_recolor(picture, colors)


func _paint(luck: RandomNumberGenerator, from: int, until: int) -> void:
	var map := _map
	for row: int in map.rows:
		for column: int in range(from, until):
			var at := Vector2i(column, row) * TILE
			if map.ground_at(column, row) == GroundMap.LIGHT_GRASS:
				_paint_light(column, row)
			elif luck.randf() < DECOR_CHANCE and map.thing_at(column, row).is_empty():
				var tile := luck.randi() % DECOR_TILES
				_paint_tile(_decor, Vector2i(tile % 3, tile / 3), at)
			else:
				_paint_tile(_grass, Vector2i.ZERO, at)


## Gives the greens of this place to a picture. A color that is almost the same changes too.
func _recolor(picture: Image, colors: Dictionary) -> void:
	for y: int in picture.get_height():
		for x: int in picture.get_width():
			var color := picture.get_pixel(x, y)
			for from: String in colors:
				var other := Color(from)
				if color.a > 0.5 and absf(color.r - other.r) + absf(color.g - other.g) + absf(color.b - other.b) < SAME:
					picture.set_pixel(x, y, Color(colors[from]))
					break


## The part of the picture (0 to 1) for a square of the map.
func square(column: int, row: int) -> Rect2:
	return Rect2(Vector2(column, row) * TILE / _size, Vector2(TILE, TILE) / _size)


func bank(column: int) -> Rect2:
	return Rect2(_side(column) * TILE / _size.x, _map.rows * TILE / _size.y, TILE / _size.x, BANK_HEIGHT / _size.y)


## One spot of plain grass, for the land around the map.
func plain_grass(column: int) -> Rect2:
	return Rect2(Vector2(_side(column) * TILE + 0.5, _map.rows * TILE + 0.5) / _size, Vector2.ZERO)


## 1 where the other colours are.
func _side(column: int) -> int:
	return 1 if other_from > 0 and column >= other_from else 0


## The tiles lie 17 pixels apart on their sheets: 16 and a gap of 1.
func _paint_tile(from: Image, tile: Vector2i, at: Vector2i) -> void:
	image.blit_rect(from, Rect2i(tile * (TILE + 1), Vector2i(TILE, TILE)), at)


## A light square in four quarters. Each looks at its neighbours: an edge, an inside corner or the middle.
func _paint_light(column: int, row: int) -> void:
	for down: int in 2:
		for right: int in 2:
			var side := _is_light(column + right * 2 - 1, row)
			var above := _is_light(column, row + down * 2 - 1)
			var across := _is_light(column + right * 2 - 1, row + down * 2 - 1)
			var quarter := Vector2i(right, down) * HALF
			var from := _light
			var tile := Vector2i(1 if side else right * 2, 1 if above else down * 2)
			if side and above and not across:
				from = _corners
				tile = Vector2i([[0, 3], [1, 2]][right][down], 0)
			image.blit_rect(from, Rect2i(tile * (TILE + 1) + quarter, Vector2i(HALF, HALF)),
				Vector2i(column, row) * TILE + quarter)


func _is_light(column: int, row: int) -> bool:
	return _map.ground_at(column, row) == GroundMap.LIGHT_GRASS


func _paint_bank(top: int, side: int) -> void:
	image.blit_rect(_art("pit_wall"), Rect2i(0, 0, TILE, BANK_HEIGHT), Vector2i(side * TILE, top))
	for x: int in TILE:
		var hanging := GRASS_OVER_BANK[x]
		image.blit_rect(_grass, Rect2i(x, 0, 1, hanging), Vector2i(side * TILE + x, top))
		image.set_pixel(side * TILE + x, top + hanging, UNDER_GRASS)


func _art(picture: String) -> Image:
	var art := Art.picture(picture).get_image()
	art.convert(Image.FORMAT_RGBA8)
	return art
