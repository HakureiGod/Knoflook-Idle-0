class_name Tickets
extends RefCounted
## Worker tickets: where they come from, opening one in the Barracks, and making room for who comes. From the moment you
## have a Barracks. The numbers are in content/tickets.json, and the chances of each rarity in content/workers.json.

## Where a ticket can be one of the things you win.
const ITEM := "worker_ticket"

## You got one.
signal gained
signal changed

var count := 0
var album: Album

var _content: Dictionary = Content.file("tickets")
var _base: Base
var _crew: Crew
var _book: Book
var _luck := RandomNumberGenerator.new()
## The bosses whose first ticket you had.
var _bosses: Array[String] = []
var _seen := 0
## Seconds since the last block or tree.
var _since := 0.0
## Who you fired leaves {experience, job} for whoever comes next, or {}.
var _left: Dictionary = {}


func _init(base: Base, crew: Crew, book: Book, skills: Skills) -> void:
	_base = base
	_crew = crew
	album = Album.new(crew)
	_book = book
	base.built.connect(func(_id: String) -> void: check_bosses())
	book.won.connect(_on_won)
	skills.level_reached.connect(func(_skill: String, level: int) -> void:
		if is_on() and level % int(_content.every_level) == 0:
			gain())


## They are there once you have a place to open them.
func is_on() -> bool:
	return _base.level(Base.BARRACKS) > 0


func gain() -> void:
	count += 1
	gained.emit()
	changed.emit()


## Bosses you beat before there was a Barracks give their ticket too.
func check_bosses() -> void:
	for boss: String in Book.trophies():
		if is_on() and _book.has_trophy(boss) and boss not in _bosses:
			_bosses.append(boss)
			gain()


func _on_won(_boss: String) -> void:
	check_bosses()  # the next times it can be in the chest


## A small chance, such as in a side cave.
func try(what: String) -> void:
	if is_on() and _luck.randf() < float(_content.chances[what]):
		gain()


func pass_time(seconds: float) -> void:
	_since += seconds


## A block broke or a tree fell. It is about the time that work takes, so strong ones don't find more.
func worked() -> void:
	var seconds := minf(_since, float(_content.counts_for))
	_since = 0.0
	if is_on() and _luck.randf() < seconds / 3600.0 / float(_content.play_hours):
		gain()


## The same for all the work of your Workers while you were away.
func worked_away(seconds: float) -> void:
	_since = 0.0
	if is_on() and _luck.randf() < seconds / 3600.0 / float(_content.away_hours):
		gain()


func has_new() -> bool:
	return count > _seen


func mark_seen() -> void:
	_seen = count
	changed.emit()


# Opening one.

func is_full() -> bool:
	return _crew.workers.size() >= _base.rooms()


func can_open() -> bool:
	return is_on() and count > 0 and not is_full()


## The new Worker, who is in your crew from now on, or null.
func open() -> Worker:
	if not can_open():
		return null
	count -= 1
	_seen = mini(_seen, count)
	var worker := _crew.make_one(pick_rarity(), _luck)
	worker.experience = int(_left.get("experience", 0))
	var job: String = _left.get("job", "forest")
	# In the mine and on the Drill is room for one.
	worker.job = job if _crew.working_in(job).is_empty() else "forest"
	_left = {}
	_crew.add(worker)
	_crew.moved.emit()
	changed.emit()
	return worker


## By the chances you see beside the button.
func pick_rarity() -> String:
	return rarity_at(_luck.randf() * 100.0)


## number: 0 to 100.
static func rarity_at(number: float) -> String:
	var rarities: Dictionary = Content.file("workers").rarities
	for id: String in rarities:
		number -= float(rarities[id].chance)
		if number < 0.0:
			return id
	return rarities.keys()[0]


## Only to make room for a ticket.
func can_fire() -> bool:
	return is_on() and count > 0 and is_full()


## They leave for good. What they wear is free again, and half of what they learned stays for whoever comes next.
func fire(worker: Worker) -> bool:
	if not can_fire() or worker not in _crew.workers:
		return false
	_left = {"experience": worker.experience / 2, "job": worker.job}
	_crew.fire(worker)
	changed.emit()
	return true


## What the next one starts with.
func left_experience() -> int:
	return int(_left.get("experience", 0))


func to_data() -> Dictionary:
	return {"count": count, "seen": _seen, "bosses": _bosses.duplicate(), "left": _left.duplicate(), "album": album.to_data()}


func from_data(data: Dictionary) -> void:
	count = maxi(0, int(data.get("count", 0)))
	_seen = int(data.get("seen", 0))
	album.from_data(data.get("album", {}))
	_bosses.assign(data.get("bosses", []))
	_left = data.get("left", {}).duplicate()
	if _left.has("experience"):
		_left.experience = int(_left.experience)
	check_bosses()
