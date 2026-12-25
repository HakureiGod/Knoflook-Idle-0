class_name MineStrikes
extends RefCounted
## Your power moves on the screen: your Worker goes to the place you flicked at, strikes, and everything in the
## way breaks one after the other. The rules decide what breaks.

## A flick without a charge: go to this block and hit it once. NOWHERE when there is nothing.
signal struck_small(block: Vector2i)
signal shaken(pixels: float, seconds: float)
signal struck(result: Dictionary)
## A block with something for your book broke.
signal found(hit: Dictionary)

const BLOCK := PixelSize.BLOCK
const COLOR := Color("5ff2c8")
const BONUS_COLOR := Color(1.0, 0.85, 0.35)
const NEXT_AFTER := 0.035  # seconds between one block and the next
const BONUS_AFTER := 0.18

var _rules: MineRules
var _digger: MineDigger
var _bits: MineBits
var _loot: MineLoot
var _effects: MineEffects
var _way := Vector2i.ZERO
var _cell := Vector2i.ZERO
var _is_going := false
## What still has to be shown: {wait, show: Callable}
var _later: Array[Dictionary] = []


func _init(rules: MineRules, digger: MineDigger, bits: MineBits, loot: MineLoot, effects: MineEffects) -> void:
	_rules = rules
	_digger = digger
	_bits = bits
	_loot = loot
	_effects = effects


## way: where you flicked to. cell: where that flick started. Up and down never lean to a side.
func ask(way: Vector2i, cell: Vector2i) -> void:
	_way = way if way.y == 0 else Vector2i(0, way.y)
	_cell = cell
	_is_going = false


func is_busy() -> bool:
	return _way != Vector2i.ZERO


func pass_time(delta: float) -> void:
	for show: Dictionary in _later:
		show.wait -= delta
		if show.wait <= 0.0:
			show.show.call()
	_later = _later.filter(func(show: Dictionary) -> bool: return show.wait > 0.0)
	if not is_busy() or _digger.is_riding():
		return
	if _is_going:
		if _digger.is_there():
			_strike()
		return
	var is_for_crack: bool = _rules.caves.is_aimed(_way)
	_cell = _rules.aim(_way, _cell)
	if _cell == MineRules.NOWHERE:
		_way = Vector2i.ZERO
	elif _rules.charges.count() == 0:
		if is_for_crack:
			_bits.shout(_digger.middle() + Vector2(0.0, -20.0), "No crystal yet", COLOR)
		if _way == MineCharges.UP:
			_rules.events.blow(false)
		struck_small.emit(_small_block())
		_way = Vector2i.ZERO
	elif _way.y == 0:
		_strike()
	else:
		_go_up()


## On top of the column, with a high leap for the shock. Under loose dirt you wait until it brings you up.
func _go_up() -> void:
	var place := _rules.top_of(_cell.x)
	if place != _rules.digger and _rules.path(_rules.digger, place).is_empty():
		return
	_is_going = true
	if _way == MineCharges.UP:
		_digger.soar(place)
		Sounds.play("dash", 0.7)
	elif place != _rules.digger:
		_digger.go_to(_rules.digger, place)
	_rules.move_to(place)


## Shows a hit that the rules already did, a moment later.
func show_later(hit: Dictionary, wait: float) -> void:
	_later.append({"wait": wait, "show": _show_hit.bind(hit)})


func _strike() -> void:
	var way := _way
	_way = Vector2i.ZERO
	var from := _rules.digger
	var result: Dictionary = _rules.strike(way, _cell)
	if result.is_empty():
		return
	var middle := (Vector2(from) + Vector2(0.5, 1.0)) * BLOCK
	if way.y == 0:
		_digger.dash(Vector2i(0 if way.x > 0 else MineRules.COLUMNS - 1, _cell.y), result.stop)
		Sounds.play("dash")
		shaken.emit(3.0, 0.25)
		for side: float in [0.3, 0.7]:
			_effects.add_beam(Vector2(0, _cell.y + side) * BLOCK, Vector2(MineRules.COLUMNS, _cell.y + side) * BLOCK, COLOR)
	else:
		if way == MineCharges.DOWN:
			_digger.slam()
			_effects.add_beam(middle, Vector2(middle.x, (_rules.digger.y + 1) * BLOCK), COLOR)
		else:
			_effects.add_beam(middle, Vector2(0, middle.y), COLOR)
			_effects.add_beam(middle, Vector2(MineRules.COLUMNS * BLOCK, middle.y), COLOR)
		_bits.ring(from)
		Sounds.play("smash")
		shaken.emit(5.0, 0.3)
	Input.vibrate_handheld(90)
	var wait := 0.0
	for hit: Dictionary in result.hits:
		_later.append({"wait": wait, "show": _show_hit.bind(hit)})
		wait += NEXT_AFTER
	if not result.bonus.is_empty():
		_later.append({"wait": wait + BONUS_AFTER, "show": _show_bonus.bind(result.bonus)})
	struck.emit(result)


func _show_hit(hit: Dictionary) -> void:
	_loot.pop_gold(hit)
	if hit.find != "" and hit.broke:
		found.emit(hit)
	_bits.hit(hit.cell, MineLook.at("blocks_under_1", hit.cell.y), Vector2i.ZERO, hit, COLOR)
	Sounds.play("break" if hit.broke else "hit", 0.6)
	if hit.broke and not hit.ore.is_empty():
		for number: int in hit.ore_count:
			_loot.pop(hit.ore, hit.cell)


func _show_bonus(bonus: Dictionary) -> void:
	Sounds.play("bonus")
	var at := _digger.middle() + Vector2(0.0, -26.0)
	_bits.shout(at, bonus.word, BONUS_COLOR)
	_bits.shout(at + Vector2(0.0, 10.0), "+%d gold" % int(bonus.gold), Color.WHITE)


func _small_block() -> Vector2i:
	if _way.y != 0:
		return _rules.top_of(_cell.x) + Vector2i.DOWN
	# The first one in that row, seen from where you come from. Too high to reach: from the top of its column.
	var row := _rules.charges.blocks(_way, _cell).filter(_rules.can_dig)
	if row.is_empty():
		return _rules.top_of(_cell.x) + Vector2i.DOWN
	var block: Vector2i = row[0]
	return block if _rules.has_floor(_rules.stand_for(block)) else _rules.top_of(block.x) + Vector2i.DOWN
