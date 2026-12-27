class_name Unlocks
extends RefCounted
## What is open: areas, tabs, gates. Each opens once all its needs are met, and then never closes again.
## The needs are in content/unlocks.json: skill levels, items you have, gear, trophies, and other unlocks.

signal opened(id: String)

## What you forged or found, once the game has it.
var gear: Gear:
	set(value):
		gear = value
		gear.changed.connect(check)

## The bosses you beat.
var book: Book:
	set(value):
		book = value
		book.won.connect(func(_boss: String) -> void: check())

var _open: Dictionary[String, bool] = {}
## Opened, but not looked at yet.
var _new: Dictionary[String, bool] = {}
var _bag: Bag
var _skills: Skills
var _content: Dictionary


func _init(bag: Bag, skills: Skills, content: Dictionary = Content.file("unlocks")) -> void:
	_bag = bag
	_skills = skills
	_content = content
	bag.changed.connect(func(_item: String) -> void: check())
	skills.level_reached.connect(func(_skill: String, _level: int) -> void: check())


func is_open(id: String) -> bool:
	return _open.has(id)


func knows(id: String) -> bool:
	return _content.has(id)


func is_new(id: String) -> bool:
	return _new.has(id)


func mark_seen(id: String) -> void:
	_new.erase(id)


func new_to_data() -> Array:
	return _new.keys()


## What something needs, for a list with progress: [{kind, id, have, needs}].
func needs(id: String) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var wanted: Dictionary = _content[id].get("needs", {})
	for skill: String in wanted.get("skills", {}):
		list.append({"kind": "skill", "id": skill, "have": _skills.level(skill), "needs": int(wanted.skills[skill])})
	for item: String in wanted.get("items", {}):
		list.append({"kind": "item", "id": item, "have": _bag.amount(item), "needs": int(wanted.items[item])})
	for thing: String in wanted.get("gear", []):
		list.append({"kind": "gear", "id": thing, "have": int(gear != null and gear.has(thing)), "needs": 1})
	for boss: String in wanted.get("trophies", []):
		list.append({"kind": "trophy", "id": boss, "have": int(book != null and book.has_trophy(boss)), "needs": 1})
	for other: String in wanted.get("unlocks", []):
		list.append({"kind": "unlock", "id": other, "have": int(is_open(other)), "needs": 1})
	return list


## Opens everything whose needs are met. One can open the next, so it goes on until nothing changes.
func check() -> void:
	var again := true
	while again:
		again = false
		for id: String in _content:
			if is_open(id) or needs(id).any(func(need: Dictionary) -> bool: return need.have < need.needs):
				continue
			_open[id] = true
			_new[id] = true
			again = true
			opened.emit(id)


func to_data() -> Array:
	return _open.keys()


func from_data(data: Array, new_ones: Array = []) -> void:
	_open.clear()
	_new.clear()
	for id: String in new_ones:
		_new[id] = true
	for id: String in data:
		_open[id] = true
