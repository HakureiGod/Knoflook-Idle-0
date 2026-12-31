class_name ForestCamp
extends Node3D
## The buildings on your camp, or a sign where one can come, and the piles beside the Storehouse.

const SIGN_SIZE := Vector2(34, 40)
const STEP := 6.0  # art pixels: a building grows from the ground in steps like this
## {items, at: from the middle of the Storehouse, in metres}
const PILES: Array[Dictionary] = [
	{"items": ["oak_log", "blue_oak_log", "willow_log", "silver_willow_log"], "at": Vector2(3.0, 0.1), "wide": 9, "high": 6},
	{"items": ["oak_plank", "blue_oak_plank", "willow_plank", "silver_willow_plank", "oak_beam", "blue_oak_beam"], "at": Vector2(-3.2, 0.1), "wide": 12, "high": 5},
]
## How many you have for one, three, six and ten things on a pile.
const MANY: Array[int] = [1, 30, 200, 1000]
const LOOK_EACH := 1.0  # seconds

var _base: Base
var _bag: Bag
var _light: Callable
var _shown: Dictionary[String, String] = {}
var _batches: Dictionary[String, SpriteBatch] = {}
var _looks_in := 0.0


## light: gives a look the light of this place.
func _init(base: Base, bag: Bag, light: Callable) -> void:
	_base = base
	_bag = bag
	_light = light
	pass_time(0.0)


static func place(id: String) -> Vector2:
	return Vector2(Base.data(id).place[0], Base.data(id).place[1])


## Nobody walks here.
static func area(id: String) -> Rect2:
	var size := Vector2(Base.data(id).size[0], Base.data(id).size[1])
	return Rect2(place(id) - Vector2(size.x / 2.0, size.y), size)


## Where you stand to look at it.
static func door(id: String) -> Vector2:
	return place(id) + Vector2(0.0, 1.0)


## What is drawn there now.
func picture_name(id: String) -> String:
	var level := _base.level(id)
	if _base.is_building(id):
		return "%s_%d" % [id, level + 1]
	return "%s_%d" % [id, level] if level > 0 else "%s_sign" % id


func high(id: String) -> int:
	return Art.picture(picture_name(id)).get_height()


## On the screen, from its foot.
func box(id: String) -> Rect2:
	var size := Art.picture(picture_name(id)).get_size()
	return Rect2(-size.x / 2.0, -size.y, size.x, size.y)


func pass_time(delta: float) -> void:
	for id: String in Base.ids():
		var name_now := picture_name(id)
		var whole := Art.picture(name_now).get_size()
		var rows := int(whole.y)
		if _base.is_building(id):
			rows = int(minf(whole.y, ceilf(whole.y * _base.built_share(id) / STEP) * STEP))
		var now := "%s %d" % [name_now, rows]
		if rows > 0 and _shown.get(id, "") != now:
			_shown[id] = now
			_put(id, _lowest_rows(name_now, rows), place(id))
	_looks_in -= delta
	if _looks_in <= 0.0:
		_looks_in = LOOK_EACH
		_show_piles()


func _lowest_rows(picture: String, rows: int) -> Image:
	var image := Art.picture(picture).get_image()
	image.convert(Image.FORMAT_RGBA8)
	return image.get_region(Rect2i(0, image.get_height() - rows, image.get_width(), rows))


func _put(id: String, image: Image, foot: Vector2) -> void:
	if _batches.has(id):
		_batches[id].queue_free()
	var batch := SpriteBatch.new(SpriteSheet.new({&"it": ImageTexture.create_from_image(image)}), 1)
	batch.add(&"it", Vector3(foot.x, 0.0, foot.y))
	add_child(batch)
	_light.call(batch.look())
	_batches[id] = batch


## The more you have, the higher the pile.
func _show_piles() -> void:
	if _base.level(Base.STOREHOUSE) == 0:
		return
	for number: int in PILES.size():
		var things := things_on(PILES[number].items)
		var id := "pile_%d" % number
		if _shown.get(id, "") == str(things):
			continue
		_shown[id] = str(things)
		if things.is_empty():
			if _batches.has(id):
				_batches[id].queue_free()
				_batches.erase(id)
		else:
			_put(id, _pile_of(things, PILES[number]), place(Base.STOREHOUSE) + PILES[number].at)


## The items that lie on a pile, up to ten: at least one of each kind you have, and more of what you have most of.
func things_on(items: Array) -> Array[String]:
	var total := 0
	for item: String in items:
		total += _bag.amount(item)
	var room := 0
	for step: int in MANY.size():
		if total >= MANY[step]:
			room = (step + 1) * (step + 2) / 2
	var found: Array[String] = []
	for item: String in items:
		if _bag.amount(item) > 0 and found.size() < room:
			for count: int in mini(maxi(1, roundi(float(room) * _bag.amount(item) / total)), room - found.size()):
				found.append(item)
	return found


## In rows, each one shorter than the one under it.
func _pile_of(things: Array[String], pile: Dictionary) -> Image:
	var longest := 1
	while longest * (longest + 1) / 2 < things.size():
		longest += 1
	var one := Art.picture(Content.item(things[0]).picture).get_size()
	var size := Vector2i((longest - 1) * int(pile.wide) + 22, (longest - 1) * int(pile.high) + int(one.y) + 6)
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var row := 0
	var column := 0
	for item: String in things:
		var picture := Art.picture(Content.item(item).picture).get_image()
		picture.convert(Image.FORMAT_RGBA8)
		var at := Vector2i(column * int(pile.wide) + row * int(pile.wide) / 2, size.y - row * int(pile.high) - picture.get_height())
		image.blend_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), at)
		column += 1
		if column >= longest - row:
			row += 1
			column = 0
	return image
