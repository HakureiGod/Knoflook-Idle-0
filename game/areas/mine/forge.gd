class_name MineForge
extends RefCounted
## The old forge in a side cave, a while under the first Worker. Taking its anvil home opens the Workshop.

const ANVIL := "old_anvil"

var _rules: MineRules


func _init(rules: MineRules) -> void:
	_rules = rules


func is_found() -> bool:
	return _rules.gear == null or _rules.gear.has(ANVIL)


## If the next side cave you open has it.
func is_near() -> bool:
	return not is_found() and _rules.ground.top() >= int(AreaList.content("mine").forge_from)


## What waits in the next side cave, once in a game. The forge goes first.
func next_special() -> String:
	return MineCaves.FORGE if is_near() else MineCaves.DRILL if _rules.drill.is_near() else ""


func find() -> void:
	_rules.gear.add(ANVIL)
