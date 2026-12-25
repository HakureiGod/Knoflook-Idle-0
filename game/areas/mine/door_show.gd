class_name MineDoorShow
extends RefCounted
## The mystery door on the screen: it rises out of the stone floor and waits. Tap it to go in, tap beside it to go on.

signal shaken(pixels: float, seconds: float)
signal noted(text: String)
## Your Worker went in: time for the vault.
signal entered

enum State { AWAY, RISING, STANDING, WALKING, OPENING, INSIDE, SINKING }

const BLOCK := PixelSize.BLOCK
const RISES_FOR := 0.7
const SINKS_FOR := 0.35
const OPENS_FOR := 0.5
## You may still be digging fast when the door comes. A tap beside it only counts after a while, and after a
## short pause, so you never leave it by accident.
const LEAVE_FROM := 1.0
const PAUSE := 0.5
const HAND_FROM := 1.6
const ROOM := 8.0  # art pixels around the door where a tap still counts
const COLUMNS_AWAY: Array[int] = [4, 1]
const HOLE_AT := Vector2(5, 5)
const BARS_AT := Vector2(5, 4)

var state := State.AWAY

var _rules: MineRules
var _digger: MineDigger
var _bits: MineBits
var _column := 0
var _for := 0.0  # seconds in this state
var _quiet_for := 0.0  # seconds since your last tap
## If your finger came down while the door stood there. The one you were digging with doesn't count.
var _is_pressed := false
var _time := 0.0


func _init(rules: MineRules, digger: MineDigger, bits: MineBits) -> void:
	_rules = rules
	_digger = digger
	_bits = bits


func is_active() -> bool:
	return state != State.AWAY or _rules.door.is_here()


func hides_worker() -> bool:
	return state == State.INSIDE


## Where the hand points, or INF when it isn't needed.
func hand_place() -> Vector2:
	return _middle() if state == State.STANDING and _for > HAND_FROM else Vector2.INF


func press() -> void:
	_is_pressed = state == State.STANDING


## You let go of the screen, soon or late. at: in art pixels of the mine.
func tap(at: Vector2) -> void:
	var was_quiet_for := _quiet_for
	_quiet_for = 0.0
	if state != State.STANDING or not _is_pressed:
		return
	if _place().grow(ROOM).has_point(at):
		_rules.move_to(Vector2i(_column, _rules.ground.floor_row() - 1))
		_digger.enter_cave(_digger.feet)
		_digger.walk(_middle().x, _floor())
		_go(State.WALKING)
	elif _for > LEAVE_FROM and was_quiet_for > PAUSE:
		_sink()


## The vault closed. If you didn't choose, the door still stands there.
func come_out() -> void:
	_digger.leave_cave()
	if _rules.door.is_here():
		_go(State.STANDING)
	else:
		_sink()


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, 60.0)
	_for += delta
	_quiet_for += delta
	match state:
		State.AWAY:
			if _rules.door.is_here() and _digger.is_there():
				_rise()
		State.RISING:
			if randf() < 20.0 * delta:
				_bits.trickle(Vector2i(_column, _rules.ground.floor_row() - 2), MineLook.at("blocks_deep_1", _rules.ground.top()))
			if _for >= RISES_FOR:
				_bits.landing(Vector2i(_column, _rules.ground.floor_row() - 1), 0.7)
				Sounds.play("thud", 0.6)
				noted.emit("Tap the door, or beside it")
				_go(State.STANDING)
		State.WALKING:
			if not _digger.is_walking():
				Sounds.play("door_open")
				_go(State.OPENING)
		State.OPENING:
			if _for >= OPENS_FOR:
				_go(State.INSIDE)
				entered.emit()
		State.SINKING:
			if _for >= SINKS_FOR:
				_go(State.AWAY)
				_rules.door.pass_by(_rules)


## Behind your Worker. corner: the art pixel of the mine at the top left.
func draw(on: CanvasItem, corner: Vector2i) -> void:
	if state == State.AWAY:
		return
	var frame := Art.picture("door_frame")
	var share := 1.0
	if state == State.RISING:
		share = minf(1.0, _for / RISES_FOR)
	elif state == State.SINKING:
		share = 1.0 - minf(1.0, _for / SINKS_FOR)
	var up := roundf(frame.get_height() * share)
	var at := (_place().position - Vector2(corner)).round() + Vector2(0.0, frame.get_height() - up)
	if state == State.RISING:
		at.x += randi_range(-1, 1)
	_draw_part(on, "door_black", at + HOLE_AT, 0.0, up - HOLE_AT.y)
	var open := 0.0
	if state == State.OPENING:
		open = roundf(minf(1.0, _for / OPENS_FOR * 1.4) * 34.0)
	elif state == State.INSIDE:
		open = 34.0
	_draw_part(on, "door_bars", at + BARS_AT, open, up - BARS_AT.y)
	_draw_part(on, "door_frame", at, 0.0, up)
	if state == State.STANDING:
		_draw_sparkles(on, at)


## The part of a picture from this row on, and nothing under the floor.
func _draw_part(on: CanvasItem, id: String, at: Vector2, from: float, most: float) -> void:
	var picture := Art.picture(id)
	var height := minf(picture.get_height() - from, most)
	if height > 0.0:
		var size := Vector2(picture.get_width(), height)
		on.draw_texture_rect_region(picture, Rect2(at, size), Rect2(Vector2(0.0, from), size))


func _draw_sparkles(on: CanvasItem, at: Vector2) -> void:
	for number: int in 4:
		var beat := int(_time * 7.0 + number * 2.3) % 7
		if beat < 3:
			var picture := Art.picture("sparkle_%d" % (beat + 1))
			var place := absi(hash(Vector2i(number, int(_time + number * 0.33))))
			on.draw_texture(picture, (at + Vector2(place % 28, place / 100 % 34) - picture.get_size() / 2.0).round())


func _rise() -> void:
	_column = COLUMNS_AWAY[0] if _rules.digger.x < MineRules.COLUMNS / 2 else COLUMNS_AWAY[1]
	Sounds.play("door")
	Input.vibrate_handheld(200)
	shaken.emit(2.0, RISES_FOR)
	_go(State.RISING)


func _sink() -> void:
	Sounds.play("door", 0.5)
	shaken.emit(1.5, SINKS_FOR)
	_go(State.SINKING)


func _go(to: State) -> void:
	state = to
	_for = 0.0


func _floor() -> float:
	return _rules.ground.floor_row() * BLOCK


func _place() -> Rect2:
	var size := Art.picture("door_frame").get_size()
	return Rect2(Vector2((_column + 0.5) * BLOCK - size.x / 2.0, _floor() - size.y + 1.0), size)


func _middle() -> Vector2:
	return _place().get_center()
