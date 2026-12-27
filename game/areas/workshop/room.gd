class_name WorkshopRoom
extends RefCounted
## The room itself: a cave in the rock with a floor, the Furnace with its chimney, the Anvil on its stump, your bars
## and a shelf with what you made.

const BLOCK := PixelSize.BLOCK
const HIGH := 5  # blocks
const WALL_SHADE := Color(0.5, 0.48, 0.5)
const ROCK_SHADE := Color(0.42, 0.42, 0.5)
## The middles of things, away from the middle of the room, in art pixels.
const FURNACE := -58.0
const ANVIL := 56.0
const BARS := -8.0
## The Drill hangs on a chain, over your bars.
const DRILL := Vector2(-8.0, -92.0)
## Where you stand with nothing to do.
const IDLE := 26.0
const FLAMES: Array[Color] = [Color("e43b44"), Color("f77622"), Color("fee761")]
const COLD := Color("333941")
const MOUTH := Vector2(18.0, 22.0)
const MOST_BARS_SHOWN := 10
const BEAM := Color("733e39")
const BEAM_LIGHT := Color("b86f50")

var middle := 0.0
## How much of the room lies to the right of the first screen: the side for wood.
var extra := 0.0
var floor_y := 0.0
## The Furnace burns: 0 is out, 1 is on.
var heat := 0.0

var _size := Vector2i.ZERO
var _rules: WorkshopRules


func _init(rules: WorkshopRules) -> void:
	_rules = rules


func fit(size: Vector2i) -> void:
	_size = size
	middle = roundf(size.x / 2.0)
	floor_y = roundf(minf(size.y * 0.5 + 72.0, size.y - 40.0))


func furnace_box() -> Rect2:
	var picture := Art.picture("furnace").get_size()
	return Rect2(Vector2(middle + FURNACE - picture.x / 2.0, floor_y - picture.y + 1.0).round(), picture)


## Where hot metal lies.
func anvil_top() -> Vector2:
	return Vector2(middle + ANVIL, floor_y - Art.picture("stump").get_height() - Art.picture("anvil").get_height() + 3.0)


func fire() -> Vector2:
	return Vector2(middle + FURNACE, floor_y - 10.0)


func lantern() -> Vector2:
	return Vector2(middle + 26.0, floor_y - HIGH * BLOCK + 34.0)


## The rock, the wall and the floor. Lit by the shader, so nothing in it may be see-through.
func draw_back(on: CanvasItem) -> void:
	var first := floori((middle - _size.x / 2.0) / BLOCK) - 1
	var left := middle - ceilf(_size.x / 2.0 / BLOCK) * BLOCK
	for row: int in range(-ceili(floor_y / BLOCK), ceili((_size.y - floor_y) / BLOCK)):
		for column: int in ceili((_size.x + extra) / BLOCK) + 1:
			var cell := Vector2i(column + first, row)
			var at := Vector2(left + column * BLOCK, floor_y + row * BLOCK)
			var kind := MineWall.kind(cell)
			if row >= 0:
				on.draw_texture(Art.picture(("blocks_top_%d" if row == 0 else "blocks_under_%d" if row == 1 else "blocks_deep_%d") % kind), at)
			elif row >= -HIGH:
				on.draw_texture(Art.picture("background_%d" % kind), at, WALL_SHADE)
			else:
				on.draw_texture(Art.picture(("blocks_deep_%d" if row == -HIGH - 1 else "blocks_deepest_%d") % kind), at, ROCK_SHADE if row < -HIGH - 1 else Color.WHITE)


func draw_things(on: CanvasItem, time: float) -> void:
	_draw_beams(on)
	_draw_lantern(on)
	_draw_shelf(on)
	var box := furnace_box()
	var chimney := Art.picture("chimney")
	var top := floor_y - HIGH * BLOCK
	var y := box.position.y + 5.0
	while y > top:
		var high := minf(chimney.get_height(), y - top)
		on.draw_texture_rect_region(chimney, Rect2(box.get_center().x - 9.0, y - high, 18.0, high), Rect2(0.0, chimney.get_height() - high, 18.0, high))
		y -= high
	on.draw_texture(Art.picture("furnace"), box.position)
	_draw_fire(on, time)
	_draw_bars(on)
	var stump := Art.picture("stump")
	var anvil := Art.picture("anvil")
	on.draw_texture(stump, Vector2(middle + ANVIL - floorf(stump.get_width() / 2.0), floor_y - stump.get_height() + 1.0))
	on.draw_texture(anvil, Vector2(middle + ANVIL - floorf(anvil.get_width() / 2.0), anvil_top().y - 2.0))


func drill_box() -> Rect2:
	return Rect2(Vector2(middle, floor_y) + DRILL - Vector2(12.0, 0.0), Vector2(24.0, 34.0))


## With how much coal is in it.
func draw_drill(on: CanvasItem, drill: MineDrill, time: float) -> void:
	var picture: Texture2D = DrillPicture.frames(_rules.gear.metal_of("bit"))[0]
	var at := (Vector2(middle, floor_y) + DRILL + Vector2(roundf(sin(time * 0.9)), 0.0)).round()
	var top := floor_y - HIGH * BLOCK + 9.0
	for link: int in ceili((at.y - top) / 4.0):
		on.draw_rect(Rect2(at.x - 1.0, top + link * 4.0, 2.0, 3.0), Color.BLACK if link % 2 == 0 else COLD)
	on.draw_texture(picture, at - Vector2(7.0, 0.0))
	DrillGauge.draw_on(on, Rect2(at + Vector2(-12.0, 27.0), Vector2(24.0, 5.0)), drill, 1.0)


func _draw_beams(on: CanvasItem) -> void:
	var top := floor_y - HIGH * BLOCK
	var wide := minf(_size.x / 2.0 - 4.0, 104.0)
	var beams: Array[Rect2] = [Rect2(middle - wide, top, 9.0, HIGH * BLOCK), Rect2(middle + wide - 9.0, top, 9.0, HIGH * BLOCK),
		Rect2(middle - wide - 4.0, top, wide * 2.0 + 8.0 + extra, 9.0)]
	if extra > 0.0:
		beams.append(Rect2(middle + extra + wide - 9.0, top, 9.0, HIGH * BLOCK))
	for beam: Rect2 in beams:
		on.draw_rect(beam, Color.BLACK)
		on.draw_rect(beam.grow(-1.0), BEAM)
		if beam.size.x > beam.size.y:
			on.draw_rect(Rect2(beam.position + Vector2(1.0, 1.0), Vector2(beam.size.x - 2.0, 2.0)), BEAM_LIGHT)
		else:
			on.draw_rect(Rect2(beam.position + Vector2(1.0, 9.0), Vector2(2.0, beam.size.y - 10.0)), BEAM_LIGHT)


func _draw_lantern(on: CanvasItem) -> void:
	_draw_one_lantern(on, lantern())
	if extra > 0.0:
		_draw_one_lantern(on, lantern() + Vector2(extra, 0.0))


func _draw_one_lantern(on: CanvasItem, at: Vector2) -> void:
	var picture := Art.picture("old_lantern")
	var top := floor_y - HIGH * BLOCK + 9.0
	on.draw_rect(Rect2(at.x, top, 1.0, at.y - top), Color.BLACK)
	on.draw_texture(picture, Vector2(at.x - floorf(picture.get_width() / 2.0), at.y))


## Everything you forged lies here.
func _draw_shelf(on: CanvasItem) -> void:
	var picture := Art.picture("shelf")
	var at := Vector2(middle + ANVIL - 12.0, floor_y - 88.0)
	on.draw_texture(picture, at)
	var x := at.x + 2.0
	for id: String in _rules.gears():
		if _rules.gear.has(id) and _rules.gear_data(id).has("picture"):
			var thing := GearPicture.of(id)
			on.draw_texture(thing, Vector2(x, at.y - thing.get_height() + 1.0))
			x += thing.get_width() + 1.0


## Flat flames that jump, with the hottest part low.
func _draw_fire(on: CanvasItem, time: float) -> void:
	var at := Vector2(middle + FURNACE - MOUTH.x / 2.0, floor_y)
	for lump: int in 6:  # coals
		on.draw_rect(Rect2(at + Vector2(lump * 3.0, -3.0 - float(lump % 2)), Vector2(3.0, 3.0)), COLD if heat < 0.5 or lump % 3 == 1 else FLAMES[0])
	if heat <= 0.05:
		return
	for layer: int in FLAMES.size():
		var narrow := layer * 3.0
		for step: int in range(int(narrow), int(MOUTH.x - narrow), 2):
			var from_middle := absf(step + 1.0 - MOUTH.x / 2.0) / (MOUTH.x / 2.0)
			var jump := 0.5 + 0.3 * sin(time * 9.0 + step * 1.3 + layer) + 0.2 * sin(time * 14.0 - step * 0.7)
			var high := roundf((MOUTH.y - 4.0 - layer * 5.0) * (1.0 - from_middle * from_middle * 0.7) * jump * heat)
			on.draw_rect(Rect2(at + Vector2(step, -2.0 - high), Vector2(2.0, high)), FLAMES[layer])


## Your bars in a pile: more of them, more to see.
func _draw_bars(on: CanvasItem) -> void:
	var pile: Array[String] = []
	for id: String in _rules.furnace.makes():
		for number: int in mini(_rules.bag.amount(id), MOST_BARS_SHOWN - pile.size()):
			pile.append(id)
	var in_row := 4
	var row := 0
	while not pile.is_empty():
		for number: int in mini(in_row, pile.size()):
			var picture := Art.picture(Content.item(pile.pop_front()).picture)
			on.draw_texture(picture, Vector2(middle + BARS - 22.0 + row * 5.0 + number * 11.0, floor_y - 7.0 - row * 6.0).round())
		in_row = maxi(1, in_row - 1)
		row += 1
