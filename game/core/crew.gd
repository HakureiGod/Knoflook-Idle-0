class_name Crew
extends RefCounted
## All your Workers, for every area.

signal joined(worker: Worker)
signal leveled(worker: Worker)
## They wear something else now.
signal dressed(worker: Worker)
## Someone has another job now, or left.
signal moved
## They are gone for good. number: where they were in your crew.
signal fired(number: int)

## How many faces there are to choose from.
const FACES := 48

var workers: Array[Worker] = []
## People you know who are not in your crew. You can hire them later.
var at_home: Array[Worker] = []

## How many you have looked at.
var _seen := 0


func add(worker: Worker) -> void:
	workers.append(worker)
	joined.emit(worker)


## Everyone with a job in this area.
func working_in(area: String) -> Array[Worker]:
	return workers.filter(func(worker: Worker) -> bool: return worker.job == area)


func has_new() -> bool:
	return workers.size() > _seen


## Someone reached a level where you choose a talent.
func has_choice() -> bool:
	return workers.any(func(worker: Worker) -> bool: return worker.has_choice())


## Someone who went home comes back to work with you.
func call_back(number: int, job: String) -> Worker:
	var worker: Worker = at_home.pop_at(number)
	worker.job = job
	add(worker)
	moved.emit()
	return worker


## They leave for good, and everything they wore is free again.
func fire(worker: Worker) -> void:
	var number := workers.find(worker)
	workers.remove_at(number)
	_seen = mini(_seen, workers.size())
	fired.emit(number)
	moved.emit()


## Another job, next to whoever does it already.
func set_job(worker: Worker, job: String) -> void:
	worker.job = job
	moved.emit()


## This one takes the job, and who had it gets theirs.
func swap(worker: Worker, job: String) -> void:
	for other: Worker in working_in(job):
		other.job = worker.job
	worker.job = job
	moved.emit()


## How many of these nobody wears.
func free_gear(id: String, gear: Gear) -> int:
	return gear.amount(id) - workers.filter(func(worker: Worker) -> bool: return id in worker.wears.values()).size()


## Who else wears this, or null.
func wearer(id: String, not_this: Worker) -> Worker:
	for worker: Worker in workers:
		if worker != not_this and id in worker.wears.values():
			return worker
	return null


## Puts it on them, from somebody else when none is free. "" takes it off.
## An axe wears out, so it stays with one Worker, and a new one takes the place of the old one.
func give(worker: Worker, piece: String, id: String, gear: Gear) -> bool:
	if worker.wears[piece] == id and piece != "axe":
		return false
	if piece == "axe":
		return _give_axe(worker, id, gear)
	if id != "" and free_gear(id, gear) <= 0:
		var other := wearer(id, worker)
		if other == null:
			return false
		other.wears[piece] = ""
		dressed.emit(other)
	worker.wears[piece] = id
	dressed.emit(worker)
	return true


func _give_axe(worker: Worker, id: String, gear: Gear) -> bool:
	if id == "" or free_gear(id, gear) <= 0:
		return false
	var old := worker.wears.axe
	worker.wears.axe = id
	worker.axe_used = 0.0
	worker.axe_sharpened = 0
	gear.lose(old)
	dressed.emit(worker)
	return true


## Everything you have for Workers of this piece.
static func gear_for(piece: String, gear: Gear) -> Array[String]:
	var found: Array[String] = []
	for id: String in AreaList.content("workshop").gear:
		if gear.has(id) and Gear.data(id).kind == "workers" and Gear.data(id).piece == piece:
			found.append(id)
	return found


## Something lies ready that is better than what this Worker wears.
func can_dress(worker: Worker, gear: Gear) -> bool:
	return worker.wears.keys().any(func(piece: String) -> bool:
		return gear_for(piece, gear).any(func(id: String) -> bool:
			return free_gear(id, gear) > 0 and Gear.data(id).rank > worker.rank_of(piece) and (piece != "axe" or worker.job == "forest")))


func mark_seen() -> void:
	_seen = workers.size()


## New Workers to choose from, each with another look, name and trait. The same number gives the same ones.
static func make(count: int, number: int) -> Array[Worker]:
	var content := Content.file("workers")
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(Vector2i(number, 12))
	var names := _shuffled(content.names, luck)
	var colors := _shuffled(content.colors, luck)
	var traits := _shuffled(traits_for("common"), luck)
	var faces := _shuffled(range(1, FACES + 1), luck)
	var made: Array[Worker] = []
	for index: int in count:
		var worker := Worker.new()
		worker.name = names[index]
		worker.color = colors[index % colors.size()]
		worker.trait_id = traits[index % traits.size()]
		worker.face = faces[index]
		made.append(worker)
	return made


## The traits someone of this rarity can have.
static func traits_for(rarity: String) -> Array:
	var traits: Dictionary = Content.file("workers").traits
	return traits.keys().filter(func(id: String) -> bool: return not traits[id].has("only") or rarity in traits[id].only)


## Someone new of this rarity, with a name nobody else has.
func make_one(rarity: String, luck: RandomNumberGenerator) -> Worker:
	var content := Content.file("workers")
	var known := workers + at_home
	var names: Array = content.names.filter(func(name: String) -> bool: return known.all(func(other: Worker) -> bool: return other.name != name))
	var worker := Worker.new()
	worker.rarity = rarity
	worker.name = names[luck.randi() % names.size()]
	worker.color = content.colors[luck.randi() % content.colors.size()]
	worker.face = luck.randi_range(1, FACES)
	var traits := traits_for(rarity)
	worker.trait_id = traits[luck.randi() % traits.size()]
	return worker


func to_data() -> Dictionary:
	return {"seen": _seen, "workers": _all_data(workers), "home": _all_data(at_home)}


func from_data(data: Dictionary) -> void:
	_seen = int(data.get("seen", 0))
	workers.assign(data.get("workers", []).map(Worker.from_data))
	at_home.assign(data.get("home", []).map(Worker.from_data))


static func _all_data(list: Array[Worker]) -> Array:
	return list.map(func(worker: Worker) -> Dictionary: return worker.to_data())


static func _shuffled(from: Array, luck: RandomNumberGenerator) -> Array:
	var order := from.duplicate()
	for last: int in range(order.size() - 1, 0, -1):
		var other := luck.randi_range(0, last)
		var kept: Variant = order[last]
		order[last] = order[other]
		order[other] = kept
	return order
