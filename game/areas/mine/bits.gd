class_name MineBits
extends RefCounted
## What flies around when you dig: pieces of the block, dust, and damage numbers.

const BLOCK := PixelSize.BLOCK
const FONT := preload("res://assets/fonts/clear_font.woff2")
const FONT_SIZE := 9
const PIECES_HIT := Vector2i(2, 3)
const PIECES_BREAK := Vector2i(7, 10)
const PIECE_SIZE := Vector2i(3, 5)
const PIECE_LIFE := 1.1
const GRAVITY := 420.0
const BOUNCE := 0.45
const DUST_LIFE := 0.38
const DUST_COLOR := Color("8a6a5c")
const COLD_DUST := Color("7c8a9e")
const NUMBER_LIFE := 0.55
const SHOUT_LIFE := 1.2
const NUMBER_RISE := 18.0
## More than this at once would only cost speed.
const MOST := 80

var _rules: MineRules
var _pieces: Array[Dictionary] = []
var _dust: Array[Dictionary] = []
var _numbers: Array[Dictionary] = []


func _init(rules: MineRules) -> void:
	_rules = rules


## picture: what the block looked like before this hit. from: where the pickaxe came from.
func hit(cell: Vector2i, picture: Texture2D, from: Vector2i, result: Dictionary,
		color := Color.WHITE) -> void:
	var middle := (Vector2(cell) + Vector2(0.5, 0.5)) * BLOCK
	var edge := middle + Vector2(from) * BLOCK * 0.4
	var count := PIECES_BREAK if result.broke else PIECES_HIT
	for number: int in randi_range(count.x, count.y):
		var size := randi_range(PIECE_SIZE.x, PIECE_SIZE.y)
		var start := edge
		if result.broke:
			start = middle + Vector2(randf_range(-11, 11), randf_range(-11, 11))
		_pieces.append({
			"at": start, "size": size, "age": randf_range(0.0, 0.25), "picture": picture,
			"part": Vector2(randi_range(2, 24), randi_range(8, 24)),
			"speed": Vector2(randf_range(-75, 75), randf_range(-150, -50)) + Vector2(from) * 35.0})
	if result.broke:
		for number: int in 6:
			_dust.append({"at": middle + Vector2.from_angle(number * TAU / 6.0) * 7.0,
				"away": Vector2.from_angle(number * TAU / 6.0) * randf_range(16, 34), "age": randf_range(0.0, 0.1)})
	_numbers.append({"at": edge + Vector2(randf_range(-6, 6), -4), "text": NumberText.short(result.damage), "age": 0.0,
		"color": color})
	if _pieces.size() > MOST:
		_pieces = _pieces.slice(-MOST)


## A ring of dust around a heavy hit.
func ring(cell: Vector2i) -> void:
	var middle := (Vector2(cell) + Vector2(0.5, 0.5)) * BLOCK
	for number: int in 14:
		var way := Vector2.from_angle(number * TAU / 14.0)
		_dust.append({"at": middle + way * 12.0, "away": way * 26.0, "age": 0.12})


## A short text that rises from here.
func say(at: Vector2, text: String, color: Color) -> void:
	_numbers.append({"at": at, "text": text, "age": 0.0, "color": color})


## A word that stays a little longer, in the middle.
func shout(middle: Vector2, text: String, color: Color) -> void:
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	# In a side cave the view is there instead of at the shaft.
	var first := 0
	if _rules.caves.is_inside():
		first = MineRules.COLUMNS + 1 if _rules.caves.side() > 0 else -MineRules.COLUMNS - 1
	var left := clampf(middle.x - width / 2.0, first * BLOCK + 3.0, (first + MineRules.COLUMNS) * BLOCK - width - 3.0)
	_numbers.append({"at": Vector2(left, middle.y), "text": text, "age": NUMBER_LIFE - SHOUT_LIFE, "color": color})


## A few crumbs and some dust from under a loose block.
func trickle(cell: Vector2i, picture: Texture2D) -> void:
	var under := Vector2(cell.x + randf_range(0.15, 0.85), cell.y + 1) * BLOCK + Vector2(0.0, 2.0)
	_pieces.append({"at": under, "size": randi_range(1, 3), "age": 0.4, "picture": picture,
		"part": Vector2(randi_range(2, 24), randi_range(8, 24)), "speed": Vector2(randf_range(-10, 10), 20.0)})


## Dust to both sides where a block lands. strength: 0 to 1.
func landing(cell: Vector2i, strength: float) -> void:
	var ground := Vector2(cell.x + 0.5, cell.y + 1) * BLOCK
	for number: int in roundi(lerpf(2.0, 5.0, strength)):
		for side: float in [-1.0, 1.0]:
			_dust.append({"at": ground + Vector2(side * 13.0, -2.0 - number),
				"away": Vector2(side * randf_range(8, 30), randf_range(-14, -1)), "age": randf_range(0.0, 0.08)})


## A piece of the stone floor breaks into chunks and dust.
func shatter(cell: Vector2i, picture: Texture2D) -> void:
	var middle := (Vector2(cell) + Vector2(0.5, 0.5)) * BLOCK
	for number: int in 7:
		_pieces.append({"at": middle + Vector2(randf_range(-13, 13), randf_range(-13, 13)),
			"size": randi_range(4, 8), "age": randf_range(-0.3, 0.1), "picture": picture,
			"part": Vector2(cell.x * BLOCK + randi_range(2, 22), randi_range(4, 40)),
			"speed": Vector2(randf_range(-60, 60), randf_range(-140, 20))})
	for number: int in 3:
		_dust.append({"at": middle + Vector2(randf_range(-12, 12), randf_range(-8, 12)),
			"away": Vector2(randf_range(-20, 20), randf_range(-26, -6)), "age": randf_range(-0.15, 0.0)})


func pass_time(delta: float) -> void:
	for piece: Dictionary in _pieces:
		piece.age += delta
		piece.speed.y += GRAVITY * delta
		var next: Vector2 = piece.at + piece.speed * delta
		if is_free(Vector2(next.x, piece.at.y)):
			piece.at.x = next.x
		else:
			piece.speed.x *= -BOUNCE
		if is_free(Vector2(piece.at.x, next.y)):
			piece.at.y = next.y
		else:
			piece.speed = Vector2(piece.speed.x * 0.6, -piece.speed.y * BOUNCE)
	for list: Array in [_dust, _numbers]:
		for bit: Dictionary in list:
			bit.age += delta
	_pieces = _pieces.filter(func(bit: Dictionary) -> bool: return bit.age < PIECE_LIFE)
	_dust = _dust.filter(func(bit: Dictionary) -> bool: return bit.age < DUST_LIFE)
	_numbers = _numbers.filter(func(bit: Dictionary) -> bool: return bit.age < NUMBER_LIFE)


func draw(on: CanvasItem, corner: Vector2i) -> void:
	for piece: Dictionary in _pieces:
		# They fade by getting smaller, in whole pixels.
		var size := ceilf(piece.size * minf(1.0, (PIECE_LIFE - piece.age) / 0.35))
		var at: Vector2 = (piece.at - Vector2(corner) - Vector2(size, size) / 2.0).round()
		on.draw_texture_rect_region(piece.picture, Rect2(at, Vector2(size, size)), Rect2(piece.part, Vector2(size, size)))
	for puff: Dictionary in _dust:
		var share: float = maxf(0.0, puff.age / DUST_LIFE)
		var at: Vector2 = (puff.at + puff.away * share - Vector2(corner)).round()
		var size := roundf(lerpf(4.0, 1.0, share))
		var color := COLD_DUST if MineLook.is_cold(floori(puff.at.y / BLOCK)) else DUST_COLOR
		on.draw_rect(Rect2(at - Vector2(size, size - 1.0), Vector2(size * 2.0, size * 2.0 - 2.0)), color)
		on.draw_rect(Rect2(at - Vector2(size - 1.0, size), Vector2(size * 2.0 - 2.0, size * 2.0)), color)
	for number: Dictionary in _numbers:
		var share: float = maxf(0.0, number.age / NUMBER_LIFE)
		var rise := NUMBER_RISE * (1.0 - pow(1.0 - share, 2.0))
		var at: Vector2 = (number.at - Vector2(corner) - Vector2(2.0, rise)).round()
		for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			on.draw_string(FONT, at + side, number.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color.BLACK)
		on.draw_string(FONT, at, number.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, number.color)


## Nothing solid here, for things that fly around.
func is_free(at: Vector2) -> bool:
	var cell := Vector2i((at / BLOCK).floor())
	if cell.x < 0 or cell.x >= MineRules.COLUMNS:
		return _rules.caves.is_open(cell)
	return cell.y < 0 or (_rules.ground.stage(cell) > 0 and not (_rules.ground.is_solid(cell) and _rules.ground.is_covered(cell)))
