class_name WorkshopWoodSide
extends RefCounted
## The other side of the Workshop, for wood: the Sawmill, or its sign while you haven't built it, and your planks.

## How far to the right of the Furnace side it is, in art pixels.
const AWAY := 208.0
## From the middle of this side.
const MILL := -44.0
const PILE := -8.0
const BENCH := 70.0
## Where you stand.
const IDLE := 2.0
const MOST_SHOWN := 4
const LOG_WAY := 50.0
const DUST: Array[Color] = [Color("fff1c8"), Color("ead4aa"), Color("e4a672"), Color("b86f50")]

var middle := 0.0
var floor_y := 0.0

var _mill: WorkshopSawmill
var _rules: WorkshopRules


func _init(rules: WorkshopRules) -> void:
	_rules = rules
	_mill = rules.sawmill


func mill_box() -> Rect2:
	var table := Art.picture("saw_table").get_size()
	return Rect2(middle + MILL - table.x / 2.0, floor_y - table.y - 16.0, table.x, table.y + 16.0)


## Where the saw goes into the wood.
func saw() -> Vector2:
	return Vector2(middle + MILL, floor_y - Art.picture("saw_table").get_height() - 1.0)


func bench_top() -> Vector2:
	return Vector2(middle + BENCH - 2.0, floor_y - Art.picture("workbench").get_height() + 7.0)


func draw(on: CanvasItem, time: float) -> void:
	_draw_pile(on)
	if not _mill.has_place():
		return
	var bench := Art.picture("workbench")
	on.draw_texture(bench, Vector2(middle + BENCH - bench.get_width() / 2.0, floor_y - bench.get_height() + 1.0))
	if not _mill.is_built() and not _mill.is_building():
		var sign_picture := Art.picture("saw_sign")
		on.draw_texture(sign_picture, Vector2(middle + MILL - 17.0, floor_y - sign_picture.get_height() + 1.0))
		return
	var table := Art.picture("saw_table")
	var at := Vector2(middle + MILL - table.get_width() / 2.0, floor_y - table.get_height() + 1.0).round()
	if _mill.is_building():
		# It grows from the floor, plank by plank.
		var high := ceilf(table.get_height() * _mill.built_share() / 6.0) * 6.0
		high = minf(high, table.get_height())
		on.draw_texture_rect_region(table, Rect2(at.x, floor_y + 1.0 - high, table.get_width(), high), Rect2(0.0, table.get_height() - high, table.get_width(), high))
		return
	var turn := int(time * 24.0) if _mill.is_busy() else 0
	var shakes := float(turn % 2) if _mill.is_busy() else 0.0
	var blade := Art.picture("saw_blade_%d" % (turn % 3 + 1))
	if _mill.is_busy():
		_draw_wood(on, shakes)
	on.draw_texture(blade, Vector2(saw().x - 13.0, saw().y - 11.0))
	on.draw_texture(table, at)
	on.draw_texture(Art.picture("saw_wheel_%d" % (turn % 2 + 1)), at + Vector2(26.0, 14.0))


## What is being sawn slides over the table, through the saw.
func _draw_wood(on: CanvasItem, shakes: float) -> void:
	var from: String = _mill.recipe(_mill.making()).needs.keys()[0]
	var share := _mill.share()
	var x := roundf(lerpf(-LOG_WAY / 2.0, LOG_WAY / 2.0, share))
	var before := Art.picture(Content.item(from).picture)
	var after := Art.picture(Content.item(_mill.making()).picture)
	var y := saw().y + 2.0 - shakes
	# Left of the saw it is still whole, and right of it it is done.
	_draw_part(on, before, Vector2(saw().x + x - before.get_width() / 2.0, y - before.get_height()), -INF, saw().x)
	_draw_part(on, after, Vector2(saw().x + x - after.get_width() / 2.0, y - after.get_height()), saw().x, INF)


static func _draw_part(on: CanvasItem, picture: Texture2D, at: Vector2, from_x: float, to_x: float) -> void:
	at = at.round()
	var left := clampf(from_x - at.x, 0.0, picture.get_width())
	var right := clampf(to_x - at.x, 0.0, picture.get_width())
	if right > left:
		on.draw_texture_rect_region(picture, Rect2(at.x + left, at.y, right - left, picture.get_height()), Rect2(left, 0.0, right - left, picture.get_height()))


## Your planks and beams: more of them, more to see.
func _draw_pile(on: CanvasItem) -> void:
	var x := middle + PILE
	for kind: String in ["plank", "beam"]:
		var pile: Array[String] = []
		for id: String in _mill.makes():
			if id.ends_with(kind):
				for number: int in mini(_rules.bag.amount(id), MOST_SHOWN - pile.size()):
					pile.append(id)
		for number: int in pile.size():
			var picture := Art.picture(Content.item(pile[number]).picture)
			var high := 6.0 if kind == "plank" else 11.0
			on.draw_texture(picture, Vector2(x + number % 2 * 2.0, floor_y - picture.get_height() + 1.0 - number * high).round())
		x += 21.0 if not pile.is_empty() else 0.0
