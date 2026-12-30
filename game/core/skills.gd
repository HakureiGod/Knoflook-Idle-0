class_name Skills
extends RefCounted
## Your skills, such as Mining. Experience makes them go up a level; the first levels go fast.

signal level_reached(skill: String, level: int)

var _experience: Dictionary[String, int] = {}

## _totals[level]: all the experience a level takes, counted from level 1.
static var _totals: PackedInt64Array = []


func experience(skill: String) -> int:
	return _experience.get(skill, 0)


func level(skill: String) -> int:
	return level_for(experience(skill))


func add(skill: String, count: int) -> void:
	assert(count >= 0, "Experience never goes down")
	var before := level(skill)
	_experience[skill] = mini(experience(skill) + count, total_for(highest_level()))
	for reached: int in range(before + 1, level(skill) + 1):
		level_reached.emit(skill, reached)


## How far you are in this level: {have, needs}. At the highest level both are 0.
func progress(skill: String) -> Dictionary:
	var now := level(skill)
	if now >= highest_level():
		return {"have": 0, "needs": 0}
	return {"have": experience(skill) - total_for(now), "needs": total_for(now + 1) - total_for(now)}


## The next level that opens something: {level, what: [names]}, or {} when there is none.
## goals: see AreaRules.level_goals.
func next_goal(skill: String, goals: Array[Dictionary]) -> Dictionary:
	var next := {}
	for goal: Dictionary in goals:
		if goal.skill != skill or goal.level <= level(skill) or goal.level > next.get("level", goal.level):
			continue
		if goal.level < next.get("level", highest_level() + 1):
			next = {"level": goal.level, "what": []}
		next.what.append(goal.what)
	return next


func to_data() -> Dictionary:
	return _experience.duplicate()


func from_data(data: Dictionary) -> void:
	_experience.clear()
	for skill: String in data:
		_experience[skill] = maxi(0, int(data[skill]))


static func highest_level() -> int:
	return int(Content.file("skills").highest_level)


static func total_for(level_number: int) -> int:
	if _totals.is_empty():
		_totals = [0, 0]
		var cost: float = Content.file("skills").first_level_experience
		for next: int in range(2, highest_level() + 1):
			_totals.append(_totals[next - 1] + roundi(cost))
			cost *= float(Content.file("skills").growth)
	return _totals[level_number]


static func level_for(count: int) -> int:
	total_for(1)  # fills the list
	return maxi(1, _totals.bsearch(count, false) - 1)
