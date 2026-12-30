class_name Game
extends RefCounted
## One running game: what you own, your skills, what is open, and the areas. No screen needed.

const SAVE_VERSION := 1
## A longer gap than this means the game was closed or in the background, in seconds.
const AWAY_FROM := 5.0

var bag := Bag.new()
var skills := Skills.new()
var book := Book.new()
var crew := Crew.new()
var gear := Gear.new()
var base := Base.new()
var unlocks := Unlocks.new(bag, skills)
var tickets := Tickets.new(base, crew, book, skills)
var meals := Meals.new(bag, crew)
var areas: Array[AreaRules] = []

## The time on the phone up to which everything has been played, in seconds since 1970.
var seen := 0.0

## What happened while you were away and you did not look at yet, or {}. See AwayReport.
var report: Dictionary = {}

## Saved parts of areas this version doesn't have. They are kept, not deleted.
var _unknown_areas: Dictionary = {}


func _init() -> void:
	bag.book = book
	book.meals = meals
	base.bag = bag
	unlocks.gear = gear
	unlocks.book = book
	crew.fired.connect(func(number: int) -> void: AwayReport.forget_worker(report, number))


func add_area(area: AreaRules) -> void:
	area.bag = bag
	area.skills = skills
	area.book = book
	area.crew = crew
	area.unlocks = unlocks
	area.gear = gear
	area.base = base
	area.tickets = tickets
	area.meals = meals
	area.set_up()
	areas.append(area)


func area(id: String) -> AreaRules:
	for found: AreaRules in areas:
		if found.id == id:
			return found
	return null


## Plays up to this time on the phone. After a long gap it returns what happened while you were away:
## see AwayReport. Otherwise {}.
func play_until(now: float) -> Dictionary:
	var gap := now - seen
	seen = now
	if gap <= 0.0:  # the phone's clock was set back
		return {}
	if gap < AWAY_FROM:
		tickets.pass_time(gap)
		meals.pass_time(gap)
		Clock.advance(areas, gap)
		return {}
	return _catch_up(gap)


func away_limit() -> float:
	return base.away_hours() * 3600.0


func to_data() -> Dictionary:
	var parts := _unknown_areas.duplicate(true)
	for area: AreaRules in areas:
		parts[area.id] = area.to_data()
	return {
		"version": SAVE_VERSION,
		"seen": seen,
		"bag": bag.to_data(),
		"bag_marks": bag.marks_to_data(),
		"skills": skills.to_data(),
		"book": book.to_data(),
		"crew": crew.to_data(),
		"gear": gear.to_data(),
		"base": base.to_data(),
		"tickets": tickets.to_data(),
		"meals": meals.to_data(),
		"unlocks": unlocks.to_data(),
		"new": unlocks.new_to_data(),
		"report": report,
		"areas": parts,
	}


## Add the areas first, so each gets its own part back.
func from_data(data: Dictionary) -> void:
	seen = float(data.get("seen", 0.0))
	bag.from_data(data.get("bag", {}))
	bag.marks_from_data(data.get("bag_marks", {}))
	skills.from_data(data.get("skills", {}))
	book.from_data(data.get("book", {}))
	crew.from_data(data.get("crew", {}))
	gear.from_data(data.get("gear", []))
	base.from_data(data.get("base", {}))
	report = data.get("report", {})
	unlocks.from_data(data.get("unlocks", []), data.get("new", []))
	meals.from_data(data.get("meals", {}))
	tickets.from_data(data.get("tickets", {}))  # before the areas: a chest you left closed can have one
	_unknown_areas = data.get("areas", {}).duplicate(true)
	for area: AreaRules in areas:
		if _unknown_areas.has(area.id):
			area.from_data(_unknown_areas[area.id])
			_unknown_areas.erase(area.id)
	unlocks.check()  # an update can make something easier to open


func _catch_up(gap: float) -> Dictionary:
	var counted := minf(gap, away_limit())
	var had := tickets.count
	var done := _work_done()
	meals.is_away = true
	for area: AreaRules in areas:
		area.start_counting(counted)
	Clock.advance(areas, counted)
	var told := {"seconds": gap, "counted": counted, "areas": []}
	for area: AreaRules in areas:
		var story := area.stop_counting()
		if not area.earned.is_empty() or not story.is_empty():
			told.areas.append({"id": area.id, "title": area.title, "items": area.earned.duplicate(), "story": story})
	meals.is_away = false
	if _work_done() > done:
		tickets.worked_away(counted)
	told.tickets = tickets.count - had
	return told


## Everything your Workers broke and cut down so far.
func _work_done() -> int:
	return crew.workers.reduce(func(sum: int, worker: Worker) -> int: return sum + worker.blocks + worker.trees, 0)
