class_name MineDeepShow
extends RefCounted
## The events of The Caverns on the screen: bats, the water of a flood, and a line of glow worms.

signal noted(text: String)

const BLOCK := PixelSize.BLOCK
const WATER := Color(0.2, 0.5, 0.78, 0.42)
const WATER_EDGE := Color("bfe6ff")
const BUBBLE := Color(0.75, 0.9, 1.0, 0.7)
const RISES := 0.6  # shares of a room in a second, at most
const DRAINS := 1.6
const WORM := Color("d8ff7a")
const WORM_BODY := Color("6f9a3a")
const HALO := Color(0.75, 1.0, 0.4, 0.13)
const LINE := Color(0.75, 1.0, 0.4, 0.55)
const PRIZES: Dictionary[String, String] = {"iron_ore": "big_iron", "amber": "big_amber"}
const WORMS_ON_BLOCK := 3
const SPARK_LIFE := 0.9

var bats: MineBatsShow

var _rules: MineRules
var _bits: MineBits
var _loot: MineLoot
var _content: Dictionary = AreaList.content("mine").events
var _time := 0.0
## How high the water is, as a share of the room.
var _water := 0.0
var _water_floor := 0
var _water_rows := 1
## The lit blocks a moment ago.
var _lit: Array[Vector2i] = []
## Worms that fly up from a block you dug: {at, speed, age}
var _sparks: Array[Dictionary] = []
var _has_won := false


func _init(rules: MineRules, bits: MineBits, loot: MineLoot) -> void:
	_rules = rules
	_bits = bits
	_loot = loot
	bats = MineBatsShow.new(rules, bits, loot)
	rules.events.warned.connect(func(_kind: String) -> void: _has_won = false)
	rules.events.won.connect(_on_won)
	rules.events.ended.connect(_on_ended)


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, 60.0)
	bats.pass_time(delta)
	var events := _rules.events
	if events.is_on(MineEvents.FLOOD):
		_water_floor = _rules.ground.floor_row()
		_water_rows = _water_floor - _rules.ground.top()
		_water = move_toward(_water, 1.0 - events.share_left(), RISES * delta)
	else:
		_water = move_toward(_water, 0.0, DRAINS * delta)
	var lit := events.trail.cells()
	if lit.size() < _lit.size() and lit.size() > 0:
		Sounds.play("glow", 0.6)
	for cell: Vector2i in _lit:
		if cell not in lit and _rules.is_open_cell(cell):
			_fly_up(cell)
	_lit = lit
	for spark: Dictionary in _sparks:
		spark.age += delta
		spark.at += spark.speed * delta
	_sparks = _sparks.filter(func(spark: Dictionary) -> bool: return spark.age < SPARK_LIFE)


## Over the blocks, under your Worker.
func draw_behind(on: CanvasItem, corner: Vector2i, wall: MineWall) -> void:
	if not _lit.is_empty() and not _rules.is_waiting():
		_draw_trail(on, corner, wall)


## Over everything.
func draw_over(on: CanvasItem, corner: Vector2i, size: Vector2i) -> void:
	if _water > 0.0 and not _rules.caves.is_inside():
		_draw_water(on, corner)
	for spark: Dictionary in _sparks:
		_draw_worm(on, spark.at - Vector2(corner), spark.age < SPARK_LIFE * 0.7 or fmod(spark.age, 0.1) < 0.05)
	bats.draw(on, corner, size)


func _draw_trail(on: CanvasItem, corner: Vector2i, wall: MineWall) -> void:
	var middles: Array[Vector2] = []
	for cell: Vector2i in _lit:
		middles.append(Vector2(cell * BLOCK - corner) + wall.offset_of(cell) + Vector2(BLOCK, BLOCK) / 2.0)
	# Small lights that run along the line, to the end.
	for number: int in middles.size() - 1:
		var steps := maxi(2, roundi(middles[number].distance_to(middles[number + 1]) / 6.0))
		for step: int in steps:
			var share := fmod(step + _time * 3.0, steps) / steps
			on.draw_rect(Rect2(middles[number].lerp(middles[number + 1], share).round(), Vector2(2, 2)), LINE)
	for number: int in middles.size():
		var is_last := number == middles.size() - 1
		var beat := 0.5 + 0.5 * sin(_time * 5.0 - number * 0.9)
		var far := roundf(11.0 + 3.0 * beat + (4.0 if is_last or number == 0 else 0.0))
		on.draw_circle(middles[number].round(), far, HALO)
		on.draw_circle(middles[number].round(), roundf(far * 0.6), HALO)
		if is_last:
			var picture := Art.picture(PRIZES[_rules.events.trail.prize])
			on.draw_texture(picture, (middles[number] - picture.get_size() / 2.0).round())
			continue
		for worm: int in WORMS_ON_BLOCK:
			var angle := worm * TAU / WORMS_ON_BLOCK + _time * 0.7 + number
			_draw_worm(on, middles[number] + Vector2(cos(angle) * 7.0, sin(angle) * 5.0), fmod(_time + worm * 0.31 + number * 0.17, 1.0) < 0.75)


func _draw_worm(on: CanvasItem, at: Vector2, is_bright: bool) -> void:
	on.draw_rect(Rect2(at.round() - Vector2(2, 1), Vector2(6, 4)), Color.BLACK)
	on.draw_rect(Rect2(at.round() - Vector2(1, 0), Vector2(2, 2)), WORM_BODY)
	on.draw_rect(Rect2(at.round() + Vector2(1, 0), Vector2(2, 2)), WORM if is_bright else WORM_BODY)


func _draw_water(on: CanvasItem, corner: Vector2i) -> void:
	var height := _water * _water_rows * BLOCK
	var bottom := _water_floor * BLOCK - corner.y
	for x: int in range(0, MineRules.COLUMNS * BLOCK, 4):
		var top := roundf(minf(bottom, bottom - height + 2.0 * sin(x * 0.08 + _time * 3.0) + sin(x * 0.19 - _time * 4.3)))
		on.draw_rect(Rect2(x - corner.x, top, 4, bottom - top), WATER)
		on.draw_rect(Rect2(x - corner.x, top, 4, 1), WATER_EDGE)
	for number: int in 10:
		var share := fmod(_time * (0.3 + number % 4 * 0.08) + number * 0.37, 1.0)
		var at := Vector2(number * 19 + 9 + 3.0 * sin(_time * 3.0 + number) - corner.x, bottom - share * height)
		on.draw_rect(Rect2(at.round(), Vector2(2, 2)), BUBBLE)


func _fly_up(cell: Vector2i) -> void:
	for number: int in WORMS_ON_BLOCK:
		_sparks.append({"at": (Vector2(cell) + Vector2(0.5, 0.5)) * BLOCK + Vector2(number * 7 - 7, 0.0),
			"speed": Vector2(randf_range(-25, 25), randf_range(-70, -40)), "age": randf_range(0.0, 0.2)})


func _on_won(kind: String, gives: Dictionary) -> void:
	_has_won = true
	Sounds.play("bonus")
	Input.vibrate_handheld(80)
	var middle := Vector2(_rules.digger.x + 0.5, _rules.digger.y) * BLOCK
	_bits.shout(middle + Vector2(0.0, -44.0), "In time!" if kind == MineEvents.FLOOD else "Big find!", MineEventShow.COLORS[kind])
	for item: String in gives:
		_bits.shout(middle + Vector2(0.0, -34.0), "+%d %s" % [gives[item], Content.item(item).name.to_lower()], Color.WHITE)
		middle.y += 10.0
		_loot.pop(item, _rules.digger + Vector2i.DOWN, mini(gives[item], 6))


func _on_ended(kind: String) -> void:
	if kind == MineEvents.BATS and _rules.events.bats.hits > 0:
		noted.emit("%d of %d bats dropped it" % [_rules.events.bats.hits, _rules.events.bats.count()])
	elif kind == MineEvents.FLOOD and not _has_won:
		Sounds.play("splash", 0.6)
		noted.emit("The water drains away")
	elif kind == MineEvents.WORMS and not _has_won:
		noted.emit("The glow worms are gone")
