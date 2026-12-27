class_name WorkshopStation
extends RefCounted
## Something that turns one thing into another by itself, such as the Furnace. You put in enough for a number of things
## of one kind, and it makes them one by one, also while you are away.

signal made(item: String)

var _rules: WorkshopRules
## {what it makes: {needs, seconds}}, and maybe level, experience, or tip: where to get something you never had.
var _recipes: Dictionary
var _most := 0
## What it makes, how many are still to come, and the seconds until the next one.
var _what := ""
var _left := 0
var _next_in := 0.0
## You have put something in before.
var _was_used := false


func _init(rules: WorkshopRules, recipes: Dictionary, most_in_it: int) -> void:
	_rules = rules
	_recipes = recipes
	_most = most_in_it


func most() -> int:
	return _most


func makes() -> Array:
	return _recipes.keys()


func recipe(id: String) -> Dictionary:
	return _recipes[id]


## The skill level it asks for, or 0 when you have that.
func missing_level(_id: String) -> int:
	return 0


## How long one takes now.
func seconds_for(id: String) -> float:
	return float(recipe(id).seconds)


func was_used() -> bool:
	return _was_used


func is_busy() -> bool:
	return _left > 0


## What it makes now, or "".
func making() -> String:
	return _what if is_busy() else ""


func left() -> int:
	return _left


## How far the next one is, 0 to 1.
func share() -> float:
	return clampf(1.0 - _next_in / seconds_for(_what), 0.0, 1.0) if is_busy() else 0.0


## Seconds until it is empty.
func lasts() -> float:
	return _next_in + (_left - 1) * seconds_for(_what) if is_busy() else 0.0


## How many more of this you can put in now. Only one kind at a time.
func room_for(id: String) -> int:
	if (is_busy() and _what != id) or missing_level(id) > 0:
		return 0
	var room := _most - _left
	for item: String in recipe(id).needs:
		room = mini(room, _rules.bag.amount(item) / int(recipe(id).needs[item]))
	return room


## Puts in what this many need, or as many as fit. Returns how many.
func fill(id: String, count: int) -> int:
	count = mini(count, room_for(id))
	if count <= 0 or not _rules.spend(_times(recipe(id).needs, count)):
		return 0
	if not is_busy():
		_what = id
		_next_in = seconds_for(id)
	_left += count
	_was_used = true
	return count


## Takes everything out again.
func empty() -> void:
	if is_busy():
		var back := _times(recipe(_what).needs, _left)
		for item: String in back:
			_rules.earn(item, back[item])
		_left = 0


func seconds_to_next() -> float:
	return maxf(0.0, _next_in) if is_busy() else INF


func run(seconds: float) -> void:
	if not is_busy():
		return
	_next_in -= seconds
	if _next_in <= Clock.SAME_MOMENT:
		_left -= 1
		_rules.earn(_what, 1)
		_on_made()
		_next_in = seconds_for(_what)
		made.emit(_what)


func to_data() -> Dictionary:
	return {"what": _what, "left": _left, "next_in": _next_in, "used": _was_used}


func from_data(data: Dictionary) -> void:
	_what = data.get("what", "")
	_left = int(data.get("left", 0)) if _recipes.has(_what) else 0
	_next_in = float(data.get("next_in", 0.0))
	_was_used = data.get("used", false)


## Every time something is done.
func _on_made() -> void:
	pass


static func _times(items: Dictionary, count: int) -> Dictionary:
	var all := {}
	for item: String in items:
		all[item] = int(items[item]) * count
	return all
