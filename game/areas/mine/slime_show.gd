class_name MineSlimeShow
extends RefCounted
## The slimes of The Caverns: they jump out of the dirt, hop around, and burst when you tap them enough.

signal noted(text: String)

const BLOCK := PixelSize.BLOCK
## Your blue slime in green, so you see it against the cold stone.
const GREEN: Dictionary[Color, Color] = {
	Color8(40, 92, 196): Color("3f9a3a"), Color8(36, 159, 222): Color("83d24b"),
	Color8(20, 52, 100): Color("1d4f2a"), Color8(167, 202, 220): Color("e4ffc4"),
}
const HOPS_FOR := 0.5  # seconds
const HOPS_HIGH := 26.0  # art pixels
const FALLS := 420.0  # art pixels in a second
## A finger this close to it hits it, in art pixels.
const NEAR := 13.0
const HOLD_EVERY := 0.3
const FLASH := 0.1
const SQUASH := 0.22
const DROPS := 12
const DROP_LIFE := 0.7
const GRAVITY := 380.0
const HURRY := 3.0  # it blinks this many seconds before it goes
const GIVES_COLOR := Color("b8f07a")

static var _pictures: Dictionary[String, Texture2D] = {}

var _rules: MineRules
var _bits: MineBits
var _loot: MineLoot
## {slime, feet, from, hop: seconds, or -1 on the ground, hit: seconds since the last tap, age}
var _shown: Array[Dictionary] = []
var _drops: Array[Dictionary] = []
var _rest := 0.0
var _is_shown := true


func _init(rules: MineRules, bits: MineBits, loot: MineLoot) -> void:
	_rules = rules
	_bits = bits
	_loot = loot
	rules.slimes.came.connect(_on_came)
	rules.slimes.hopped.connect(_on_hopped)
	rules.slimes.struck.connect(_on_struck)
	rules.slimes.went.connect(func(slime: Dictionary) -> void:
		for shown: Dictionary in _shown:
			if shown.slime == slime:
				_splash(shown.feet, 5)
				_play("slime", 0.3))


func show_now(shown: bool) -> void:
	_is_shown = shown
	_shown.clear()
	_drops.clear()
	for slime: Dictionary in _rules.slimes.here:
		_shown.append({"slime": slime, "feet": _place(slime), "from": _place(slime), "hop": -1.0, "hit": 1.0, "age": 1.0})


## Your finger is here, in art pixels of the mine. True when that is for a slime, and not for digging.
func tap(at: Vector2) -> bool:
	var shown := _at(at)
	if shown.is_empty():
		return false
	_rest = HOLD_EVERY
	_rules.slimes.strike(shown.slime)
	return true


## The same while you hold: a hit now and then.
func hold(at: Vector2) -> bool:
	return tap(at) if _rest <= 0.0 else not _at(at).is_empty()


func _at(at: Vector2) -> Dictionary:
	for shown: Dictionary in _shown:
		if shown.slime in _rules.slimes.here and at.distance_to(shown.feet - Vector2(0.0, 7.0)) < NEAR + 7.0:
			return shown
	return {}


func pass_time(delta: float) -> void:
	_rest = maxf(0.0, _rest - delta)
	_shown = _shown.filter(func(shown: Dictionary) -> bool: return shown.slime in _rules.slimes.here)
	for shown: Dictionary in _shown:
		shown.age += delta
		shown.hit += delta
		var goal := _place(shown.slime)
		if shown.hop >= 0.0:
			shown.hop += delta
			var share := minf(1.0, shown.hop / HOPS_FOR)
			shown.feet = (shown.from as Vector2).lerp(goal, share) - Vector2(0.0, sin(share * PI) * HOPS_HIGH)
			if share == 1.0:
				shown.hop = -1.0
				shown.hit = minf(shown.hit, 0.12)  # it lands flat
		else:
			shown.feet = Vector2(goal.x, move_toward(shown.feet.y, goal.y, FALLS * delta))
	for drop: Dictionary in _drops:
		drop.age += delta
		drop.speed.y += GRAVITY * delta
		var next: Vector2 = drop.at + drop.speed * delta
		if _bits.is_free(next):
			drop.at = next
		else:
			drop.speed = Vector2.ZERO
	_drops = _drops.filter(func(drop: Dictionary) -> bool: return drop.age < DROP_LIFE)


func draw(on: CanvasItem, corner: Vector2i) -> void:
	for drop: Dictionary in _drops:
		var size := ceilf(4.0 * (1.0 - drop.age / DROP_LIFE))
		on.draw_rect(Rect2((drop.at - Vector2(corner)).round() - Vector2.ONE, Vector2(size + 2.0, size + 2.0)), Color.BLACK)
		on.draw_rect(Rect2((drop.at - Vector2(corner)).round(), Vector2(size, size)), drop.color)
	if _rules.is_waiting():
		return
	for shown: Dictionary in _shown:
		if shown.slime.stays < HURRY and fmod(shown.slime.stays, 0.3) < 0.1:
			continue
		var look := "ground"
		if shown.hop >= 0.0:
			look = "jump" if shown.hop < HOPS_FOR * 0.55 else "fall"
		var shape := picture(look)
		var size := shape.get_size()
		var flat := roundf(3.0 * maxf(0.0, 1.0 - shown.hit / SQUASH)) if look == "ground" else 0.0
		if look == "ground" and fmod(shown.age, 1.2) < 0.5:
			flat = maxf(flat, 1.0)  # it breathes
		var place := Rect2((shown.feet - Vector2(corner) - Vector2(size.x / 2.0 + flat, size.y - flat)).round(), size + Vector2(flat * 2.0, -flat))
		on.draw_texture_rect(shape, place, false, Color(2.2, 2.2, 2.2) if shown.hit < FLASH and shown.slime.taps < _most() else Color.WHITE)
		if shown.slime.taps < _most():
			draw_taps(on, Vector2(place.get_center().x, place.position.y - 6.0).round(), shown.slime.taps, _most())


## A dot for each tap it still takes.
static func draw_taps(on: CanvasItem, at: Vector2, left: int, most: int) -> void:
	var from := at - Vector2(most * 2.0, 0.0)
	for number: int in most:
		on.draw_rect(Rect2(from + Vector2(number * 4.0, 0.0), Vector2(5, 5)), Color.BLACK)
	for number: int in left:
		on.draw_rect(Rect2(from + Vector2(number * 4.0 + 1.0, 1.0), Vector2(3, 3)), GIVES_COLOR)


func _on_came(slime: Dictionary) -> void:
	if not _is_shown:
		return
	var from := _place(slime)
	_shown.append({"slime": slime, "feet": from, "from": from, "hop": 0.0, "hit": 1.0, "age": 0.0})
	_splash(from, 5)
	_play("slime", 0.7)
	if _rules.slimes.beaten < 3:
		noted.emit("A slime! Tap it")


func _on_hopped(slime: Dictionary) -> void:
	for shown: Dictionary in _shown:
		if shown.slime == slime:
			shown.from = shown.feet
			shown.hop = 0.0
	_play("slime", 0.15)


func _on_struck(slime: Dictionary, gives: Dictionary) -> void:
	for shown: Dictionary in _shown:
		if shown.slime != slime:
			continue
		shown.hit = 0.0
		_play("slime")
		Input.vibrate_handheld(15)
		_splash(shown.feet, 3 if gives.is_empty() else DROPS)
		if gives.is_empty():
			continue
		_play("slime_pop")
		Input.vibrate_handheld(50)
		var cell := Vector2i((shown.feet / BLOCK).floor()) + Vector2i.UP
		_bits.shout(shown.feet - Vector2(0.0, 24.0), "+%d gold" % gives[Bag.GOLD], GIVES_COLOR)
		for item: String in gives:
			_loot.pop(item, cell, mini(gives[item], 5))


func _splash(at: Vector2, count: int) -> void:
	for number: int in count:
		_drops.append({"at": at - Vector2(randf_range(-6, 6), randf_range(3, 9)), "age": randf_range(0.0, 0.25),
			"speed": Vector2(randf_range(-80, 80), randf_range(-150, -50)), "color": GREEN.values()[randi_range(0, 1)]})


## Where its feet belong: on top of its column.
func _place(slime: Dictionary) -> Vector2:
	return Vector2((slime.column + 0.5) * BLOCK, (_rules.top_of(slime.column).y + 1) * BLOCK)


func _most() -> int:
	return int(AreaList.content("mine").slimes.taps)


func _play(sound: String, loud := 0.8) -> void:
	if _is_shown:
		Sounds.play(sound, loud)


static func picture(look: String) -> Texture2D:
	if not _pictures.has(look):
		_pictures[look] = MineLook.recolored(Art.picture("slime_" + look), GREEN)
	return _pictures[look]
