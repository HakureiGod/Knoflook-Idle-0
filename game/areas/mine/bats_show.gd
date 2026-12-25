class_name MineBatsShow
extends RefCounted
## The bats on the screen: Dennis' own from Knoflook Nights. They flap up over everything, and a swipe or a tap
## through one makes it drop what it holds.

const BLOCK := PixelSize.BLOCK
const WINGS: Array[String] = ["bat_a", "bat_b", "bat_c", "bat_b"]
const FLAPS := 0.09  # seconds for one picture
const SWAYS := 13.0  # art pixels
## A finger this close hits it, in art pixels.
const NEAR := 20.0
const HANGS := 8.0  # what it holds is this far under its middle
const EDGE := 24.0  # out of the picture, above and below
const FLEES := 260.0  # art pixels in a second
const FLASH := 0.08
const LINE_LIFE := 0.16
## This long after the last bat, a flick is still not for digging, because your finger goes on.
const CALMS_FOR := 1.0
const COLOR := Color("c9a6ff")
## A thin light edge, so you see them against the dark rock.
const RIM := Color("a9b8e8")

static var _pictures: Dictionary[String, Texture2D] = {}

var _rules: MineRules
var _bits: MineBits
var _loot: MineLoot
var _time := 0.0
var _calm := 0.0
var _size := Vector2.ZERO
var _corner := Vector2.ZERO
## The ones you hit: {at, age, side}, on the screen.
var _hit: Array[Dictionary] = []
## Where your finger went: {from, to, age}
var _lines: Array[Dictionary] = []


func _init(rules: MineRules, bits: MineBits, loot: MineLoot) -> void:
	_rules = rules
	_bits = bits
	_loot = loot
	rules.events.bats.dropped.connect(_on_dropped)


## While they fly, a flick is for them, and never costs you a crystal.
func takes_flick() -> bool:
	return _is_here() or _calm > 0.0


func _is_here() -> bool:
	return _rules.events.is_on(MineEvents.BATS) and not _rules.is_waiting()


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, 60.0)
	_calm = CALMS_FOR if _is_here() else maxf(0.0, _calm - delta)
	for bat: Dictionary in _hit:
		bat.age += delta
		bat.at += Vector2(bat.side * 0.5, -1.0) * FLEES * delta
	_hit = _hit.filter(func(bat: Dictionary) -> bool: return bat.at.y > -EDGE)
	for line: Dictionary in _lines:
		line.age += delta
	_lines = _lines.filter(func(line: Dictionary) -> bool: return line.age < LINE_LIFE)


## Your finger went from here to there, in art pixels of the screen. True when it hit one.
func swipe(from: Vector2, to: Vector2) -> bool:
	if not _is_here():
		return false
	if from != to:
		_lines.append({"from": from, "to": to, "age": 0.0})
	var has_hit := false
	for bat: Dictionary in _rules.events.bats.here.duplicate():
		var at := _place(bat) + Vector2(0.0, HANGS / 2.0)
		if bat.age > 0.0 and at.distance_to(Geometry2D.get_closest_point_to_segment(at, from, to)) < NEAR:
			_rules.events.bats.hit(bat, _rules)
			has_hit = true
	return has_hit


## From under the picture to above it, swaying, each in its own way.
func _place(bat: Dictionary) -> Vector2:
	var share: float = bat.age / _rules.events.bats.flies()
	var left := (_size.x - PixelSize.MINE_WIDTH) / 2.0
	return Vector2(left + 18.0 + bat.lane * (PixelSize.MINE_WIDTH - 36.0) + SWAYS * sin(bat.age * 3.1 + bat.lane * 20.0),
		lerpf(_size.y + EDGE, -EDGE, share) + 5.0 * sin(bat.age * 7.0))


func draw(on: CanvasItem, corner: Vector2i, size: Vector2i) -> void:
	_size = size
	_corner = corner
	if _is_here():
		for bat: Dictionary in _rules.events.bats.here:
			if bat.age > 0.0:
				var at := _place(bat)
				var held := Art.picture(Content.item(bat.item).picture)
				on.draw_texture(held, (at + Vector2(0.0, HANGS) - Vector2(held.get_width() / 2.0, 0.0)).round())
				_draw_bat(on, at, bat.age + bat.lane, Color.WHITE)
	for bat: Dictionary in _hit:
		_draw_bat(on, bat.at, bat.age * 1.6, Color(3, 3, 3) if bat.age < FLASH else Color.WHITE)
	for line: Dictionary in _lines:
		on.draw_line(line.from.round(), line.to.round(), Color(1, 1, 1, 0.8), ceilf(3.0 * (1.0 - line.age / LINE_LIFE)))


func _draw_bat(on: CanvasItem, at: Vector2, age: float, color: Color) -> void:
	var picture := with_rim(WINGS[int(age / FLAPS) % WINGS.size()])
	on.draw_texture(picture, (at - picture.get_size() / 2.0).round(), color)


## This picture with one more pixel around it, in the color of the edge.
static func with_rim(name: String) -> Texture2D:
	if _pictures.has(name):
		return _pictures[name]
	var drawing := Art.picture(name).get_image()
	drawing.convert(Image.FORMAT_RGBA8)
	var size := drawing.get_size()
	var image := Image.create_empty(size.x + 2, size.y + 2, false, Image.FORMAT_RGBA8)
	for y: int in size.y:
		for x: int in size.x:
			if drawing.get_pixel(x, y).a > 0.0:
				for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					image.set_pixelv(Vector2i(x + 1, y + 1) + way, RIM)
	image.blend_rect(drawing, Rect2i(Vector2i.ZERO, size), Vector2i.ONE)
	_pictures[name] = ImageTexture.create_from_image(image)
	return _pictures[name]


func _on_dropped(bat: Dictionary) -> void:
	var at := _place(bat)
	_hit.append({"at": at, "age": 0.0, "side": 1.0 if bat.lane > 0.5 else -1.0})
	var cell := Vector2i(((at + _corner) / BLOCK).floor())
	_loot.pop(bat.item, cell, 1 if bat.item == Bag.GOLD else bat.count)
	_bits.shout(at + _corner - Vector2(0.0, 14.0), "+%d" % bat.count, COLOR)
	Sounds.play("bat", 0.7)
	Input.vibrate_handheld(20)
