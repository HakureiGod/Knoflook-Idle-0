class_name MineEventShow
extends RefCounted
## The events on the screen: a rumble with the name, a bar for the time that is left, and what each one
## does to the room.

signal shaken(pixels: float, seconds: float)
signal noted(text: String)

const BLOCK := PixelSize.BLOCK
const FONT := preload("res://assets/fonts/clear_font.woff2")
const FONT_SIZE := 18  # its pixels twice as big, so the name is easy to read
const COLORS: Dictionary[String, Color] = {
	MineEvents.RUSH: Color("ffd23f"), MineEvents.GAS: Color("8bd450"),
	MineEvents.CAVE_IN: Color("e08a5a"), MineEvents.DARK: Color("9db4ff"),
}
const NAME_FOR := 2.4  # seconds
const BAR := Vector2(110, 7)
const BAR_TOP := 24.0  # under the note
const DARK_FADE := 3.0  # higher goes faster
const GAS_COLOR := Color(0.36, 0.62, 0.2, 0.34)
const GAS_EDGE := Color(0.62, 0.86, 0.36, 0.6)
const FLECKS := 4

## How dark it is: 0 to 1. The wall and the glints use this.
var dark := 0.0

var _rules: MineRules
var _bits: MineBits
var _content: Dictionary = AreaList.content("mine").events
var _name := ""
var _color := Color.WHITE
var _name_for := NAME_FOR
var _time := 0.0
var _gas := 0.0
## Clouds of gas that fly up: {at, speed, size, age}.
var _clouds: Array[Dictionary] = []


func _init(rules: MineRules, bits: MineBits) -> void:
	_rules = rules
	_bits = bits
	rules.events.warned.connect(_on_warned)
	rules.events.started.connect(_on_started)
	rules.events.blown.connect(_on_blown)


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, 60.0)
	_name_for += delta
	var events := _rules.events
	dark = move_toward(dark, 1.0 if events.is_on(MineEvents.DARK) and not _rules.caves.is_inside() else 0.0, DARK_FADE * delta)
	_gas = move_toward(_gas, events.gas, 2.0 * delta)
	for cloud: Dictionary in _clouds:
		cloud.age += delta
		cloud.at += cloud.speed * delta
	_clouds = _clouds.filter(func(cloud: Dictionary) -> bool: return cloud.age < 0.9)
	if (events.is_on(MineEvents.CAVE_IN) or events.is_warning()) and randf() < 12.0 * delta:
		_bits.trickle(Vector2i(randi_range(0, MineRules.COLUMNS - 1), _rules.ground.top() - randi_range(3, 7)), Art.picture("blocks_under_1"))


## In the lights, before a lantern goes out it flickers.
func is_lit() -> bool:
	return dark < 0.3 or (dark < 0.9 and fmod(_time, 0.16) < 0.06)


## Behind your Worker. corner: the art pixel of the mine at the top left.
func draw_behind(on: CanvasItem, corner: Vector2i) -> void:
	if _rules.events.is_on(MineEvents.RUSH) and not _rules.caves.is_inside():
		_draw_gold(on, corner)


## Over everything. width: of the picture, in art pixels.
func draw_over(on: CanvasItem, corner: Vector2i, width: int) -> void:
	if not _rules.caves.is_inside():
		_draw_gas(on, corner)
		_draw_bar(on, width)
	if _name_for < NAME_FOR:
		_draw_name(on, width)


func _on_warned(kind: String) -> void:
	_name = _content.names[kind]
	_color = COLORS[kind]
	_name_for = 0.0
	Sounds.play("rumble")
	Input.vibrate_handheld(300)
	shaken.emit(3.0, float(_content.warning))


func _on_started(kind: String) -> void:
	Sounds.play("event_" + kind)
	noted.emit(_content.hints[kind])
	if kind == MineEvents.CAVE_IN:
		shaken.emit(4.0, 0.5)


func _on_blown(is_gone: bool) -> void:
	Sounds.play("event_gas", 0.6)
	var floor_y := _rules.ground.floor_row() * BLOCK
	for number: int in 26 if is_gone else 9:
		_clouds.append({"at": Vector2(randf_range(0, MineRules.COLUMNS * BLOCK), floor_y - randf_range(0, _height() + 10.0)),
			"speed": Vector2(randf_range(-30, 30), randf_range(-260, -120)), "size": randf_range(5, 11), "age": randf_range(0.0, 0.2)})
	if is_gone:
		Sounds.play("bonus")
		var at := Vector2(_rules.digger.x + 0.5, _rules.digger.y) * BLOCK
		_bits.shout(at + Vector2(0.0, -44.0), "Fresh air!", COLORS[MineEvents.GAS])
		_bits.shout(at + Vector2(0.0, -34.0), "+%d gold" % int(_content.gas_bonus.gold), Color.WHITE)


func _height() -> float:
	return _gas * (_rules.ground.floor_row() - _rules.ground.top() + 0.5) * BLOCK


## Gold flecks that twinkle in all dirt of the room, each block in its own way.
func _draw_gold(on: CanvasItem, corner: Vector2i) -> void:
	for cell: Vector2i in _rules.ground.dirt_left():
		var origin := _rules.ground.origin(cell)
		for number: int in FLECKS:
			var where := absi(hash(Vector3i(origin.x, origin.y, number)))
			var at := Vector2(cell * BLOCK - corner) + Vector2(4 + where % 22, 7 + where / 100 % 20)
			var is_bright := fmod(_time + where % 97 / 97.0, 0.8) < 0.25
			on.draw_rect(Rect2(at + Vector2(-1, 0), Vector2(4, 2)), Color("8a5a12"))
			on.draw_rect(Rect2(at, Vector2(2, 2)) if not is_bright else Rect2(at + Vector2(-1, -1), Vector2(3, 3)),
				Color("fff3b0") if is_bright else COLORS[MineEvents.RUSH])


## The gas has a wavy top, and bubbles rise in it.
func _draw_gas(on: CanvasItem, corner: Vector2i) -> void:
	var height := _height()
	if height > 1.0:
		var bottom := _rules.ground.floor_row() * BLOCK - corner.y
		for x: int in range(0, MineRules.COLUMNS * BLOCK, 4):
			var top := roundf(bottom - height + 3.0 * sin(x * 0.07 + _time * 2.2) + 2.0 * sin(x * 0.16 - _time * 3.1))
			on.draw_rect(Rect2(x - corner.x, top, 4, bottom - top), GAS_COLOR)
			on.draw_rect(Rect2(x - corner.x, top, 4, 2), GAS_EDGE)
		for number: int in 9:
			var share := fmod(_time * (0.25 + number % 3 * 0.09) + number * 0.37, 1.0)
			var size := 2.0 + number % 3
			var at := Vector2(number * 21 + 8 + 4.0 * sin(_time * 2.0 + number) - corner.x, bottom - share * height)
			on.draw_rect(Rect2(at.round(), Vector2(size, size)), GAS_EDGE)
	for cloud: Dictionary in _clouds:
		on.draw_circle((cloud.at - Vector2(corner)).round(), roundf(cloud.size * (1.0 - cloud.age / 0.9)), GAS_EDGE)


func _draw_bar(on: CanvasItem, width: int) -> void:
	var kind := _rules.events.kind
	if kind == "" or _rules.events.is_warning():
		return
	var at := Vector2(roundf((width - BAR.x) / 2.0), BAR_TOP)
	var share := _rules.events.share_left()
	var is_nearly_over := share < 0.2 and fmod(_time, 0.4) < 0.2
	on.draw_rect(Rect2(at - Vector2(2, 2), BAR + Vector2(4, 4)), Color.WHITE)
	on.draw_rect(Rect2(at - Vector2(1, 1), BAR + Vector2(2, 2)), Color("1a1420"))
	on.draw_rect(Rect2(at, Vector2(roundf(BAR.x * share), BAR.y)), Color.WHITE if is_nearly_over else COLORS[kind])


## Drops in from above, stays, and shrinks away.
func _draw_name(on: CanvasItem, width: int) -> void:
	var text_width := FONT.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var arrives := minf(1.0, _name_for / 0.25)
	if _name_for > NAME_FOR - 0.4 and fmod(_time, 0.12) < 0.06:
		return
	var at := Vector2(roundf((width - text_width) / 2.0), roundf(lerpf(20.0, 78.0, 1.0 - pow(1.0 - arrives, 3.0))))
	for x: int in [-2, 0, 2]:
		for y: int in [-2, 0, 2, 4]:
			on.draw_string(FONT, at + Vector2(x, y), _name, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color.BLACK)
	on.draw_string(FONT, at, _name, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, _color)
