class_name MineBlastShow
extends RefCounted
## Your dynamite: you throw it at the middle of what is left, it burns for a moment, and everything breaks. While it
## is in the air the mine waits, and nothing is used up until the bang.

signal thrown
signal shaken(pixels: float, seconds: float)
signal struck(result: Dictionary)

const BLOCK := PixelSize.BLOCK
const FLIES := 0.45  # seconds
const BURNS := 0.85
const OVER := 46.0  # art pixels up
const BLINKS: Array[String] = ["bomb_1", "bomb_2", "bomb_3", "bomb_4"]
const LAST := 0.12  # seconds that it is white, before the bang
const RING_FOR := 0.45
const RING_GROWS := 190.0  # art pixels
const RING_SPEED := 420.0  # how fast the blocks break, from the middle on
const FIRE: Array[Color] = [Color.WHITE, Color("fee761"), Color("f77622"), Color("9e2835")]

var _rules: MineRules
var _digger: MineDigger
var _bits: MineBits
var _strikes: MineStrikes
var _from := Vector2.ZERO
var _to := Vector2.ZERO
## Seconds since you threw it, or -1.
var _age := -1.0
var _ring := RING_FOR


func _init(rules: MineRules, digger: MineDigger, bits: MineBits, strikes: MineStrikes) -> void:
	_rules = rules
	_digger = digger
	_bits = bits
	_strikes = strikes


func is_active() -> bool:
	return _age >= 0.0


func throw() -> void:
	if is_active() or _strikes.is_busy() or not _rules.things.can_use(MineThings.DYNAMITE):
		return
	_age = 0.0
	_from = _digger.middle()
	_to = Vector2.ZERO
	var left := _rules.ground.dirt_left()
	for cell: Vector2i in left:
		_to += (Vector2(cell) + Vector2(0.5, 0.5)) * BLOCK / left.size()
	_digger.swing_at(Vector2i((_to / BLOCK).floor()), _rules.digger)
	Sounds.play("dash", 0.7)
	thrown.emit()


## You looked away before the bang: you still have it.
func forget() -> void:
	if is_active():
		_age = -1.0
		_rules.is_paused = false


func pass_time(delta: float) -> void:
	_ring += delta
	if not is_active():
		return
	var before := _age
	_age += delta
	if before < FLIES and _age >= FLIES:
		Sounds.play("fuse")
	if _age >= FLIES + BURNS:
		_age = -1.0
		_bang()


func _bang() -> void:
	var result := _rules.things.blast()
	if result.is_empty():
		return
	_ring = 0.0
	Sounds.play("boss_slam")
	Sounds.play("collapse")
	Input.vibrate_handheld(350)
	shaken.emit(9.0, 0.6)
	for hit: Dictionary in result.hits:
		_strikes.show_later(hit, _to.distance_to((Vector2(hit.cell) + Vector2(0.5, 0.5)) * BLOCK) / RING_SPEED)
	_bits.shout(_to, "BOOM!", FIRE[1])
	struck.emit(result)


func draw(on: CanvasItem, corner: Vector2i) -> void:
	if is_active():
		_draw_bomb(on, corner)
	if _ring < RING_FOR:
		var share := _ring / RING_FOR
		var middle := (_to - Vector2(corner)).round()
		for number: int in FIRE.size():
			var wide := roundf(RING_GROWS * share * (1.0 - number * 0.14))
			var thick := roundf((1.0 - share) * 16.0)
			if thick >= 1.0:
				on.draw_arc(middle, wide, 0.0, TAU, 40, FIRE[FIRE.size() - 1 - number], thick)


func _draw_bomb(on: CanvasItem, corner: Vector2i) -> void:
	var share := minf(1.0, _age / FLIES)
	var at := _from.lerp(_to, share) - Vector2(corner) - Vector2(0.0, sin(share * PI) * OVER)
	var left := FLIES + BURNS - _age
	var name := "bomb_6"
	if left > LAST:
		# The closer to the bang, the faster it blinks.
		var beat := 0.3 if left > BURNS * 0.5 else 0.14
		name = BLINKS[int(fmod(left, beat) / beat * BLINKS.size())]
	var picture := Art.picture(name)
	at = (at - picture.get_size() / 2.0).round()
	if left < BURNS:
		at += Vector2(randi_range(-1, 1), 0)
	on.draw_texture(picture, at)
