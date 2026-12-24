class_name MineWall
extends Node2D
## Draws the blocks of the mine, the background behind them and the rock at the sides, in lantern light.

const BLOCK := PixelSize.BLOCK
const COLUMNS := MineRules.COLUMNS
const GONE := 4
const KINDS := 3
## The rooms under yours use these pictures, darker the further down.
const DARKER: Array[String] = ["blocks_deep", "blocks_deepest"]
## Stone floors use the top and the bottom of this picture, which is as wide as the mine.
const FLOOR_PICTURE := "boss_block"
const FLOOR_SHADES: Array[Color] = [Color.WHITE, Color(0.62, 0.55, 0.68), Color(0.42, 0.4, 0.55)]
const BACKGROUND_SHADE := Color(0.45, 0.45, 0.45)
const SIDE_SHADE := Color(0.42, 0.42, 0.5)
const SIDE_EDGE := Color(0.05, 0.04, 0.07)
const ORE_SHADE := Color(0.86, 0.82, 0.86)
const MOST_LIGHTS := 16

const BACK_SHADER := preload("res://assets/shaders/mine_back.gdshader")
const BLOCKS_SHADER := preload("res://assets/shaders/mine_blocks.gdshader")

var _rules: MineRules
var _view := Vector2i.ZERO
## The art pixel of the mine at the top left of the picture.
var _corner := Vector2i.ZERO
## How far each block is from its place while it trembles or falls: {offset, squash}, in art pixels.
var _moving: Dictionary[Vector2i, Dictionary] = {}

var _back := Node2D.new()
## The blocks are first drawn together in a picture of their own, so the light knows where they end.
var _blocks_view := SubViewport.new()
var _blocks := Node2D.new()
var _shown_blocks := Sprite2D.new()


func _init(rules: MineRules) -> void:
	_rules = rules
	_blocks_view.transparent_bg = true
	_blocks_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_blocks_view.add_child(_blocks)
	_shown_blocks.texture = _blocks_view.get_texture()
	_shown_blocks.centered = false
	_back.material = _material(BACK_SHADER)
	_shown_blocks.material = _material(BLOCKS_SHADER)
	_shown_blocks.material.set_shader_parameter("blocks", _blocks_view.get_texture())
	for layer: Node in [_blocks_view, _back, _shown_blocks]:
		add_child(layer)
	_back.draw.connect(_draw_back)
	_blocks.draw.connect(_draw_blocks)


func fit(view: Vector2i) -> void:
	_view = view
	_blocks_view.size = view
	redraw()


## Shows the mine from this art pixel on. Only draws again when something moved.
func look_from(corner: Vector2i) -> void:
	if corner != _corner:
		_corner = corner
		redraw()


## middles: the lanterns, in art pixels of the mine.
func light(middles: PackedVector2Array) -> void:
	var lights := middles.duplicate()
	lights.resize(MOST_LIGHTS)
	for layer: CanvasItem in [_back, _shown_blocks]:
		var material: ShaderMaterial = layer.material
		material.set_shader_parameter("lights", lights)
		material.set_shader_parameter("light_count", mini(middles.size(), MOST_LIGHTS))
		material.set_shader_parameter("scroll", Vector2(_corner))


## Shows these blocks away from their place. Call it again with {} when they are still.
func move_blocks(moving: Dictionary[Vector2i, Dictionary]) -> void:
	if not moving.is_empty() or not _moving.is_empty():
		_moving = moving
		redraw()


## How far a block is from its place while it trembles or falls, in art pixels.
func offset_of(cell: Vector2i) -> Vector2:
	return _moving[cell].offset if _moving.has(cell) else Vector2.ZERO


func redraw() -> void:
	_blocks_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_back.queue_redraw()
	_blocks.queue_redraw()


## The picture of one block, or "" where nothing is left of it.
func picture_at(cell: Vector2i) -> String:
	var stage := _rules.stage(cell)
	if stage < GONE and (stage == 0 or _rules.is_covered(cell)):
		return "%s_%d" % [_whole_picture(cell), kind(_rules.ground.origin(cell))]
	var left := _is_whole(cell + Vector2i.LEFT)
	var right := _is_whole(cell + Vector2i.RIGHT)
	if left and right:
		return "dig_both_%d" % stage
	if left or right:
		return "dig_%s_%d" % ["left" if left else "right", stage]
	return "" if stage == GONE else "dig_none_%d" % stage


## How cracked a block looks that still holds up others. 0 for none.
func cracks_at(cell: Vector2i) -> int:
	if cell.y == _rules.ground.floor_row():
		return ceili(_rules.floor_cracks() * 3.0)
	var stage := _rules.stage(cell)
	return stage if stage < GONE and _rules.is_covered(cell) else 0


## Always the same one of three pictures for the same cell.
static func kind(cell: Vector2i) -> int:
	return absi(hash(cell)) % KINDS + 1


func _whole_picture(cell: Vector2i) -> String:
	if _rules.is_open_cell(cell + Vector2i.UP):
		return "blocks_top"
	var under := _rooms_under(cell.y)
	return "blocks_under" if under == 0 else DARKER[mini(under, DARKER.size()) - 1]


func _rooms_under(row: int) -> int:
	return maxi(0, _rules.ground.room_of(row) - _rules.ground.room)


## The rock at the sides counts as whole blocks, except above the ground.
func _is_whole(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.x >= COLUMNS:
		return true
	return cell.y >= 0 and (_rules.stage(cell) == 0 or (_rules.stage(cell) < GONE and _rules.is_covered(cell)))


func _material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _rows_in_view() -> Array:
	return range(floori(float(_corner.y) / BLOCK), ceili(float(_corner.y + _view.y) / BLOCK))


func _draw_back() -> void:
	for row: int in _rows_in_view():
		for column: int in COLUMNS:
			var cell := Vector2i(column, row)
			if _rules.stage(cell) > 0 or _moving.has(cell) or _rules.is_open_cell(cell + Vector2i.UP):
				_back.draw_texture(Art.picture("background_%d" % kind(cell + Vector2i(9, 0))),
					cell * BLOCK - _corner, BACKGROUND_SHADE)


func _draw_blocks() -> void:
	for row: int in _rows_in_view():
		for column: int in COLUMNS:
			_draw_block(Vector2i(column, row))
		for column: int in [-1, COLUMNS]:
			var side := Vector2i(column, row)
			_blocks.draw_texture(
				Art.picture("blocks_deepest_%d" % kind(side)), side * BLOCK - _corner, SIDE_SHADE)
	for edge: int in [-1, COLUMNS * BLOCK]:
		_blocks.draw_rect(Rect2(edge - _corner.x, 0, 1, _view.y), SIDE_EDGE)


func _draw_block(cell: Vector2i) -> void:
	var at := Vector2(cell * BLOCK - _corner)
	var size := Vector2(BLOCK, BLOCK)
	if _moving.has(cell):
		at += _moving[cell].offset
		at.y += _moving[cell].squash
		size.y -= _moving[cell].squash
	if _rules.ground.is_floor(cell.y) and _rules.stage(cell) < GONE:
		_draw_floor(cell, at)
	else:
		var picture := picture_at(cell)
		if picture.is_empty():
			return
		_blocks.draw_texture_rect(Art.picture(picture), Rect2(at, size), false)
		_draw_ore(cell, at)
	var stage := cracks_at(cell)
	if stage > 0:
		_blocks.draw_texture_rect(MineCracks.picture(stage, kind(_rules.ground.origin(cell))), Rect2(at, size), false)


## An ore with an open side can be seen in the dirt. What is dug away of the block, hides it from the top.
func _draw_ore(cell: Vector2i, at: Vector2) -> void:
	var ore := _rules.ground.ore_at(cell)
	if ore.is_empty() or not _rules.sight.is_uncovered(cell):
		return
	var picture := Art.picture(Content.item(ore).picture)
	var top := 0 if _rules.is_covered(cell) else MineDigger.SINKS[_rules.stage(cell)]
	var place := (Vector2(BLOCK, BLOCK) - picture.get_size()) / 2.0 + Vector2(0.0, 3.0)
	var hidden := clampf(top + 2.0 - place.y, 0.0, picture.get_height())
	var part := Rect2(0.0, hidden, picture.get_width(), picture.get_height() - hidden)
	_blocks.draw_texture_rect_region(picture, Rect2((at + place + part.position).round(), part.size), part, ORE_SHADE)


func _draw_floor(cell: Vector2i, at: Vector2) -> void:
	var picture := Art.picture(FLOOR_PICTURE)
	var shade := FLOOR_SHADES[mini(_rooms_under(cell.y), FLOOR_SHADES.size() - 1)]
	var half := Vector2(BLOCK, BLOCK / 2.0)
	for part: int in 2:
		var from := Vector2(cell.x * BLOCK, part * (picture.get_height() - half.y))
		_blocks.draw_texture_rect_region(picture, Rect2(at + Vector2(0.0, part * half.y), half), Rect2(from, half), shade)
