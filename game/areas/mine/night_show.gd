class_name MineNightShow
extends RefCounted
## What you see first when you come back: a pile of ore from the night, with your Worker on top of it, waving. Tap,
## and all of it flies to you.

## The ore is yours now: time to tell the story.
signal opened

const BLOCK := PixelSize.BLOCK
## How many ores lie in each row of the pile, from the lowest up.
const ROWS: Array[int] = [4, 3, 2]
const APART := Vector2(9.0, 8.0)  # art pixels
const CALLS_EVERY := 2.6
const CALL_COLOR := Color(1.0, 0.85, 0.35)
const MORNING: Array[int] = [5, 11]  # hours of the day
const A_NIGHT := 3.0 * 3600.0  # seconds
const FLIES_FOR := 0.9
const FALLS := 60.0  # art pixels
const FALLS_FOR := 0.35
const HAND_AFTER := 2.0

var _rules: MineRules
var _bits: MineBits
var _loot: MineLoot
## The ores in the pile. Empty when there is none.
var _pile: Array[String] = []
## The window with the story is open.
var is_told := false

var _hello := ""
var _cell := Vector2i.ZERO
var _age := 0.0
var _calls_in := 0.0
## A pile that comes when you have time for it: {items, seconds}, or {}.
var _coming: Dictionary = {}
## Seconds since you tapped, or -1.
var _open_for := -1.0


func _init(rules: MineRules, bits: MineBits, loot: MineLoot) -> void:
	_rules = rules
	_bits = bits
	_loot = loot


func is_active() -> bool:
	return is_told or not _pile.is_empty()


## Where the Worker on top stands, in art pixels above the ground.
func height() -> int:
	return roundi(ROWS.size() * APART.y) if not _pile.is_empty() and _open_for < 0.0 else 0


## items: what came in, for how long you were away.
func start(items: Dictionary, seconds: float) -> void:
	_coming = {"items": items, "seconds": seconds}


func _drop(items: Dictionary, seconds: float) -> void:
	_pile.clear()
	var kinds := items.keys().filter(func(item: String) -> bool: return int(items[item]) > 0)
	kinds.sort_custom(func(one: String, other: String) -> bool: return int(items[one]) > int(items[other]))
	if kinds.is_empty():
		return
	for row: int in ROWS.size():
		for number: int in ROWS[row]:
			_pile.append(kinds[_pile.size() % kinds.size()])
	_rules.helper.column = _best_column()
	is_told = false
	_cell = _rules.helper.cell()
	_age = 0.0
	_open_for = -1.0
	_calls_in = 0.5
	var hour := int(Time.get_datetime_dict_from_system().hour)
	_hello = "Good morning!" if seconds > A_NIGHT and hour >= MORNING[0] and hour < MORNING[1] else "Welcome back!"


## You tapped.
func open() -> void:
	if _pile.is_empty() or _open_for >= 0.0 or _age < FALLS_FOR:
		return
	_open_for = 0.0
	Sounds.play("find")
	Sounds.play("coins", 0.6)
	_bits.ring(_cell)
	for ore: String in _pile:
		_loot.pop(ore, _cell)


## is_busy: you are in a cave or a fight, so it waits. Falling dirt goes first, too.
func pass_time(delta: float, is_busy: bool) -> void:
	if not _coming.is_empty() and not is_busy and not range(MineRules.COLUMNS).any(_rules.is_loose):
		_drop(_coming.items, _coming.seconds)
		_coming = {}
	if _pile.is_empty():
		return
	_cell = _rules.helper.cell()
	var had := _age
	_age += delta
	if had < FALLS_FOR and _age >= FALLS_FOR:
		Sounds.play("thud", 0.6)
		_bits.landing(_cell, 0.8)
	if _open_for >= 0.0:
		_open_for += delta
		if _open_for >= FLIES_FOR:
			_pile.clear()
			is_told = true
			opened.emit()
		return
	_calls_in -= delta
	if _calls_in <= 0.0:
		_calls_in = CALLS_EVERY
		_bits.shout(_foot() + Vector2(0.0, -ROWS.size() * APART.y - 40.0), _hello, CALL_COLOR)


func draw(on: CanvasItem, corner: Vector2i) -> void:
	if _pile.is_empty() or _open_for >= 0.0:
		return
	var number := 0
	var above := FALLS * (1.0 - pow(minf(1.0, _age / FALLS_FOR), 2.0))
	for row: int in ROWS.size():
		for place: int in ROWS[row]:
			var picture := Art.picture(Content.item(_pile[number]).picture)
			var at := _foot() + Vector2((place - (ROWS[row] - 1) / 2.0) * APART.x, -row * APART.y - 6.0 - above)
			on.draw_texture(picture, (at - Vector2(corner) - picture.get_size() / 2.0).round())
			number += 1


## Where a hand shows that you can tap, or Vector2.INF.
func hand_place() -> Vector2:
	return _foot() + Vector2(4.0, -8.0) if not _pile.is_empty() and _open_for < 0.0 and _age > HAND_AFTER else Vector2.INF


## Beside you, and as much as possible at your own height, so all of it is on the screen.
func _best_column() -> int:
	var best := -1
	var least := INF
	for column: int in MineRules.COLUMNS:
		var steps := absi(column - _rules.digger.x)
		var far := absi(_rules.top_of(column).y - _rules.digger.y) * 2.0 + absi(steps - 2)
		if steps > 0 and far < least and (column != _rules.drill.column or not _rules.drill.is_here()):
			least = far
			best = column
	return best


func _foot() -> Vector2:
	return Vector2((_cell.x + 0.5) * BLOCK, (_cell.y + 1) * BLOCK)
