class_name MineCaveGamesShow
extends RefCounted
## The pool and the slime nest on the screen. In the pool, bubbles come up in one spot after the other: tap there in
## time. In the nest you tap three slimes, and then the chest opens.

signal noted(text: String)
## Something for your book came up.
signal found(find: String, full: String)
## The last slime is gone.
signal nest_cleared

const BLOCK := PixelSize.BLOCK
const SPOTS := 5
const BUBBLES_FOR := 1.7  # seconds to tap it
const QUIET_FOR := Vector2(0.5, 1.1)
const FIRST_AFTER := 1.0
const NEAR := 19.0  # art pixels
const DEEP := 13.0
const WATER := Color("3b7fae")
const WATER_LOW := Color("27597f")
const SHINE := Color("bfe6ff")
const RIM := Color("8fa3b8")
const SPLASH_LIFE := 0.5
const GRAVITY := 380.0
const HOP_EVERY := 1.1
const HOP_FOR := 0.45
const HOP_HIGH := 17.0
const FLASH := 0.1
const POPS := 10
const COLOR := Color("8fe0ff")

var _rules: MineRules
var _bits: MineBits
var _loot: MineLoot
var _time := 0.0
## The pool of this cave, also when nothing comes up any more.
var _has_pool := false
var _place := 0
var _bubbles := 0.0  # how long this one has been here, below 0 it still has to come
var _drops: Array[Dictionary] = []
## Seconds since your last tap on each slime.
var _hits: Array[float] = []


func _init(rules: MineRules, bits: MineBits, loot: MineLoot) -> void:
	_rules = rules
	_bits = bits
	_loot = loot


## If something waits here for your taps.
func is_on() -> bool:
	return _rules.caves.next().get("kind", "") in [MineCaves.POOL, MineCaves.NEST]


func enter() -> void:
	var kind: String = _rules.caves.next().get("kind", "")
	_has_pool = kind == MineCaves.POOL
	_bubbles = -FIRST_AFTER
	_drops.clear()
	_hits.assign([1.0, 1.0, 1.0])
	if kind == MineCaves.POOL:
		_move_bubbles()
		noted.emit("Tap where it bubbles")
	elif kind == MineCaves.NEST:
		noted.emit("A slime nest! Tap them")


## can_start: you are in, and can see all of it.
func pass_time(delta: float, can_start: bool) -> void:
	_time = fmod(_time + delta, 60.0)
	for number: int in _hits.size():
		_hits[number] += delta
	for drop: Dictionary in _drops:
		drop.age += delta
		drop.speed.y += GRAVITY * delta
		drop.at += drop.speed * delta
	_drops = _drops.filter(func(drop: Dictionary) -> bool: return drop.age < SPLASH_LIFE)
	if not can_start or _rules.caves.next().get("kind", "") != MineCaves.POOL:
		return
	var was := _bubbles
	_bubbles += delta
	if was < 0.0 and _bubbles >= 0.0:
		Sounds.play("bubble", 0.8)
	if _bubbles >= BUBBLES_FOR:
		MineCaveGames.miss(_rules)
		_next_bubbles()


func _next_bubbles() -> void:
	if is_on():
		_move_bubbles()
		_bubbles = -randf_range(QUIET_FOR.x, QUIET_FOR.y)
	else:
		noted.emit("The pool is quiet now")


func _move_bubbles() -> void:
	_place = (_place + randi_range(1, SPOTS - 1)) % SPOTS


## Your finger, in art pixels of the mine.
func tap(at: Vector2) -> void:
	var spot := _rules.caves.next()
	if spot.kind == MineCaves.POOL:
		if _bubbles >= 0.0 and at.distance_to(_bubble_at(_place)) < NEAR:
			_catch()
		return
	var best := -1
	for number: int in spot.slimes.size():
		if spot.slimes[number] > 0 and at.distance_to(_middle_of(number)) < NEAR \
				and (best < 0 or at.distance_to(_middle_of(number)) < at.distance_to(_middle_of(best))):
			best = number
	if best >= 0:
		_hit_slime(spot, best)


func _catch() -> void:
	var at := _bubble_at(_place)
	var result := _rules.caves.do_next(_rules)
	Sounds.play("splash")
	Input.vibrate_handheld(40)
	_splash(at, 12, SHINE)
	var one: Dictionary = result.catch
	if one.has("find"):
		found.emit(one.find, result.full)
	else:
		_loot.pop(one.item, Vector2i((at / BLOCK).floor()) + Vector2i.UP, mini(one.count, 5))
		_bits.shout(at - Vector2(0.0, 26.0), "+%d %s" % [one.count, Content.item(one.item).name.to_lower()], COLOR)
	_next_bubbles()


func _hit_slime(spot: Dictionary, number: int) -> void:
	var at := _middle_of(number)
	_hits[number] = 0.0
	var result := _rules.caves.do_next(_rules, number)
	var is_gone: bool = spot.slimes[number] == 0
	Sounds.play("slime")
	Input.vibrate_handheld(15)
	_splash(at, POPS if is_gone else 3, MineSlimeShow.GREEN.values()[1])
	if is_gone:
		Sounds.play("slime_pop")
		Input.vibrate_handheld(50)
	if result.done:
		nest_cleared.emit()


func _splash(at: Vector2, count: int, color: Color) -> void:
	for number: int in count:
		_drops.append({"at": at + Vector2(randf_range(-7, 7), 0.0), "age": randf_range(0.0, 0.2), "color": color,
			"speed": Vector2(randf_range(-70, 70), randf_range(-170, -60))})


func _floor() -> float:
	return (_rules.caves.row() + 1) * BLOCK


## This many steps from the shaft, in art pixels of the mine.
func _along(step: float) -> float:
	var edge := MineRules.COLUMNS - 1 if _rules.caves.side() > 0 else 0
	return (edge + step * _rules.caves.side() + 0.5) * BLOCK


func _bubble_at(number: int) -> Vector2:
	return Vector2(_along(3.0 + number * 0.72), _floor() + 3.0)


func _slime_feet(number: int) -> Vector2:
	var beat := fmod(_time + number * 0.37, HOP_EVERY) / HOP_FOR
	return Vector2(_along(2.9 + number * 0.74), _floor() - (sin(beat * PI) * HOP_HIGH if beat < 1.0 else 0.0))


func _middle_of(number: int) -> Vector2:
	return _slime_feet(number) - Vector2(0.0, 7.0)


func draw(on: CanvasItem, corner: Vector2i) -> void:
	if _has_pool:
		_draw_pool(on, corner)
	var spot := _rules.caves.next()
	if spot.get("kind", "") == MineCaves.NEST:
		for number: int in spot.slimes.size():
			if spot.slimes[number] > 0:
				_draw_slime(on, corner, number, spot.slimes[number])
	for drop: Dictionary in _drops:
		var size := ceilf(4.0 * (1.0 - drop.age / SPLASH_LIFE))
		on.draw_rect(Rect2((drop.at - Vector2(corner)).round(), Vector2(size, size)), drop.color)


func _draw_pool(on: CanvasItem, corner: Vector2i) -> void:
	var ends := [_along(2.62) - corner.x, _along(6.3) - corner.x]
	var left := roundf(minf(ends[0], ends[1]))
	var wide := roundf(absf(ends[0] - ends[1]))
	var top := _floor() - corner.y
	# A basin with stairs at both ends.
	for row: int in int(DEEP) + 2:
		var inward := roundf(pow(row / DEEP, 2.0) * 10.0)
		on.draw_rect(Rect2(left - 2.0 + inward, top + row, wide + 4.0 - inward * 2.0, 1), Color.BLACK)
	for row: int in int(DEEP):
		var inward := roundf(pow(row / DEEP, 2.0) * 10.0)
		on.draw_rect(Rect2(left + inward, top + row, wide - inward * 2.0, 1), WATER if row < DEEP * 0.5 else WATER_LOW)
	on.draw_rect(Rect2(left - 5.0, top - 1.0, 5, 2), RIM)
	on.draw_rect(Rect2(left + wide, top - 1.0, 5, 2), RIM)
	for number: int in 5:
		var length := 7.0 + number % 3 * 4.0
		var at := fmod(number * 31.0 + _time * (3.0 + number), wide - length)
		on.draw_rect(Rect2(roundf(left + at), top + 1.0 + number % 2 * 2.0, length, 1), SHINE)
	if is_on() and _bubbles >= 0.0:
		_draw_bubbles(on, _bubble_at(_place) - Vector2(corner))


## Rings on the water, and bubbles that jump out. The rings close in as time runs out.
func _draw_bubbles(on: CanvasItem, at: Vector2) -> void:
	var left := 1.0 - _bubbles / BUBBLES_FOR
	var far := roundf(6.0 + 9.0 * left)
	on.draw_rect(Rect2((at + Vector2(-far, -2.0)).round(), Vector2(far * 2.0, 3)), Color.WHITE)
	on.draw_rect(Rect2((at + Vector2(-far + 2.0, -1.0)).round(), Vector2(far * 2.0 - 4.0, 2)), SHINE)
	for number: int in 7:
		var share := fmod(_time * 1.9 + number * 0.29, 1.0)
		var size := 3.0 + number % 3 * 2.0
		var place := (at + Vector2((number - 3) * 3.4 + 2.0 * sin(_time * 6.0 + number), 2.0 - share * 21.0) - Vector2(size, size) / 2.0).round()
		on.draw_rect(Rect2(place - Vector2.ONE, Vector2(size + 2.0, size + 2.0)), Color("1b3f5c"))
		on.draw_rect(Rect2(place, Vector2(size, size)), COLOR)
		on.draw_rect(Rect2(place, Vector2(2, 2)), Color.WHITE)


func _draw_slime(on: CanvasItem, corner: Vector2i, number: int, taps: int) -> void:
	var feet := _slime_feet(number)
	var up := _floor() - feet.y
	var beat := fmod(_time + number * 0.37, HOP_EVERY) / HOP_FOR
	var picture := MineSlimeShow.picture("ground" if up < 2.0 else "jump" if beat < 0.5 else "fall")
	var size := picture.get_size()
	var flat := roundf(3.0 * maxf(0.0, 1.0 - _hits[number] / 0.22)) if up < 2.0 else 0.0
	var place := Rect2((feet - Vector2(corner) - Vector2(size.x / 2.0 + flat, size.y - flat)).round(), size + Vector2(flat * 2.0, -flat))
	on.draw_texture_rect(picture, place, false, Color(2.2, 2.2, 2.2) if _hits[number] < FLASH else Color.WHITE)
	var most := int(AreaList.content("mine").caves.nest.taps)
	MineSlimeShow.draw_taps(on, Vector2(place.get_center().x, place.position.y - 6.0).round(), taps, most)
