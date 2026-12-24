class_name MineArm
extends RefCounted
## The Steady arm: you go on digging slowly while nobody touches the screen. Caves, doors and finds are only there
## when you play. What you would have had in a room that was dug this way comes in a later one.

## How often you made it better. 0 is not bought yet.
var level := 0
## It digs now. Only the screen knows this.
var is_on := false

var _content: Dictionary = AreaList.content("mine").arm
var _rules: MineRules
## Caves and doors you still get.
var _owed_caves := 0
var _owed_doors := 0


func _init(rules: MineRules) -> void:
	_rules = rules


## If you are deep enough to know about it.
func is_known() -> bool:
	return level > 0 or _rules.ground.top() + 1 >= int(_content.from_depth)


## In the first room where you know about it.
func is_new() -> bool:
	return is_known() and level == 0 and 2 * _rules.ground.top() - _rules.ground.floor_row() < int(_content.from_depth)


func is_highest() -> bool:
	return level == _content.levels.size()


## Gold for the next level.
func cost() -> int:
	return int(_content.levels[level].gold)


func can_improve() -> bool:
	return is_known() and not is_highest() and _rules.bag.amount(Bag.GOLD) >= cost()


func improve() -> bool:
	if not can_improve() or not _rules.spend({Bag.GOLD: cost()}):
		return false
	level += 1
	return true


## How fast it digs, compared with holding, in percent. At level 0 this is what the first one gives.
func percent(at_level := level) -> int:
	return int(_content.levels[maxi(0, at_level - 1)].percent)


## Seconds between two hits.
func hit_seconds() -> float:
	return _rules.hold_seconds() * 100.0 / percent()


## Seconds until it starts after you let go.
func starts_after() -> float:
	return float(_content.starts_after)


## What the last block of this room is kept for: "crack", "door", "boss", or "" when it can go.
func waits_for() -> String:
	if not is_on:
		return ""
	if not _rules.caves.crack().is_empty():
		return "crack"
	if _rules.door.is_due():
		return "door"
	return "boss" if _rules.gate.is_boss_next() else ""


## Only the last block is left, and that one is for you.
func rests() -> bool:
	return _rules.ground.blocks_left() <= 1 and waits_for() != ""


## You just came into a new room.
func enter_room() -> void:
	var room := _rules.ground.room
	var has_cave := _rules.caves.is_in_room(room)
	var has_door := _rules.door.is_in_room(room)
	if is_on:
		_rules.ground.is_by_itself = true
		_owed_caves += 1 if has_cave else 0
		_owed_doors += 1 if has_door else 0
	elif room % 2 == 0 and not has_cave and not has_door and not _rules.events.is_in_room(room) and not _rules.ground.is_quiet(room):
		if _owed_caves > 0:
			_owed_caves -= 1
			_rules.caves.ask_here()
		elif _owed_doors > 0:
			_owed_doors -= 1
			_rules.door.ask_here()


func to_data() -> Dictionary:
	return {"level": level, "caves": _owed_caves, "doors": _owed_doors}


func from_data(data: Dictionary) -> void:
	level = clampi(int(data.get("level", 0)), 0, _content.levels.size())
	_owed_caves = int(data.get("caves", 0))
	_owed_doors = int(data.get("doors", 0))
