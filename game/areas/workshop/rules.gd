class_name WorkshopRules
extends AreaRules
## The Furnace turns ore into bars, and the Anvil turns bars into gear. You fill the one and start the other, and
## then they work by themselves, also while you are away.

signal bar_made(bar: String)
## It lies on the anvil until you take it.
signal finished(gear_id: String)

var _content: Dictionary = AreaList.content("workshop")
## What the Furnace makes, how many are still to come, and the seconds until the next one.
var _bar := ""
var _bars_left := 0
var _bar_in := 0.0
## What lies on the anvil, and the seconds until it is done.
var _gear := ""
var _gear_in := 0.0
## What got ready while you were away.
var _finished_away := ""
var _is_away := false
## You have put something in the Furnace before.
var _was_used := false


func status() -> String:
	return "Furnace: %d to go" % _bars_left if is_burning() else "The Furnace is empty"


func most_bars() -> int:
	return int(_content.most_bars)


func bars() -> Array:
	return _content.bars.keys()


## {needs, seconds}, and maybe tip: where to get something you never had.
func bar(id: String) -> Dictionary:
	return _content.bars[id]


func gears() -> Array:
	return _content.gear.keys()


## {name, needs, seconds, text}, and maybe after: what you need to have before it.
func gear_data(id: String) -> Dictionary:
	return _content.gear[id]


func was_used() -> bool:
	return _was_used


func is_burning() -> bool:
	return _bars_left > 0


## The bar the Furnace makes, or "".
func burning() -> String:
	return _bar if is_burning() else ""


func bars_left() -> int:
	return _bars_left


## How far the next bar is, 0 to 1.
func bar_share() -> float:
	return clampf(1.0 - _bar_in / float(bar(_bar).seconds), 0.0, 1.0) if is_burning() else 0.0


## Seconds until the Furnace is empty.
func burns_for() -> float:
	return _bar_in + (_bars_left - 1) * float(bar(_bar).seconds) if is_burning() else 0.0


## How many more of this bar you can put in now. Only one kind at a time.
func room_for(id: String) -> int:
	if is_burning() and _bar != id:
		return 0
	var most := most_bars() - _bars_left
	for item: String in bar(id).needs:
		most = mini(most, bag.amount(item) / int(bar(id).needs[item]))
	return most


## Puts ore for this many bars in, or for as many as fit. Returns how many.
func fill(id: String, count: int) -> int:
	count = mini(count, room_for(id))
	if count <= 0 or not spend(_times(bar(id).needs, count)):
		return 0
	if not is_burning():
		_bar = id
		_bar_in = float(bar(id).seconds)
	_bars_left += count
	_was_used = true
	return count


## Takes all ore out again.
func empty() -> void:
	if is_burning():
		var back := _times(bar(_bar).needs, _bars_left)
		for item: String in back:
			earn(item, back[item])
		_bars_left = 0


## What lies on the anvil, or "".
func forging() -> String:
	return _gear


func is_forging() -> bool:
	return _gear != "" and _gear_in > 0.0


func is_ready() -> bool:
	return _gear != "" and _gear_in <= 0.0


func gear_share() -> float:
	return clampf(1.0 - _gear_in / float(gear_data(_gear).seconds), 0.0, 1.0) if _gear != "" else 0.0


func forges_for() -> float:
	return _gear_in


## What you have to make before this, or "".
func missing_before(id: String) -> String:
	var before: String = gear_data(id).get("after", "")
	return "" if before == "" or gear.has(before) else before


func can_forge(id: String) -> bool:
	return _gear == "" and not gear.has(id) and missing_before(id) == "" and bag.has(gear_data(id).needs)


func forge(id: String) -> bool:
	if not can_forge(id) or not spend(gear_data(id).needs):
		return false
	_gear = id
	_gear_in = float(gear_data(id).seconds)
	return true


## Takes what is ready from the anvil. Returns what it is, or "".
func take() -> String:
	if not is_ready():
		return ""
	var taken := _gear
	_gear = ""
	gear.add(taken)
	return taken


## Something waits for you here: gear to take, or enough bars for new gear.
func has_news() -> bool:
	return is_open() and (is_ready() or gears().any(can_forge))


func seconds_to_next() -> float:
	return minf(_bar_in if is_burning() else INF, _gear_in if is_forging() else INF)


func run(seconds: float) -> void:
	if is_burning():
		_bar_in -= seconds
		if _bar_in <= Clock.SAME_MOMENT:
			_bars_left -= 1
			_bar_in = float(bar(_bar).seconds)
			earn(_bar, 1)
			bar_made.emit(_bar)
	if is_forging():
		_gear_in -= seconds
		if _gear_in <= Clock.SAME_MOMENT:
			_gear_in = 0.0
			_finished_away = _gear if _is_away else ""
			finished.emit(_gear)


func start_counting(seconds := 0.0) -> void:
	super(seconds)
	_is_away = true
	_finished_away = ""


## {ready: what got done on the anvil}, or {}.
func stop_counting() -> Dictionary:
	_is_away = false
	return {} if _finished_away == "" else {"ready": _finished_away}


func to_data() -> Dictionary:
	return {"bar": _bar, "bars_left": _bars_left, "bar_in": _bar_in, "gear": _gear, "gear_in": _gear_in,
		"used": _was_used}


func from_data(data: Dictionary) -> void:
	_bar = data.get("bar", "")
	_bars_left = int(data.get("bars_left", 0)) if _content.bars.has(_bar) else 0
	_bar_in = float(data.get("bar_in", 0.0))
	_was_used = data.get("used", false)
	_gear = data.get("gear", "")
	if not _content.gear.has(_gear):
		_gear = ""
	_gear_in = float(data.get("gear_in", 0.0))


func _times(items: Dictionary, count: int) -> Dictionary:
	var all := {}
	for item: String in items:
		all[item] = int(items[item]) * count
	return all
