class_name ForestBridge
extends RefCounted
## The broken bridge over the stream. Behind it lies the Willow marsh. You bring wood once, and then it is built.

signal finished

const ID := "bridge"

var is_whole := false
## Seconds until it is done, or 0 when nobody is building.
var left := 0.0

var _content: Dictionary = AreaList.content("forest").bridge
var _rules: ForestRules


func _init(rules: ForestRules) -> void:
	_rules = rules


## The middle of it, on the ground.
static func place() -> Vector2:
	var at: Array = AreaList.content("forest").bridge.at
	return Vector2(at[0], at[1])


## The water under it. Nobody walks there before it is whole.
static func area() -> Rect2:
	var size: Array = AreaList.content("forest").bridge.size
	return Rect2(place() - Vector2(size[0], size[1]) / 2.0, Vector2(size[0], size[1]))


func cost() -> Dictionary:
	return _content.cost


func level() -> int:
	return int(_content.level)


func has_level() -> bool:
	return _rules.skills.level(ForestRules.SKILL) >= level()


func is_building() -> bool:
	return left > 0.0


## How much of it is done, 0 to 1.
func share() -> float:
	return 1.0 if is_whole else 1.0 - left / float(_content.building_for) if is_building() else 0.0


func can_repair() -> bool:
	return not is_whole and not is_building() and has_level() and _rules.bag.has(cost())


func repair() -> bool:
	if not can_repair() or not _rules.bag.take(cost()):
		return false
	left = float(_content.building_for)
	return true


func seconds_to_next() -> float:
	return left if is_building() else INF


func run(seconds: float) -> void:
	if not is_building():
		return
	left -= seconds
	if left <= Clock.SAME_MOMENT:
		left = 0.0
		is_whole = true
		finished.emit()


## What of the ground under it is closed. Beside the planks it always is.
func close_on(paths: ForestPaths) -> void:
	var water := area()
	var beside: float = (water.size.y - float(_content.wide)) / 2.0 - 0.01
	paths.close(Rect2(water.position, water.size - Vector2(0.01, 0.01)), not is_whole)
	paths.close(Rect2(water.position, Vector2(water.size.x - 0.01, beside)), true)
	paths.close(Rect2(water.position.x, water.end.y - beside, water.size.x - 0.01, beside - 0.01), true)


func to_data() -> Dictionary:
	return {"whole": is_whole, "left": left}


func from_data(saved: Dictionary) -> void:
	is_whole = saved.get("whole", false)
	left = float(saved.get("left", 0.0))
