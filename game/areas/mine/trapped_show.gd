class_name MineTrappedShow
extends RefCounted
## Three Workers behind fallen rocks in a side cave. You hear them through the wall, they wave while you dig,
## and when they are free you choose who joins you.

const BLOCK := PixelSize.BLOCK
const CALLS: Array[String] = ["Help!", "Over here!", "We are stuck!", "Hello?"]
const CALLS_EVERY := 1.5
const WALL_CALLS_EVERY := 2.4
const CALL_COLOR := Color.WHITE
const GLAD_COLOR := Color(1.0, 0.85, 0.35)
## Where they wait and where they go when they are free, in steps from the shaft.
const WAITS: Array[float] = [5.0, 5.7, 6.4]
const FREE: Array[float] = [3.6, 4.5, 5.4]
const GLAD_FOR := 1.5
const BYE_FOR := 1.6

var _rules: MineRules
var _bits: MineBits
var _figures: Array[MineCrewDigger] = []
var _chosen := -1
var _calls_in := 1.0
var _is_free := false
var _free_for := 0.0
var _chosen_for := 0.0
var _hops: Array[float] = [0.0, 0.0, 0.0]


func _init(rules: MineRules, bits: MineBits) -> void:
	_rules = rules
	_bits = bits


func is_here() -> bool:
	return not _figures.is_empty()


## They are free, and had their time to cheer.
func can_choose() -> bool:
	return _is_free and _chosen < 0 and _free_for >= GLAD_FOR


## You chose one, and the others said goodbye.
func is_done() -> bool:
	return _chosen >= 0 and _chosen_for >= BYE_FOR


## You walk into a cave.
func enter() -> void:
	_figures.clear()
	_chosen = -1
	_is_free = false
	_free_for = 0.0
	for spot: Dictionary in _rules.caves.spots():
		if spot.kind == MineCaves.TRAPPED:
			for number: int in spot.who.size():
				var figure := MineCrewDigger.new(_rules, Worker.from_data(spot.who[number]))
				figure.enter_cave(Vector2(_x(WAITS[number]), _floor()))
				figure.look_to(-_rules.caves.side())
				figure.waves = true
				figure.holds_pickaxe = false
				_figures.append(figure)


## Before you open the wall.
func call_from_wall(delta: float) -> void:
	_calls_in -= delta
	if _calls_in <= 0.0:
		_calls_in = WALL_CALLS_EVERY
		var crack := _rules.caves.crack()
		_bits.shout(Vector2(MineRules.COLUMNS * BLOCK if crack.side > 0 else 0, crack.row * BLOCK), CALLS.pick_random(), CALL_COLOR)


func pass_time(delta: float) -> void:
	for number: int in _figures.size():
		_figures[number].pass_time(delta)
		_hops[number] = maxf(0.0, _hops[number] - delta * 3.5)
	if not is_here():
		return
	if _chosen >= 0:
		_chosen_for += delta
		return
	if not _is_free and _rules.caves.next().get("kind", "") == MineCaves.TRAPPED:
		_get_free()
	_free_for += delta if _is_free else 0.0
	_calls_in -= delta
	if _calls_in <= 0.0:
		_calls_in = CALLS_EVERY
		var number := randi_range(0, _figures.size() - 1)
		_hops[number] = 1.0
		if not _is_free:
			_say(number, CALLS.pick_random(), CALL_COLOR)


func choose(number: int) -> void:
	_chosen = number
	_chosen_for = 0.0
	_rules.caves.do_next(_rules, number)
	for other: int in _figures.size():
		_figures[other].waves = other != number
		if other != number:
			_figures[other].walk(_x(-1.0), _floor())
	_figures[number].holds_pickaxe = true
	_hops[number] = 1.0
	_say(number, "Let's dig!", GLAD_COLOR)
	Sounds.play("bonus")


## You go back to the shaft, and the one you chose comes along.
func walk_out() -> void:
	if _chosen >= 0:
		_figures[_chosen].walk(_x(0.0), _floor())


## You are out. Returns the one who came along, or null.
func leave() -> MineCrewDigger:
	var figure: MineCrewDigger = _figures[_chosen] if _chosen >= 0 else null
	_figures.clear()
	_chosen = -1
	return figure


func draw(on: CanvasItem, corner: Vector2i) -> void:
	for number: int in _figures.size():
		_figures[number].draw(on, corner + Vector2i(0, roundi(sin(_hops[number] * PI) * 9.0)))


func _get_free() -> void:
	_is_free = true
	Sounds.play("find")
	for number: int in _figures.size():
		_figures[number].walk(_x(FREE[number]), _floor())
		_hops[number] = 1.0
	_say(1, "We are free!", GLAD_COLOR)


func _say(number: int, text: String, color: Color) -> void:
	_bits.shout(_figures[number].middle() + Vector2(0.0, -20.0), text, color)


func _x(step: float) -> float:
	var edge := MineRules.COLUMNS - 1 if _rules.caves.side() > 0 else 0
	return (edge + step * _rules.caves.side() + 0.5) * BLOCK


func _floor() -> float:
	return (_rules.caves.row() + 1) * BLOCK
