class_name AreaRules
extends RefCounted
## The base of every area's rules. They run without a screen, so the same rules play live, catch up the
## time you were away, and run in the tests.

## The area's folder and part of the save file, and its name on the screen. AreaList fills them in.
var id := ""
var title := ""

## What came in (or went out) since start_counting(), for the window when you come back.
var earned: Dictionary[String, int] = {}

var bag: Bag
var skills: Skills
var book: Book
var unlocks: Unlocks
var crew: Crew
var gear: Gear
var base: Base
## Null in a test without a whole game.
var tickets: Tickets
## The same.
var meals: Meals


## Called once, when the bag and everything else above is there.
func set_up() -> void:
	pass


## An area without an unlock of its own is always open. A closed area stands still.
func is_open() -> bool:
	return not unlocks.knows(id) or unlocks.is_open(id)


## One short line for the area's card, such as "Workers: 3 busy".
func status() -> String:
	return ""


## What levels open here, for the window with your levels: [{skill, level, what}].
func level_goals() -> Array[Dictionary]:
	return []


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


## If something waits here for you, for the dot on its tab.
func has_news() -> bool:
	return false


## The area's own part of the save.
func to_data() -> Dictionary:
	return {}


func from_data(_data: Dictionary) -> void:
	pass


## The game was closed for this long, and that time is played now.
func start_counting(_seconds := 0.0) -> void:
	earned.clear()


## That time is over. Returns what more there is to tell about it, or {}.
func stop_counting() -> Dictionary:
	return {}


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
