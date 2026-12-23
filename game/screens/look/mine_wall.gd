class_name MineWall
extends Node2D
## The wall of the look test: blocks that get darker further down, ores in them, a dug-out part and
## Workers. It only draws; digging comes in Milestone 1.

const BLOCK := PixelSize.BLOCK
const COLUMNS := PixelSize.BLOCKS_ACROSS
const DUG := " "
const WHOLE := "#"
## The last picture of a dug block, with only its ragged sides left.
const LAST_STAGE := 4
## From this many rows under the surface, blocks use these pictures.
const DARKER_FROM: Dictionary[int, String] = {1: "blocks_under", 7: "blocks_deep", 14: "blocks_deepest"}
const KINDS := 3
## See-through black over the background, and over the rock walls at the sides.
const BACKGROUND_SHADE := Color(0.45, 0.45, 0.45)
const SIDE_SHADE := Color(0.42, 0.42, 0.5)
const SIDE_EDGE := Color(0.05, 0.04, 0.07)
const WORKER_FEET := 21
## From the top left of a Worker's picture to their middle.
const WORKER_MIDDLE := Vector2(10.0, 11.0)

const BACK_SHADER := preload("res://assets/shaders/mine_back.gdshader")
const BLOCKS_SHADER := preload("res://assets/shaders/mine_blocks.gdshader")

## How many art pixels of the wall lie above the top of the picture.
var top := 0:
	set(value):
		if top != value:
			top = value
			_redraw()

var rows := 0

var _dug: PackedStringArray
var _surface := 0
var _ores: Array
var _workers: Array[Dictionary] = []
var _view := Vector2i.ZERO

var _back := Node2D.new()
## The blocks are first drawn together in a picture of their own, so the look knows where they end.
var _blocks_view := SubViewport.new()
var _blocks := Node2D.new()
var _shown_blocks := Sprite2D.new()
var _front := Node2D.new()


func _init(data: Dictionary) -> void:
	_dug = PackedStringArray(data.dug)
	rows = int(data.rows)
	_surface = int(data.surface_row)
	_ores = data.ores
	for worker: Dictionary in data.workers:
		_workers.append({"at": worker.at,
			"picture": Outline.around(
				WorkerPicture.make(worker.color, int(worker.face), worker.look), Color.BLACK)})
	_blocks_view.transparent_bg = true
	_blocks_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_blocks_view.add_child(_blocks)
	_shown_blocks.texture = _blocks_view.get_texture()
	_shown_blocks.centered = false
	_back.material = _material(BACK_SHADER)
	_shown_blocks.material = _material(BLOCKS_SHADER)
	_shown_blocks.material.set_shader_parameter("blocks", _blocks_view.get_texture())
	for layer: Node in [_blocks_view, _back, _shown_blocks, _front]:
		add_child(layer)
	_back.draw.connect(_draw_back)
	_blocks.draw.connect(_draw_blocks)
	_front.draw.connect(_draw_workers)


func set_look(look: Dictionary) -> void:
	var mine: Dictionary = look.get("mine", {})
	Looks.put_on(_shown_blocks.material, mine)
	Looks.put_on(_back.material, look.get("back", mine))
	var tint: Array = mine.get("worker_tint", [1, 1, 1])
	_front.modulate = Color(tint[0], tint[1], tint[2])


func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func fit(view: Vector2i) -> void:
	_view = view
	_redraw()


func height() -> int:
	return rows * BLOCK


## The picture of one square, or "" where nothing is left of the block.
func picture_at(column: int, row: int) -> String:
	var letter := _letter(column, row)
	if letter == WHOLE:
		if _letter(column, row - 1) == DUG:
			return "blocks_top_%d" % _kind(column, row)
		var set_name := "blocks_under"
		for from: int in DARKER_FROM:
			if row - _surface >= from:
				set_name = DARKER_FROM[from]
		return "%s_%d" % [set_name, _kind(column, row)]
	var stage := LAST_STAGE if letter == DUG else int(letter)
	var left := _letter(column - 1, row) == WHOLE
	var right := _letter(column + 1, row) == WHOLE
	if left and right:
		return "dig_both_%d" % stage
	if left or right:
		return "dig_%s_%d" % ["left" if left else "right", stage]
	return "" if stage == LAST_STAGE else "dig_none_%d" % stage


## The rock walls at the sides count as whole blocks.
func _letter(column: int, row: int) -> String:
	if column < 0 or column >= COLUMNS or row >= _dug.size():
		return WHOLE
	return _dug[row][column] if row >= 0 else DUG


## Always the same one of three pictures for the same square.
func _kind(column: int, row: int) -> int:
	return absi(hash(Vector2i(column, row))) % KINDS + 1


func _process(_delta: float) -> void:
	var middles := PackedVector2Array()
	for worker: Dictionary in _workers:
		middles.append(Vector2(_worker_at(worker)) + WORKER_MIDDLE)
	for layer: CanvasItem in [_back, _shown_blocks]:
		Looks.set_lights(layer.material, middles, Vector2(0.0, top))


func _redraw() -> void:
	_blocks_view.size = _view
	_blocks_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	for layer: Node2D in [_back, _blocks, _front]:
		layer.queue_redraw()


func _left() -> int:
	return (_view.x - PixelSize.MINE_WIDTH) / 2


func _rows_in_view() -> Array:
	return range(floori(float(top) / BLOCK), ceili(float(top + _view.y) / BLOCK))


## The top left of a Worker's picture on the wall, one pixel wider because of the black line.
func _worker_at(worker: Dictionary) -> Vector2i:
	return Vector2i(_left() + int(worker.at[0]) - 1, floori(worker.at[1] * BLOCK) - WORKER_FEET)


func _draw_back() -> void:
	for row: int in _rows_in_view():
		for column: int in COLUMNS:
			if _letter(column, row) != WHOLE or _letter(column, row - 1) != WHOLE:
				_back.draw_texture(Art.picture("background_%d" % _kind(column + 9, row)),
					Vector2(_left() + column * BLOCK, row * BLOCK - top), BACKGROUND_SHADE)


func _draw_blocks() -> void:
	var left := _left()
	var right := left + PixelSize.MINE_WIDTH
	for row: int in _rows_in_view():
		var y := row * BLOCK - top
		for column: int in COLUMNS:
			var picture := picture_at(column, row)
			if not picture.is_empty():
				_blocks.draw_texture(Art.picture(picture), Vector2(left + column * BLOCK, y))
		for side: int in [left - BLOCK, right]:
			_blocks.draw_texture(Art.picture("blocks_deepest_%d" % _kind(side, row)), Vector2(side, y), SIDE_SHADE)
	for edge: int in [left - 1, right]:
		_blocks.draw_rect(Rect2(edge, 0, 1, _view.y), SIDE_EDGE)
	for ore: Dictionary in _ores:
		var block := Vector2i(int(ore.block[0]), int(ore.block[1])) * BLOCK + Vector2i(left, -top)
		for spot: Array in ore.spots:
			_blocks.draw_texture(Art.picture(ore.picture), Vector2(block.x + int(spot[0]), block.y + int(spot[1])))


func _draw_workers() -> void:
	for worker: Dictionary in _workers:
		_front.draw_texture(worker.picture, Vector2(_worker_at(worker) - Vector2i(0, top)))
