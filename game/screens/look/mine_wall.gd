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

## How many art pixels of the wall lie above the top of the picture.
var top := 0:
	set(value):
		top = value
		queue_redraw()

var rows := 0

var _dug: PackedStringArray
var _surface := 0
var _ores: Array
var _workers: Array[Dictionary] = []
var _view := Vector2i.ZERO


func _init(data: Dictionary) -> void:
	_dug = PackedStringArray(data.dug)
	rows = int(data.rows)
	_surface = int(data.surface_row)
	_ores = data.ores
	for worker: Dictionary in data.workers:
		_workers.append({"at": worker.at,
			"picture": Outline.around(
				WorkerPicture.make(worker.color, int(worker.face), worker.look), Color.BLACK)})


func fit(view: Vector2i) -> void:
	_view = view
	queue_redraw()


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


func _draw() -> void:
	var left := (_view.x - PixelSize.MINE_WIDTH) / 2
	var first := floori(float(top) / BLOCK)
	var last := ceili(float(top + _view.y) / BLOCK)
	for row: int in range(first, last):
		var y := row * BLOCK - top
		for column: int in COLUMNS:
			var at := Vector2(left + column * BLOCK, y)
			if _letter(column, row) != WHOLE or _letter(column, row - 1) != WHOLE:
				draw_texture(Art.picture("background_%d" % _kind(column + 9, row)), at, BACKGROUND_SHADE)
			var picture := picture_at(column, row)
			if not picture.is_empty():
				draw_texture(Art.picture(picture), at)
		for side: int in [left - BLOCK, left + PixelSize.MINE_WIDTH]:
			draw_texture(Art.picture("blocks_deepest_%d" % _kind(side, row)), Vector2(side, y), SIDE_SHADE)
	draw_rect(Rect2(left - 1, 0, 1, _view.y), SIDE_EDGE)
	draw_rect(Rect2(left + PixelSize.MINE_WIDTH, 0, 1, _view.y), SIDE_EDGE)
	for ore: Dictionary in _ores:
		for spot: Array in ore.spots:
			draw_texture(Art.picture(ore.picture), Vector2(
				left + int(ore.block[0]) * BLOCK + int(spot[0]), int(ore.block[1]) * BLOCK + int(spot[1]) - top))
	for worker: Dictionary in _workers:
		draw_texture(worker.picture, Vector2(
				left + int(worker.at[0]) - 1, floori(worker.at[1] * BLOCK) - WORKER_FEET - top))
