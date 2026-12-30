class_name Book
extends RefCounted
## Your collection book: sets of things you find only once. A full set gives a lasting bonus.

signal found(find: String)
## You beat this boss.
signal won(boss: String)

const GOLD := "gold"
const EXPERIENCE := "experience"
const POWER := "power"
const ORE := "ore"
const SLIMES := "slimes"
const CHOP := "chop"
## New finds come from this many unfinished sets at a time, so a set gets full now and then.
const SETS_AT_ONCE := 2

## A meal gives you more, too. Null in a test without a whole game.
var meals: Meals

var _found: Array[String] = []
var _seen := 0
## The bosses you beat: {best: your fastest fight in seconds, wins}.
var _trophies: Dictionary[String, Dictionary] = {}
## What is left over of each bonus, so small amounts count too.
var _rest: Dictionary[String, float] = {}


static func sets() -> Dictionary:
	return Content.file("book").sets


static func find_name(find: String) -> String:
	for id: String in sets():
		if sets()[id].finds.has(find):
			return sets()[id].finds[find]
	return find


## What is written on it, or "".
static func text_of(find: String) -> String:
	for id: String in sets():
		if sets()[id].finds.has(find):
			return sets()[id].get("texts", {}).get(find, "")
	return ""


func has(find: String) -> bool:
	return find in _found


func count(set_id: String) -> int:
	return sets()[set_id].finds.keys().filter(has).size()


func is_full(set_id: String) -> bool:
	return count(set_id) == sets()[set_id].finds.size()


func is_empty() -> bool:
	return _found.is_empty() and _trophies.is_empty()


## If you know about this set. One that you only find deep down or in another area stays a secret until the first find.
func is_known(set_id: String) -> bool:
	return not (sets()[set_id].get("deep", false) or sets()[set_id].has("from")) or count(set_id) > 0


## Something you don't have yet, or "" when you have everything. The same number gives the same find.
## Only what the mine has. is_deep: behind the first gate. The deep sets come first there, and nowhere else.
func pick_missing(number: int, is_deep := false) -> String:
	var missing: Array[String] = []
	var open_sets := 0
	var here := sets().keys().filter(func(id: String) -> bool: return not sets()[id].has("from"))
	var order := here.filter(func(id: String) -> bool: return not sets()[id].get("deep", false))
	if is_deep:
		order = here.filter(func(id: String) -> bool: return id not in order) + order
	for id: String in order:
		if not is_full(id) and open_sets < SETS_AT_ONCE:
			open_sets += 1
			for find: String in sets()[id].finds:
				if not has(find):
					missing.append(find)
	return "" if missing.is_empty() else missing[absi(number) % missing.size()]


## Returns the set this find made full, or "".
func add(find: String) -> String:
	if has(find):
		return ""
	_found.append(find)
	found.emit(find)
	for id: String in sets():
		if sets()[id].finds.has(find) and is_full(id):
			return id
	return ""


## How much you get more of this from your full sets and what you ate, in percent.
func percent(bonus: String) -> int:
	var total := meals.percent(bonus) if meals else 0
	for id: String in sets():
		if sets()[id].bonus == bonus and is_full(id):
			total += int(sets()[id].percent)
	return total


## This amount with your bonus.
func more(bonus: String, amount: int) -> int:
	_rest[bonus] = _rest.get(bonus, 0.0) + amount * percent(bonus) / 100.0
	var extra := floori(_rest[bonus] + 0.0001)
	_rest[bonus] -= extra
	return amount + extra


## If there is a find in it that you haven't looked at.
func has_new() -> bool:
	return _found.size() + _trophies.size() > _seen


func mark_seen() -> void:
	_seen = _found.size() + _trophies.size()


## Every boss there is a trophy for: {name, picture, area}.
static func trophies() -> Dictionary:
	return Content.file("book").trophies


func has_trophy(boss: String) -> bool:
	return _trophies.has(boss)


## {best, wins}, or {}.
func trophy(boss: String) -> Dictionary:
	return _trophies.get(boss, {})


func is_best(boss: String, seconds: float) -> bool:
	return not has_trophy(boss) or seconds < _trophies[boss].best


func add_trophy(boss: String, seconds: float) -> void:
	_trophies[boss] = {"best": seconds if is_best(boss, seconds) else _trophies[boss].best,
		"wins": int(trophy(boss).get("wins", 0)) + 1}
	won.emit(boss)


func to_data() -> Dictionary:
	return {"found": _found.duplicate(), "seen": _seen, "trophies": _trophies.duplicate(true)}


func from_data(data: Dictionary) -> void:
	_found.assign(data.get("found", []))
	_seen = int(data.get("seen", 0))
	_trophies.assign(data.get("trophies", {}))


## For the test menu.
func forget_trophy(boss: String) -> void:
	_trophies.erase(boss)
