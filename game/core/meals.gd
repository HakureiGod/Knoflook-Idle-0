class_name Meals
extends RefCounted
## What helps you for a while, only while you play: what you ate last, and a blessing. The meals are in
## content/meals.json.

signal eaten(meal: String)
signal ended(meal: String)

const WORKERS := "workers"

## The meal that helps you now, or "", and how long it still does, in seconds.
var now := ""
var left := 0.0

## The game was closed: nobody eats while you are away.
var is_away := false:
	set(value):
		is_away = value
		_feed()

## {what: percent}
var _blessing := {}

var _bag: Bag
var _crew: Crew


func _init(bag: Bag, crew: Crew) -> void:
	_bag = bag
	_crew = crew
	crew.joined.connect(func(_worker: Worker) -> void: _feed())


static func ids() -> Array:
	return Content.file("meals").meals.keys()


## {name, picture, needs, minutes, gives: {what: percent}, text}
static func data(meal: String) -> Dictionary:
	return Content.file("meals").meals[meal]


static func most() -> float:
	return float(Content.file("meals").most_minutes) * 60.0


## More of the same meal helps longer, up to a limit.
func can_cook(meal: String) -> bool:
	return _bag.has(data(meal).needs) and not is_enough(meal)


func is_enough(meal: String) -> bool:
	return now == meal and left > most() - 60.0


## You eat it at once. Another meal than the one you had takes its place.
func cook(meal: String) -> bool:
	if not can_cook(meal) or not _bag.take(data(meal).needs):
		return false
	left = minf((left if now == meal else 0.0) + float(data(meal).minutes) * 60.0, most())
	now = meal
	_feed()
	eaten.emit(meal)
	return true


## How much more of this you get now, in percent.
func percent(what: String) -> int:
	if is_away:
		return 0
	return int(_blessing.get(what, 0)) + (int(data(now).gives.get(what, 0)) if now != "" else 0)


## Takes the place of the blessing you had. {} is none.
func bless(gives: Dictionary) -> void:
	_blessing = gives
	_feed()


func pass_time(seconds: float) -> void:
	if now == "":
		return
	left -= seconds
	if left <= 0.0:
		var was := now
		now = ""
		left = 0.0
		_feed()
		ended.emit(was)


func _feed() -> void:
	for worker: Worker in _crew.workers:
		worker.fed = percent(WORKERS)


func to_data() -> Dictionary:
	return {"now": now, "left": left}


## Load the crew first.
func from_data(saved: Dictionary) -> void:
	now = saved.get("now", "")
	left = clampf(float(saved.get("left", 0.0)), 0.0, most())
	if now not in ids() or left <= 0.0:
		now = ""
		left = 0.0
	_feed()
