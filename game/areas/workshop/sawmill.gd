class_name WorkshopSawmill
extends WorkshopStation
## Saws logs into planks and planks into beams. You build it first. Sawing gives Crafting experience, and a higher
## Crafting level makes it faster.

signal built

const SKILL := "crafting"
const FOREST := "forest"

## You look at the side of the Workshop where it stands.
var is_watched := false

var _content: Dictionary
var _is_built := false
var _built_in := 0.0


func _init(rules: WorkshopRules, content: Dictionary) -> void:
	super(rules, content.makes, int(content.most))
	_content = content


## Its place is there once you can get wood.
func has_place() -> bool:
	return _rules.unlocks.is_open(FOREST)


func is_built() -> bool:
	return _is_built and _built_in <= 0.0


func is_building() -> bool:
	return _is_built and _built_in > 0.0


## 0 to 1.
func built_share() -> float:
	return clampf(1.0 - _built_in / float(_content.building_for), 0.0, 1.0) if _is_built else 0.0


func cost() -> Dictionary:
	return _content.cost


func can_build() -> bool:
	return has_place() and not _is_built and _rules.bag.has(cost())


func build() -> bool:
	if not can_build() or not _rules.spend(cost()):
		return false
	_is_built = true
	_built_in = float(_content.building_for)
	return true


func missing_level(id: String) -> int:
	var level := int(recipe(id).get("level", 1))
	return level if _rules.skills.level(SKILL) < level else 0


func seconds_for(id: String) -> float:
	return super(id) / (1.0 + float(_content.faster) * (_rules.skills.level(SKILL) - 1))


func room_for(id: String) -> int:
	return super(id) if is_built() else 0


func faster_text() -> String:
	return _content.faster_text


func seconds_to_next() -> float:
	return _built_in if is_building() else super()


func run(seconds: float) -> void:
	if is_building():
		_built_in -= seconds
		if _built_in <= Clock.SAME_MOMENT:
			_built_in = 0.0
			built.emit()
	else:
		super(seconds)


func to_data() -> Dictionary:
	return super().merged({"is_built": _is_built, "built_in": _built_in})


func from_data(data: Dictionary) -> void:
	super(data)
	_is_built = data.get("is_built", false)
	_built_in = float(data.get("built_in", 0.0))


func _on_made() -> void:
	_rules.skills.add(SKILL, _rules.book.more(Book.EXPERIENCE, int(recipe(_what).experience)))
