class_name ForestShrine
extends RefCounted
## The broken shrine. Repair it once, and then choose one blessing there every day of the game. It helps until the next
## morning.

signal repaired

var is_whole := false
## The blessing of today, or "".
var blessing := ""

var _content: Dictionary = AreaList.content("forest").shrine
var _rules: ForestRules


func _init(rules: ForestRules) -> void:
	_rules = rules
	rules.day.turned.connect(func(is_night: bool) -> void:
		if not is_night:
			_set_blessing(""))


static func blessings() -> Dictionary:
	return AreaList.content("forest").shrine.blessings


func cost() -> Dictionary:
	return _content.cost


func can_repair() -> bool:
	return not is_whole and _rules.bag.has(cost())


func repair() -> bool:
	if not can_repair() or not _rules.bag.take(cost()):
		return false
	is_whole = true
	repaired.emit()
	return true


func choose(id: String) -> bool:
	if not is_whole or blessing != "" or not blessings().has(id):
		return false
	_set_blessing(id)
	return true


func seconds_left() -> float:
	return _rules.day.length() - _rules.day.time


func _set_blessing(id: String) -> void:
	blessing = id
	if _rules.meals:
		_rules.meals.bless(blessings()[id].gives if id != "" else {})


func to_data() -> Dictionary:
	return {"whole": is_whole, "blessing": blessing}


func from_data(saved: Dictionary) -> void:
	is_whole = saved.get("whole", false)
	var id: String = saved.get("blessing", "")
	_set_blessing(id if blessings().has(id) else "")
