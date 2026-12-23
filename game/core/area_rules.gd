class_name AreaRules
extends RefCounted
## The base of every area's rules. They run without a screen, so the same rules play live, catch up the
## time you were away, and run in the tests.

## The area's part of the save file, and its name on the screen. Set both in _init().
var id := ""
var title := ""

## What came in (or went out) since start_counting(), for the window when you come back.
var earned: Dictionary[String, int] = {}

var bag: Bag
var skills: Skills
var unlocks: Unlocks


## Starts new work with what is there now. Take what a job costs here and never in run(), or an area
## could use something before another area has finished making it.
func begin() -> void:
	pass


## Seconds until something happens here, such as a tree falling. INF when nobody is working.
func seconds_to_next() -> float:
	return INF


## Lets this much time pass. Never more than seconds_to_next(), so at most one thing happens.
func run(_seconds: float) -> void:
	pass


## The area's own part of the save.
func to_data() -> Dictionary:
	return {}


func from_data(_data: Dictionary) -> void:
	pass


func start_counting() -> void:
	earned.clear()


## Adds something to the bag and counts it. Areas use this instead of the bag itself.
func earn(item: String, count: int) -> void:
	bag.add(item, count)
	earned[item] = earned.get(item, 0) + count


func spend(items: Dictionary) -> bool:
	if not bag.take(items):
		return false
	for item: String in items:
		earned[item] = earned.get(item, 0) - int(items[item])
	return true
