class_name ForestEffects
extends RefCounted
## What moves over the clearing: beams of sun, dust in the light, chips, leaves, logs that slide to you, and words.

const DROPS: Array[Color] = [Color("d6eefc"), Color("8fd6de"), Color.WHITE]
const FONT := preload("res://assets/fonts/clear_font.woff2")
const FONT_SIZE := 9
const GRAVITY := 260.0  # art pixels per second, twice
const SUN := Color(1.0, 0.96, 0.7, 0.13)
const MOTE := Color("fff6c8")
const FIREFLY := Color("d8ff6a")
const MOTES := 22
const MOTES_IN := Vector2(17.0, 24.0)  # metres
const BEAM_LEANS := 74.0
const BEAM_HIGH := 330.0
const CHIP := Color("c98c58")
const CHIP_DARK := Color("743f39")
const STONE := Color("c0cbdc")
const STONE_DARK := Color("5a6988")
const TEXT_FOR := 0.8
const LOG_LIES := 0.45  # seconds before it comes to you
const LOG_SLIDES := 0.4
const GO_FOR := 0.5
const MOST := 90

var _world: ForestWorld
var _look: Dictionary = AreaList.content("forest").look
## 0 by day, 1 at night.
var dark := 0.0

var _time := 0.0
## {at, speed, floor, color, size, age, lives, floats}. All in art pixels, seen from a place on the ground.
var _pieces: Array[Dictionary] = []
var _logs: Array[Dictionary] = []
var _words: Array[Dictionary] = []
var _goal := Vector2.ZERO
var _goal_for := 9.0

## A log arrived in your bag.
signal log_came(from: Vector2)


func _init(world: ForestWorld) -> void:
	_world = world


func show_goal(place: Vector2) -> void:
	_goal = place
	_goal_for = 0.0


## A new word takes the place of the one that was there.
func say(place: Vector2, high: float, text: String, color: Color) -> void:
	_words = _words.filter(func(word: Dictionary) -> bool: return word.place != place)
	_words.append({"place": place, "high": high, "text": text, "color": color, "age": 0.0})


## Chips of wood from where the axe hits. way: to which side they fly.
func chips(place: Vector2, way: int, count: int) -> void:
	for number: int in count:
		_add(place, Vector2(-way * 6.0, -9.0), Vector2(-way * randf_range(15.0, 70.0), randf_range(-95.0, -35.0)),
			CHIP if number % 3 else CHIP_DARK, randi_range(1, 3), 0.7, false)


## Bits of old stone. way: to which side they fly.
func stones(place: Vector2, way: int, count: int) -> void:
	for number: int in count:
		_add(place, Vector2(way * 6.0, -5.0), Vector2(way * randf_range(10.0, 60.0), randf_range(-90.0, -30.0)),
			STONE if number % 3 else STONE_DARK, randi_range(1, 3), 0.7, false)


## Leaves that whirl down. kind: of which tree. high: how high they start.
func leaves(kind: Dictionary, place: Vector2, high: float, wide: float, count: int) -> void:
	for number: int in count:
		_add(place, Vector2(randf_range(-wide, wide), -high + randf_range(-9.0, 9.0)), Vector2(randf_range(-26.0, 26.0), randf_range(-34.0, 6.0)),
			Color(kind.leaves[randi() % 3]), randi_range(2, 3), randf_range(0.9, 1.7), true)


## Drops of water around your feet.
func splash(place: Vector2, count: int) -> void:
	for number: int in count:
		_add(place, Vector2(randf_range(-7.0, 7.0), -2.0), Vector2(randf_range(-26.0, 26.0), randf_range(-62.0, -30.0)), DROPS[number % DROPS.size()], 1 + number % 2, 0.45, false)


## The tree lies here and breaks into logs. to: gives where whoever gets them is.
func drop_logs(picture: String, to: Callable, place: Vector2, side: int, count: int) -> void:
	for number: int in count:
		var along := side * (0.7 + number * 0.75) if side else (number - (count - 1) / 2.0) * 0.6
		_logs.append({"picture": picture, "to": to, "place": place + Vector2(along, randf_range(-0.2, 0.3)), "age": -0.07 * number, "high": randf_range(12.0, 20.0)})


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, 600.0)
	_goal_for += delta
	for piece: Dictionary in _pieces:
		piece.age += delta
		piece.speed.y += (GRAVITY * 0.18 if piece.floats else GRAVITY) * delta
		if piece.floats:
			piece.speed.y = minf(piece.speed.y, 24.0)
			piece.at.x += sin(piece.age * 7.0 + piece.floor) * 14.0 * delta
		piece.at += piece.speed * delta
		if piece.at.y >= piece.floor:
			piece.at.y = piece.floor
			piece.speed = Vector2.ZERO
	_pieces = _pieces.filter(func(piece: Dictionary) -> bool: return piece.age < piece.lives)
	for one: Dictionary in _logs:
		one.age += delta
		if one.age >= LOG_LIES + LOG_SLIDES:
			log_came.emit(one.place)
	_logs = _logs.filter(func(one: Dictionary) -> bool: return one.age < LOG_LIES + LOG_SLIDES)
	for word: Dictionary in _words:
		word.age += delta
	_words = _words.filter(func(word: Dictionary) -> bool: return word.age < TEXT_FOR)


func draw(on: CanvasItem) -> void:
	_draw_sun(on)
	if _goal_for < GO_FOR:
		var at := _world.on_screen(_goal).round()
		var wide := roundf(7.0 * (1.0 - _goal_for / GO_FOR)) + 2.0
		for side: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -0.7), Vector2(0, 0.7)]:
			on.draw_rect(Rect2((at + side * wide).round() - Vector2(1, 1), Vector2(2, 2)), Color.WHITE)
	for piece: Dictionary in _pieces:
		var at: Vector2 = (_world.on_screen(piece.place) + piece.at).round()
		on.draw_rect(Rect2(at, Vector2(piece.size, piece.size if not piece.floats else maxi(1, piece.size - 1))), piece.color)
	for one: Dictionary in _logs:
		_draw_log(on, one)
	for word: Dictionary in _words:
		_draw_word(on, word)


func _add(place: Vector2, at: Vector2, speed: Vector2, color: Color, size: int, lives: float, floats: bool) -> void:
	if _pieces.size() < MOST:
		_pieces.append({"place": place, "at": at, "speed": speed, "floor": randf_range(-3.0, 5.0), "color": color, "size": size,
			"age": 0.0, "lives": lives, "floats": floats})


func _draw_sun(on: CanvasItem) -> void:
	var near := Rect2(Vector2.ZERO, on.get_viewport_rect().size).grow(BEAM_HIGH)
	for beam: Array in _look.beams:
		var foot := _world.on_screen(Vector2(beam[0], beam[1])).round()
		if not near.has_point(foot):
			continue
		var wide := roundf(beam[2] * 10.0)
		var top := foot + Vector2(BEAM_LEANS, -BEAM_HIGH)
		var color := SUN
		color.a *= (0.8 + 0.2 * sin(_time * 0.5 + beam[0])) * (1.0 - dark)
		on.draw_colored_polygon(PackedVector2Array([top, top + Vector2(wide * 0.6, 0.0), foot + Vector2(wide, 0.0), foot - Vector2(wide * 0.2, 0.0)]), color)
	for number: int in MOTES:
		# They stay where they are, but there are always some where you look.
		var from := _world.middle() - MOTES_IN / 2.0
		var place := from + (Vector2(number * 5.3 + _time * 0.12, number * 7.7) - from).posmodv(MOTES_IN)
		var high := 10.0 + fmod(number * 13.0 + _time * 3.0, 46.0)
		if dark > 0.5:
			_draw_firefly(on, place, number)
		elif sin(_time * 1.1 + number * 2.0) > -0.3:
			on.draw_rect(Rect2((_world.on_screen(place) - Vector2(4.0 * sin(_time * 0.6 + number), high)).round(), Vector2.ONE), MOTE)


## It wanders around, and lights up now and then.
func _draw_firefly(on: CanvasItem, place: Vector2, number: int) -> void:
	var glow := sin(_time * 1.6 + number * 1.7)
	if glow < 0.1:
		return
	var at := _world.on_screen(place) - Vector2(9.0 * sin(_time * 0.7 + number), 9.0 + 6.0 * sin(_time * 0.9 + number * 3.0) + number % 5 * 4.0)
	at = at.round()
	if glow > 0.6:
		on.draw_rect(Rect2(at - Vector2(1, 0), Vector2(4, 2)), Color(FIREFLY, 0.35))
		on.draw_rect(Rect2(at - Vector2(0, 1), Vector2(2, 4)), Color(FIREFLY, 0.35))
	on.draw_rect(Rect2(at, Vector2(2, 2)), FIREFLY)


## It hops out of the tree, lies there a moment, and slides to you.
func _draw_log(on: CanvasItem, one: Dictionary) -> void:
	if one.age < 0.0:
		return
	var picture := Art.picture(one.picture)
	var at := _world.on_screen(one.place)
	var hop := maxf(0.0, 1.0 - one.age / LOG_LIES * 1.3)
	at.y -= roundf(one.high * sin(hop * PI))
	var share := clampf((one.age - LOG_LIES) / LOG_SLIDES, 0.0, 1.0)
	at = at.lerp(_world.on_screen(one.to.call()) - Vector2(0.0, 9.0), share * share)
	on.draw_texture(picture, (at - Vector2(picture.get_width() / 2.0, picture.get_height())).round())


## A small text with a dark edge. at: its middle, below.
func draw_text(on: CanvasItem, at: Vector2, text: String, color: Color) -> void:
	at = (at - Vector2(FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x / 2.0, 0.0)).round()
	for side: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1)]:
		on.draw_string(FONT, at + side, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color.BLACK)
	on.draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)


func _draw_word(on: CanvasItem, word: Dictionary) -> void:
	if word.age > TEXT_FOR - 0.2 and fmod(word.age, 0.08) < 0.04:
		return
	var wide := FONT.get_string_size(word.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x / 2.0 + 3.0
	var at := _world.on_screen(word.place) - Vector2(0.0, word.high + 14.0 * minf(1.0, word.age / 0.3))
	at.x = clampf(at.x, wide, on.get_viewport_rect().size.x - wide)
	draw_text(on, at, word.text, word.color)
