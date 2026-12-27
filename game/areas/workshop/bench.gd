class_name WorkshopBench
extends RefCounted
## A place where you make one thing at a time: the Anvil for metal, or the workbench for wood. It gets done by itself,
## also while you are away, and then lies there until you take it.

signal finished(gear_id: String)

const ANVIL := "anvil"
const WORKBENCH := "workbench"
const AXE := "axe"

var id := ""

var _rules: WorkshopRules
## Everything you can make here.
var _gear: Dictionary = {}
var _tabs: Array
## What lies on it, and the seconds until it is done.
var _what := ""
var _ready_in := 0.0


## everything: {what: see Gear.data}. tabs: [{id, name}], and maybe with: something you need to have first.
func _init(rules: WorkshopRules, bench_id: String, everything: Dictionary, tabs: Array) -> void:
	_rules = rules
	id = bench_id
	_tabs = tabs
	for thing: String in everything:
		if everything[thing].get("bench", ANVIL) == id:
			_gear[thing] = everything[thing]


func makes(thing: String) -> bool:
	return _gear.has(thing)


func gears() -> Array:
	return _gear.keys()


func gear_data(thing: String) -> Dictionary:
	return _gear[thing]


## [{id, name}]: the tabs of its window. Some only come with something you found.
func tabs() -> Array:
	return _tabs.filter(func(tab: Dictionary) -> bool: return not tab.has("with") or _rules.gear.has(tab.with))


## What to show under this tab: everything that has no piece, and of each piece the next metal you can make.
func shown(tab: String) -> Array[String]:
	var found: Array[String] = []
	var axes: Array[String] = []
	var pieces: Dictionary[String, String] = {}
	for thing: String in _gear:
		var data := gear_data(thing)
		if data.kind != tab or (data.has("once") and is_done(thing)):
			continue
		if data.has("piece") and tab == "drill" and not _rules.gear.has("drill"):
			continue
		if data.get("piece", "") == AXE:  # an axe wears out, so you may want any of them again
			axes.append(thing)
		elif not data.has("piece"):
			found.append(thing)
		elif not pieces.has(data.piece) or is_done(pieces[data.piece]):
			pieces[data.piece] = thing
	return found + pieces.values() + axes


## You never need more of this. Things for Workers: one for everybody, of this metal or a better one.
func is_done(thing: String) -> bool:
	var data := gear_data(thing)
	if data.has("is_item"):
		return false
	if data.kind != "workers":
		return _rules.gear.has(thing)
	if data.piece == AXE:  # one lies ready, and you can always make another one after that
		return _rules.crew.free_gear(thing, _rules.gear) > 0
	var count := 0
	for other: String in _gear:
		var better := gear_data(other)
		if better.kind == "workers" and better.piece == data.piece and better.rank >= data.rank:
			count += _rules.gear.amount(other)
	return count >= maxi(1, _rules.crew.workers.size())


## What lies on it, or "".
func making() -> String:
	return _what


func is_busy() -> bool:
	return _what != "" and _ready_in > 0.0


func is_ready() -> bool:
	return _what != "" and _ready_in <= 0.0


func share() -> float:
	return clampf(1.0 - _ready_in / float(gear_data(_what).seconds), 0.0, 1.0) if _what != "" else 0.0


func ready_in() -> float:
	return _ready_in


## What you have to make before this, or "".
func missing_before(thing: String) -> String:
	var before: String = gear_data(thing).get("after", "")
	return "" if before == "" or _rules.gear.has(before) else before


## The Crafting level it asks for, or 0 when you have that.
func missing_level(thing: String) -> int:
	var level := int(gear_data(thing).get("level", 1))
	return level if _rules.skills.level(WorkshopSawmill.SKILL) < level else 0


func can_make(thing: String) -> bool:
	return _what == "" and not is_done(thing) and missing_before(thing) == "" and missing_level(thing) == 0 and _rules.bag.has(gear_data(thing).needs)


func make(thing: String) -> bool:
	if not can_make(thing) or not _rules.spend(gear_data(thing).needs):
		return false
	_what = thing
	_ready_in = float(gear_data(thing).seconds)
	return true


## Takes what is ready. Returns what it is, or "".
func take() -> String:
	if not is_ready():
		return ""
	var taken := _what
	_what = ""
	if gear_data(taken).has("is_item"):
		_rules.earn(taken, 1)
	else:
		_rules.gear.add(taken)
	return taken


## Something waits for you here: gear to take, or enough for new gear. Not for things you use up.
func has_news() -> bool:
	return is_ready() or _gear.keys().any(func(thing: String) -> bool: return not gear_data(thing).has("is_item") and is_wanted(thing) and can_make(thing))


## Not an axe while everybody in the Forest has one that is as good.
func is_wanted(thing: String) -> bool:
	var data := gear_data(thing)
	if data.get("piece", "") != AXE:
		return true
	if _rules.crew.workers.is_empty():
		return false
	var there := _rules.crew.working_in(WorkshopSawmill.FOREST)
	return there.any(func(worker: Worker) -> bool: return worker.rank_of(AXE) < data.rank) if not there.is_empty() else data.rank == 1


## For the test menu.
func finish_now() -> void:
	_ready_in = minf(_ready_in, 0.1)


func seconds_to_next() -> float:
	return _ready_in if is_busy() else INF


func run(seconds: float) -> void:
	if not is_busy():
		return
	_ready_in -= seconds
	if _ready_in <= Clock.SAME_MOMENT:
		_ready_in = 0.0
		_rules.skills.add(WorkshopSawmill.SKILL, _rules.book.more(Book.EXPERIENCE, int(gear_data(_what).get("experience", 0))))
		finished.emit(_what)


func to_data() -> Dictionary:
	return {"what": _what, "ready_in": _ready_in}


func from_data(data: Dictionary) -> void:
	_what = data.get("what", "")
	if not makes(_what):
		_what = ""
	_ready_in = float(data.get("ready_in", 0.0))
